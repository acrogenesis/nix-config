{ config, pkgs, ... }:
let hl = config.homelab;
in {

  imports = [ ./snapraid.nix ];

  programs.fuse.userAllowOther = true;

  environment.systemPackages = with pkgs; [
    gptfdisk
    xfsprogs
    parted
    snapraid
    mergerfs
    mergerfs-tools
  ];

  fileSystems.${hl.mounts.fast} = {
    device = "cache";
    fsType = "zfs";
  };

  fileSystems."/mnt/data1" = {
    device = "/dev/disk/by-label/Data1";
    fsType = "xfs";
  };

  fileSystems."/mnt/data2" = {
    device = "/dev/disk/by-label/Data2";
    fsType = "xfs";
  };

  # fileSystems."/mnt/data3" = {
  #   device = "/dev/disk/by-label/Data3";
  #   fsType = "xfs";
  # };

  fileSystems."/mnt/parity1" = {
    device = "/dev/disk/by-label/Parity1";
    fsType = "xfs";
  };

  fileSystems.${hl.mounts.slow} = {
    # Explicitly list the mergerfs branches; globbing won't be expanded by systemd.
    # systemd cannot see the branches in the device either, so each pool names the
    # mounts it needs. Otherwise it can come up empty before its disks at boot, and
    # the pgBackRest bind mount fails (2026-12-19).
    device = "/mnt/data1:/mnt/data2";
    options = [
      "category.create=mfs"
      "defaults"
      "allow_other"
      "moveonenospc=1"
      "minfreespace=1000G"
      "func.getattr=newest"
      "fsname=mergerfs_slow"
      "umask=002"
      "x-mount.mkdir"
      "x-systemd.requires-mounts-for=/mnt/data1"
      "x-systemd.requires-mounts-for=/mnt/data2"
    ];
    fsType = "fuse.mergerfs";
  };

  fileSystems.${hl.mounts.merged} = {
    device = "${hl.mounts.fast}:${hl.mounts.slow}";
    options = [
      "category.create=epff"
      "defaults"
      "allow_other"
      "moveonenospc=1"
      "minfreespace=500G"
      "func.getattr=newest"
      "fsname=user"
      "umask=002"
      "x-mount.mkdir"
      "x-systemd.requires-mounts-for=${hl.mounts.fast}"
      "x-systemd.requires-mounts-for=${hl.mounts.slow}"
    ];
    fsType = "fuse.mergerfs";
  };

  services.smartd = {
    enable = true;
    defaults.autodetected =
      "-a -o on -S on -s (S/../.././02|L/../../6/03) -n standby,q";
    notifications = {
      wall = { enable = true; };
      mail = {
        enable = true;
        sender = config.email.fromAddress;
        recipient = config.email.toAddress;
      };
    };
  };

  # Ensure the cache pool mounts via fstab without systemd dropping to emergency.
  system.activationScripts.cacheMountpoint = ''
    if ${pkgs.zfs}/bin/zfs list -H cache >/dev/null 2>&1; then
      current=$(${pkgs.zfs}/bin/zfs get -H -o value mountpoint cache || true)
      if [ "$current" != "legacy" ]; then
        ${pkgs.zfs}/bin/zfs set mountpoint=legacy cache
      fi
    fi
  '';
}
