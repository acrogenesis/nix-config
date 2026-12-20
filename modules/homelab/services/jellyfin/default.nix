{ config, lib, pkgs, ... }:
let
  service = "jellyfin";
  cfg = config.homelab.services.${service};
  homelab = config.homelab;
  legacyCacheDir = "/var/cache/jellyfin";
in {
  options.homelab.services.${service} = {
    enable = lib.mkEnableOption { description = "Enable ${service}"; };
    configDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/${service}";
    };
    cacheDir = lib.mkOption {
      type = lib.types.str;
      default = "${cfg.configDir}/cache";
      description = "Persistent directory for Jellyfin's general cache.";
    };
    trickplayDir = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "${cfg.configDir}/native-trickplay";
      description = "Persistent directory for Native Trickplay previews.";
    };
    url = lib.mkOption {
      type = lib.types.str;
      default = "jellyfin.${homelab.baseDomain}";
    };
    homepage.name = lib.mkOption {
      type = lib.types.str;
      default = "Jellyfin";
    };
    homepage.description = lib.mkOption {
      type = lib.types.str;
      default = "The Free Software Media System";
    };
    homepage.icon = lib.mkOption {
      type = lib.types.str;
      default = "jellyfin.svg";
    };
    homepage.category = lib.mkOption {
      type = lib.types.str;
      default = "Media";
    };
    cloudflared.credentialsFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = lib.literalExpression ''
        pkgs.writeText "cloudflare-credentials.json" '''
        {"AccountTag":"secret","TunnelSecret":"secret","TunnelID":"secret"}
        '''
      '';
      description = "Path to the Cloudflare tunnel credentials JSON.";
    };
    cloudflared.tunnelId = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "00000000-0000-0000-0000-000000000000";
      description = "Cloudflare tunnel ID used to expose the service.";
    };
  };
  config = lib.mkIf cfg.enable (let upstream = "http://127.0.0.1:8096";
  in lib.mkMerge [
    {
      nixpkgs.overlays = [
        # Patch the cached upstream build instead of overriding installPhase:
        # an override recompiles jellyfin-web with webpack, which gets
        # OOM-killed on duck alongside the running services.
        (final: prev: {
          jellyfin-web =
            final.runCommand "jellyfin-web-${prev.jellyfin-web.version}" { } ''
              mkdir -p $out/share
              cp -r ${prev.jellyfin-web}/share/jellyfin-web $out/share/jellyfin-web
              chmod u+w $out/share/jellyfin-web $out/share/jellyfin-web/index.html
              sed -i "s#</head>#<script src=\"configurationpage?name=skip-intro-button.js\"></script></head>#" $out/share/jellyfin-web/index.html
            '';
        })
      ];
      users.users.${homelab.user}.extraGroups =
        lib.mkBefore [ "video" "render" ];
      systemd.tmpfiles.rules = [
        "d ${cfg.cacheDir}/mesa-shader-cache 0750 ${homelab.user} ${homelab.group} - -"
      ];
      services.${service} = {
        enable = true;
        user = homelab.user;
        group = homelab.group;
        dataDir = cfg.configDir;
        cacheDir = cfg.cacheDir;
      };
      # Jellyfin's daily cleanup removes files older than 30 days anywhere
      # under cacheDir, even if the plugin still considers them valid.
      systemd.services.jellyfin-cache-migration = {
        description = "Configure and migrate Native Trickplay previews";
        before = [ "jellyfin.service" ];
        unitConfig.RequiresMountsFor = [ cfg.configDir cfg.cacheDir ];
        serviceConfig = {
          Type = "oneshot";
          User = homelab.user;
          Group = homelab.group;
          TimeoutStartSec = "30min";
        };
        script = ''
          exec ${lib.getExe pkgs.python3} ${./migrate_trickplay.py} ${
            lib.escapeShellArgs [
              "${cfg.configDir}/plugins/configurations/Jellyfin.Plugin.NativeTrickplay.xml"
              cfg.trickplayDir
              "${cfg.cacheDir}/native-trickplay"
              "${legacyCacheDir}/native-trickplay"
            ]
          }
        '';
      };
      systemd.services.jellyfin = {
        after = [ "jellyfin-cache-migration.service" ];
        requires = [ "jellyfin-cache-migration.service" ];
        # Changing an inactive oneshot alone doesn't restart a running server.
        restartTriggers =
          [ config.systemd.services.jellyfin-cache-migration.script ];
      };
      systemd.services.jellyfin.serviceConfig.Environment = [
        "JELLYFIN_WEB_DIR=${pkgs.jellyfin-web}/share/jellyfin-web"
        "XDG_CACHE_HOME=${cfg.cacheDir}"
        "MESA_SHADER_CACHE_DIR=${cfg.cacheDir}/mesa-shader-cache"
      ];
      systemd.services.jellyfin.serviceConfig = {
        PrivateDevices = lib.mkForce false;
        DeviceAllow = [
          "/dev/dri/renderD128"
          "/dev/nvidia0"
          "/dev/nvidiactl"
          "/dev/nvidia-uvm"
          "/dev/nvidia-uvm-tools"
          "/dev/nvidia-modeset"
        ];
      };
      services.caddy.virtualHosts."${cfg.url}" = {
        useACMEHost = homelab.baseDomain;
        extraConfig = ''
          reverse_proxy ${upstream}
        '';
      };
    }
    (lib.mkIf (cfg.cloudflared.credentialsFile != null
      && cfg.cloudflared.tunnelId != null) {
        services.cloudflared = {
          enable = true;
          tunnels.${cfg.cloudflared.tunnelId} = {
            credentialsFile = cfg.cloudflared.credentialsFile;
            default = "http_status:404";
            ingress."${cfg.url}".service = upstream;
          };
        };
      })
  ]);

}
