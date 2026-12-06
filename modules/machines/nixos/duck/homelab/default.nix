{ config, inputs, pkgs, lib, ... }:
let
  wg = config.homelab.networks.external.spencer-wireguard;
  wgBase = lib.strings.removeSuffix ".1" wg.gateway;
  hl = config.homelab;
in {
  # Upgrade the existing cluster before switching; Immich uses VectorChord.
  services.postgresql = {
    package = pkgs.postgresql_18;
    dataDir = "/var/lib/postgresql/18";
  };

  # Keep transcoding on the T1000 even if a Jellyfin upgrade rejects an older
  # encoding.xml. The NixOS module backs up and replaces drifted configurations
  # with a schema-valid file before Jellyfin starts.
  services.jellyfin = {
    forceEncodingConfig = true;
    hardwareAcceleration = {
      enable = true;
      type = "nvenc";
      device = "/dev/nvidia0";
    };
    transcoding = {
      enableHardwareEncoding = true;
      enableToneMapping = false;
      hardwareDecodingCodecs = {
        h264 = true;
        hevc = true;
        hevc10bit = true;
        mpeg2 = true;
        vc1 = true;
        vp8 = true;
        vp9 = true;
      };
    };
  };

  # Refuse an empty cluster when an earlier major version still has data.
  systemd.services.postgresql.preStart = lib.mkBefore ''
    if [ ! -e "${config.services.postgresql.dataDir}/PG_VERSION" ]; then
      for previous in 16 14; do
        if [ -e "/var/lib/postgresql/$previous/PG_VERSION" ]; then
          echo "Refusing to initialize an empty PostgreSQL cluster while /var/lib/postgresql/$previous still exists."
          echo "Run pg_upgrade (with a backup) before switching."
          exit 1
        fi
      done
    fi
  '';

  services.fail2ban-cloudflare = {
    enable = true;
    apiKeyFile = config.age.secrets.cloudflareFirewallApiKey.path;
    zoneId = "5a125e72bca5869bfb929db157d89d96";

  };
  homelab = {
    enable = true;
    baseDomain = "rebelduck.cc";
    cloudflare.dnsCredentialsFile =
      config.age.secrets.cloudflareDnsApiCredentials.path;
    timeZone = "America/Monterrey";
    mounts = {
      config = "/persist/opt/services";
      slow = "/mnt/mergerfs_slow";
      fast = "/mnt/cache";
      merged = "/mnt/user";
    };
    samba = {
      enable = true;
      passwordFile = config.age.secrets.sambaPassword.path;
      shares = {
        Backups = { path = "${hl.mounts.merged}/Backups"; };
        Documents = { path = "${hl.mounts.merged}/Documents"; };
        Games = { path = "${hl.mounts.merged}/Games"; };
        Media = { path = "${hl.mounts.merged}/Media"; };
        Music = { path = "${hl.mounts.merged}/Media/Music"; };
        Misc = { path = "${hl.mounts.merged}/Misc"; };
        TimeMachine = {
          path = "${hl.mounts.slow}/TimeMachine";
          "fruit:time machine" = "yes";
        };
        # YoutubeArchive = {
        #   path = "${hl.mounts.merged}/YoutubeArchive";
        # };
        # YoutubeCurrent = {
        #   path = "${hl.mounts.merged}/YoutubeCurrent";
        # };
      };
    };
    services = {
      enable = true;
      slskd = {
        enable = false;
        environmentFile = config.age.secrets.slskdEnvironmentFile.path;
      };
      backup = {
        enable = true;
        passwordFile = config.age.secrets.resticPassword.path;
        s3.enable = true;
        s3.url = "https://s3.us-west-002.backblazeb2.com/acrogenesis-homelab";
        s3.environmentFile = config.age.secrets.resticBackblazeEnv.path;
        local.enable = true;
        extraPaths = [ "${hl.mounts.merged}/Media/Photos" ];
      };
      keycloak = {
        enable = false;
        dbPasswordFile = config.age.secrets.keycloakDbPasswordFile.path;
        cloudflared = {
          tunnelId = "a219d447-9e7d-4ff9-a066-43a5e46e38cb";
          credentialsFile = config.age.secrets.keycloakCloudflared.path;
        };
      };
      radicale = {
        enable = false;
        passwordFile = config.age.secrets.radicaleHtpasswd.path;
      };
      immich = {
        enable = true;
        cudaMachineLearning.enable = true;
        mediaDir = "${hl.mounts.merged}/Media/Photos";
      };
      invoiceplane = { enable = false; };
      hermes.enable = true;
      homepage = {
        enable = true;
        # misc = [
        #   {
        #     PiKVM =
        #       let
        #         ip = config.homelab.networks.local.lan.reservations.pikvm.Address;
        #       in
        #       {
        #         href = "https://${ip}";
        #         siteMonitor = "https://${ip}";
        #         description = "Open-source KVM solution";
        #         icon = "pikvm.png";
        #       };
        #   }
        #   {
        #     FritzBox = {
        #       href = "http://192.168.178.1";
        #       siteMonitor = "http://192.168.178.1";
        #       description = "Cable Modem WebUI";
        #       icon = "avm-fritzbox.png";
        #     };
        #   }
        # ];
      };
      grafana = {
        enable = true;
        secretKeyFile = config.age.secrets.grafanaSecretKey.path;
      };
      # Watches archy (Valiot's k3s host) from a different site, so a power or internet loss
      # there still raises an alert (ntfy).
      uptime-kuma.enable = true;
      homeassistant.enable = true;
      matter-server.enable = true;
      jellyfin = {
        enable = true;
        cloudflared = {
          tunnelId = "f6122529-a59a-4b62-976c-5f6745b7b05b";
          credentialsFile = config.age.secrets.jellyfinCloudflared.path;
        };
      };
      paperless = {
        enable = true;
        passwordFile = config.age.secrets.paperlessPassword.path;
      };
      teslamate = {
        enable = true;
        secretsFile = config.age.secrets.teslamateEnv.path;
        grafana.enable = true;
      };
      sabnzbd.enable = true;
      sonarr.enable = true;
      radarr.enable = true;
      unpackerr = {
        enable = true;
        environmentFile = config.age.secrets.unpackerrEnvironmentFile.path;
        configText = ''
          # Preserve the existing headless service when upgrading to v1.
          [webserver]
          listen_addr = ""

          [[sonarr]]
          url = "http://127.0.0.1:8989"

          [[radarr]]
          url = "http://127.0.0.1:7878"
        '';
      };
      shelfarr = {
        enable = true;
        audiobookDir = "${hl.mounts.merged}/Media/Books";
        ebookDir = "${hl.mounts.merged}/Media/Books";
        downloadDir = "${hl.mounts.merged}/Downloads.tmp/Shelfarr";
      };
      grimmory = {
        enable = true;
        booksDir = "${hl.mounts.merged}/Media/Books";
        bookdropDir = "${hl.mounts.merged}/Media/Books/Bookdrop";
        environmentFile = config.age.secrets.grimmoryEnv.path;
      };
      flaresolverr.enable = true;
      bazarr.enable = true;
      prowlarr.enable = true;
      questarr.enable = true;
      seerr.enable = true;
      nextcloud = {
        enable = true;
        url = "files.${hl.baseDomain}";
        cloudflared = {
          tunnelId = "51350538-83fd-4ce4-8a8c-5f561e432c56";
          credentialsFile = config.age.secrets.nextcloudCloudflared.path;
        };
      };
      vaultwarden = {
        enable = true;
        url = "vault.${hl.baseDomain}";
        environmentFile = config.age.secrets.vaultwardenEnv.path;
        cloudflared = {
          tunnelId = "7f2164f9-b23d-4429-bebf-06eb66e3a7fc";
          credentialsFile = config.age.secrets.vaultwardenCloudflared.path;
        };
      };
      microbin = {
        enable = true;
        cloudflared = {
          tunnelId = "07d0a879-e05b-4e20-b4f8-a300623282b9";
          credentialsFile = config.age.secrets.microbinCloudflared.path;
        };
      };
      refun = {
        enable = true;
        package =
          inputs.refun.packages.${pkgs.stdenv.hostPlatform.system}.default;
        environmentFile = config.age.secrets.refunEnv.path;
      };
      miniflux = {
        enable = false;
        cloudflared = {
          tunnelId = "3e6b259f-ffdc-4730-bd8e-8e3c05600a28";
          credentialsFile = config.age.secrets.minifluxCloudflared.path;
        };
        adminCredentialsFile = config.age.secrets.minifluxAdminPassword.path;
      };
      navidrome = {
        enable = false;
        environmentFile = config.age.secrets.navidromeEnv.path;
        cloudflared = {
          tunnelId = "5ff1bb60-0716-4a0e-ab0d-4bc6dc1fe6fb";
          credentialsFile = config.age.secrets.navidromeCloudflared.path;
        };
      };
      audiobookshelf = {
        enable = true;
        cloudflared = {
          tunnelId = "c29b7d0d-ca0f-4db2-95ff-6b5b732e54f3";
          credentialsFile = config.age.secrets.audiobookshelfCloudflared.path;
        };
      };
      deluge.enable = true;
      wireguard-netns = {
        enable = false;
        configFile = config.age.secrets.wireguardCredentials.path;
        privateIP = "${wgBase}.2";
        dnsIP = wg.gateway;
      };
    };
  };
}
