{ config, inputs, lib, pkgs, ... }:
let
  hl = config.homelab;
  lan = hl.networks.local.lan;
  duckIpAddress = lan.reservations.duck.Address;
  gatewayIpAddress = lan.cidr.v4;
  duckIpv6Address = "fd84:7b2c:3e5a:1::20";
  gatewayIpv6Address = "fd84:7b2c:3e5a:1::1";
  lanInterface = lan.interface;
  bootDeviceId = "nvme-Patriot_M.2_P300_512GB_P300WCBB24093006490";
  timeMachineClients = [ "archy" "machy" ];
  timeMachineRepositories =
    map (name: "${hl.mounts.slow}/Backups/TimeMachine/${name}")
    timeMachineClients;
  # pgBackRest repository for the Valiot Postgres databases on archy, written over
  # SFTP. It lives on the parity-protected HDD array, outside every Restic path, so
  # it is not shipped to Backblaze, and outside the Samba shares.
  pgbackrestRepository = "${hl.mounts.slow}/pgbackrest";
  # sshd chroots only into root-owned paths, and the mergerfs mount belongs to the
  # share account, so the chroot is on /var/lib with the repository bound into it.
  pgbackrestChroot = "/var/lib/pgbackrest-sftp";
  hardDrives = [
    "/dev/disk/by-label/Data1"
    "/dev/disk/by-label/Data2"
    "/dev/disk/by-label/Parity1"
  ];
  primaryInterface = "enp5s0";
  secondaryInterface = lanInterface;
  bridgeInterface = "br0";
  bridgeInterfaces = lib.unique [ primaryInterface secondaryInterface ];
  duckMacAddress = lan.reservations.duck.MACAddress;
in {
  services.prometheus.exporters.shellyplug.targets = [ ];
  services.udev.extraRules = ''
    SUBSYSTEM=="net", ACTION=="add", DRIVERS=="?*", ATTR{address}=="88:c9:b3:b3:4f:ab", NAME="${primaryInterface}"
    SUBSYSTEM=="net", ACTION=="add", DRIVERS=="?*", ATTR{address}=="${duckMacAddress}", NAME="${secondaryInterface}"
  '';
  hardware = {
    enableRedistributableFirmware = true;
    cpu.amd.updateMicrocode = true;
    nvidia = {
      modesetting.enable = true;
      powerManagement.enable = false;
      open = false;
      nvidiaSettings = false;
      package = config.boot.kernelPackages.nvidiaPackages.production;
    };
    nvidia-container-toolkit.enable = true;
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        mesa
        libva-vdpau-driver
        libva
        rocmPackages.clr.icd
        nvidia-vaapi-driver
      ];
    };
  };
  services.xserver.videoDrivers = [ "nvidia" ];
  nixpkgs.overlays = [
    (_final: prev: {
      btop = prev.btop.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or [ ])
          ++ [ prev.makeWrapper ];
        postFixup = (old.postFixup or "") + (let
          extraLibs = lib.optionals
            (prev ? rocmPackages && prev.rocmPackages ? "rocm-smi")
            [ prev.rocmPackages."rocm-smi" ] ++ lib.optionals
            (prev.stdenv.isLinux && prev ? linuxPackages && prev.linuxPackages
              ? nvidia_x11) [ prev.linuxPackages.nvidia_x11 ];
          extraLdPath = lib.makeLibraryPath extraLibs
            + lib.optionalString (prev.stdenv.isLinux)
            ":/run/opengl-driver/lib";
        in ''
          wrapProgram $out/bin/btop \
            --prefix LD_LIBRARY_PATH : ${extraLdPath}
        '');
      });
      mstpd = prev.mstpd.overrideAttrs (old: {
        NIX_CFLAGS_COMPILE = lib.toList (old.NIX_CFLAGS_COMPILE or [ ])
          ++ [ "-Wno-error=old-style-definition" ];
      });
      # autodocsumm 0.2.14 requires sphinx<9.0 but nixpkgs-unstable ships sphinx 9.1.0.
      # Remove sphinx-toolbox from nativeBuildInputs (so autodocsumm is never needed)
      # and patch docs/conf.py to drop the single sphinx_toolbox extension reference
      # (confirmed unused in any .rst file so the docs build cleanly without it).
      beets = prev.beets.overrideAttrs (old: {
        nativeBuildInputs =
          builtins.filter (p: (p.pname or p.name or "") != "sphinx-toolbox")
          (old.nativeBuildInputs or [ ]);
        postPatch = (old.postPatch or "") + ''
          if [ -f docs/conf.py ]; then
            sed -i '/"sphinx_toolbox/d' docs/conf.py
          fi
        '';
      });
    })
  ];
  boot = {
    zfs = {
      forceImportRoot = true;
      extraPools = [ "cache" ];
    };
    kernelParams = [
      "pcie_aspm=force"
      "consoleblank=60"
      "acpi_enforce_resources=lax"
      "nvme_core.default_ps_max_latency_us=50000"
    ];
    kernelModules = [
      "kvm-amd"
      "amdgpu"
      "nct6775"
      "nvidia"
      "nvidia_modeset"
      "nvidia_uvm"
      "nvidia_drm"
    ];
    blacklistedKernelModules = [ "nouveau" ];
    extraModulePackages = [ config.hardware.nvidia.package ];
  };

  networking = {
    useDHCP = false;
    networkmanager.enable = false;
    hostName = "duck";
    nameservers = [ duckIpAddress "1.1.1.1" "8.8.8.8" gatewayIpAddress ];
    bridges.${bridgeInterface} = {
      interfaces = bridgeInterfaces;
      rstp = true;
    };
    interfaces = lib.genAttrs bridgeInterfaces (_: { useDHCP = false; }) // {
      ${bridgeInterface} = {
        useDHCP = false;
        ipv4.addresses = [{
          address = duckIpAddress;
          prefixLength = 24;
        }];
        ipv6.addresses = [{
          address = duckIpv6Address;
          prefixLength = 64;
        }];
      };
    };
    defaultGateway = {
      address = gatewayIpAddress;
      interface = bridgeInterface;
    };
    defaultGateway6 = {
      address = gatewayIpv6Address;
      interface = bridgeInterface;
    };
    hostId = "0730ae51";
    firewall = {
      enable = true;
      allowPing = true;
      trustedInterfaces = [ bridgeInterface "tailscale0" ];
    };
  };
  zfs-root = {
    boot = {
      bootDevices = [ bootDeviceId ];
      immutable = true;
      availableKernelModules = [ "xhci_pci" "ahci" "nvme" "sd_mod" "sr_mod" ];
      removableEfi = true;
    };
  };
  # Ensure the ESP mount always targets the expected disk; disko uses by-partlabel
  # here, which can become ambiguous if multiple disks share the same PARTLABEL.
  fileSystems."/boot/efis/${bootDeviceId}-part2".device =
    lib.mkForce "/dev/disk/by-id/${bootDeviceId}-part2";
  imports = [
    inputs.disko.nixosModules.disko
    ./disko.nix
    ./packages.nix
    ../../../misc/tailscale
    ../../../misc/zfs-root
    ../../../misc/agenix
    ./filesystems
    ./homelab
    ./secrets
  ];

  services.duckdns = {
    enable = false;
    domainsFile = config.age.secrets.duckDNSDomain.path;
    tokenFile = config.age.secrets.duckDNSToken.path;
  };

  systemd.services.hd-idle = {
    description = "External HD spin down daemon";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = let
        idleTime = toString 900;
        hardDriveParameter =
          lib.strings.concatMapStringsSep " " (x: "-a ${x} -i ${idleTime}")
          hardDrives;
      in "${pkgs.hd-idle}/bin/hd-idle -i 0 ${hardDriveParameter}";
    };
  };

  services.hddfancontrol = {
    enable = true;
    settings = {
      harddrives = {
        disks = hardDrives;
        pwmPaths = [
          "`echo /sys/devices/platform/nct6775.656/hwmon/hwmon[[:print:]]`/pwm2:25:25"
        ];
        extraArgs = [ "-i 30sec" ];
      };
    };
  };
  systemd.services.hddfancontrol-harddrives = {
    after = [ "systemd-modules-load.service" ];
    requires = [ "systemd-modules-load.service" ];
  };

  virtualisation.docker = { storageDriver = "overlay2"; };

  nix.extraOptions = ''
    !include ${config.age.secrets.nixAccessTokens.path}
  '';

  system.autoUpgrade.enable = true;
  system.preSwitchChecks.duckBoot =
    let readlink = lib.getExe' pkgs.coreutils "readlink";
    in ''
      case "$2" in
        check|switch|test)
          for artifact in kernel kernel-modules initrd; do
            if ! booted=$(${readlink} -e -- "/run/booted-system/$artifact") ||
               ! candidate=$(${readlink} -e -- "$1/$artifact"); then
              printf 'Could not resolve %s in both Duck generations.\n' "$artifact" >&2
              exit 1
            fi
            if [[ "$booted" != "$candidate" ]]; then
              printf 'Duck needs to reboot to load the new %s.\n' "$artifact" >&2
              printf '%s\n' \
                'Stage the update with the following command, then reboot Duck.' \
                '  sudo nixos-rebuild boot --flake /etc/nixos#duck --accept-flake-config' >&2
              exit 1
            fi
          done
          ;;
      esac
    '';

  services.withings2intervals = {
    enable = false;
    configFile = config.age.secrets.withings2intervals.path;
    authCodeFile = config.age.secrets.withings2intervals_authcode.path;
  };

  services.mover = {
    enable = true;
    cacheArray = hl.mounts.fast;
    backingArray = hl.mounts.slow;
    user = hl.user;
    group = hl.group;
    percentageFree = 60;
    # The mover hands everything else on both pools to the share account. The
    # pgBackRest repository must stay with its own account, or archy's Postgres
    # servers can no longer write WAL or backups to it.
    excludedPaths = map (name: "Backups/TimeMachine/${name}") timeMachineClients
      ++ [ "pgbackrest" ];
  };

  # Encrypted client repositories belong to the SSH backup account, not
  # the shared media account. Restore ownership at boot and activation.
  systemd.tmpfiles.rules = [
    "d ${hl.mounts.slow}/Backups/TimeMachine 0775 ${hl.user} ${hl.group} - -"
    "d ${pgbackrestRepository} 0750 pgbackrest pgbackrest - -"
    "d ${pgbackrestChroot} 0755 root root - -"
    "d ${pgbackrestChroot}/repo 0750 pgbackrest pgbackrest - -"
  ] ++ lib.concatMap (repository: [
    "d ${repository} 0700 acrogenesis acrogenesis - -"
    "Z ${repository} - acrogenesis acrogenesis - -"
  ]) timeMachineRepositories;

  users.users.acrogenesis.openssh.authorizedKeys.keys = [
    ''
      restrict,command="internal-sftp" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICOY06WLgwsDxmWOIXvdbrztBEA3HqEklAz1KKYILOJX time-machine@machy''
  ];

  # Archy's Postgres servers push WAL and backups here with pgBackRest
  # (repo1-type=sftp). The account can only use SFTP inside its chroot.
  users.groups.pgbackrest = { };
  users.users.pgbackrest = {
    isSystemUser = true;
    group = "pgbackrest";
    home = "/var/empty";
    shell = "${pkgs.shadow}/bin/nologin";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB/MvLptoZtmsHPQjzShclu/GkpdYL1eLHPsDizEq3t7 pgbackrest@archy"
    ];
  };
  # pgBackRest's libssh2 (1.10, in the Postgres image) has no encrypt-then-MAC
  # support, and sshd cannot set MACs per Match block. Keep the default ETM MACs
  # first so every modern client still negotiates them; the plain HMACs come last.
  services.openssh.settings.Macs = [
    "hmac-sha2-512-etm@openssh.com"
    "hmac-sha2-256-etm@openssh.com"
    "umac-128-etm@openssh.com"
    "hmac-sha2-512"
    "hmac-sha2-256"
  ];
  services.openssh.extraConfig = ''
    Match User pgbackrest
      ChrootDirectory ${pgbackrestChroot}
      ForceCommand internal-sftp -d /repo
      AllowTcpForwarding no
      AllowAgentForwarding no
      AllowStreamLocalForwarding no
      PermitTunnel no
      PermitTTY no
      X11Forwarding no
  '';
  fileSystems."${pgbackrestChroot}/repo" = {
    device = pgbackrestRepository;
    fsType = "none";
    options =
      [ "bind" "nofail" "x-systemd.requires-mounts-for=${hl.mounts.slow}" ];
  };
  systemd.services.systemd-tmpfiles-setup.unitConfig.RequiresMountsFor =
    [ hl.mounts.slow ];

  services.autoaspm.enable = true;
  powerManagement.powertop.enable = true;

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [ stdenv.cc.cc zlib openssl ncurses libuuid ];
  };

  environment.systemPackages = with pkgs; [
    pciutils
    glances
    hdparm
    hd-idle
    hddtemp
    smartmontools
    cpufrequtils
    powertop
    rocmPackages.rocm-smi
    config.hardware.nvidia.package
  ];

  # tg-notify = {
  #   enable = false;
  #   credentialsFile = config.age.secrets.tgNotifyCredentials.path;
  # };

  # services.adiosBot = {
  #   enable = false;
  #   botTokenFile = config.age.secrets.adiosBotToken.path;
  # };
}
