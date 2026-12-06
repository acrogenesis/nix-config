{ config, lib, pkgs, ... }:
let
  cfg = config.homelab.services.hermes;
  desktopHost = "hermes-desktop.${config.homelab.baseDomain}";
  proxy = port: {
    useACMEHost = config.homelab.baseDomain;
    extraConfig = ''
      @trusted remote_ip private_ranges 100.64.0.0/10
      handle @trusted {
        reverse_proxy 127.0.0.1:${toString port}
      }
      respond 403
    '';
  };
  # Use Hermes' managed settings so model selection and credentials stay writable.
  settings = pkgs.writeText "hermes-config.yaml" ''
    webapp:
      enabled: true
      host: 0.0.0.0
      port: 9120
      public_url: "https://${cfg.url}"
    dashboard:
      public_url: "https://${desktopHost}"
      trusted_proxies:
        - 10.88.0.1  # Host Caddy via the default Podman bridge
  '';
in {
  options.homelab.services.hermes = {
    enable = lib.mkEnableOption "Hermes Agent";
    configDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/hermes";
    };
    url = lib.mkOption {
      type = lib.types.str;
      default = "hermes.${config.homelab.baseDomain}";
    };
    homepage = {
      name = lib.mkOption {
        type = lib.types.str;
        default = "Hermes Agent";
      };
      description = lib.mkOption {
        type = lib.types.str;
        default = "Personal AI agent workspace";
      };
      icon = lib.mkOption {
        type = lib.types.str;
        default = "hermes-agent.svg";
      };
      category = lib.mkOption {
        type = lib.types.str;
        default = "Services";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    # The upstream image runs the agent as UID/GID 10000.
    systemd.tmpfiles.rules = [ "d ${cfg.configDir} 0700 10000 10000 -" ];
    virtualisation.podman.enable = true;
    virtualisation.oci-containers.containers.hermes = {
      # v0.23.6 multi-architecture index. Podman accepts a digest on its own.
      image =
        "docker.io/nousresearch/hermes-agent@sha256:0baca7f8fc79c3cac0b06d3537e8d2e98b5ee1283f2d7d73a763d42cabfa579b";
      cmd = [ "gateway" "run" ];
      environment.HERMES_DASHBOARD = "1";
      ports = [ "127.0.0.1:9119:9119" "127.0.0.1:9120:9120" ];
      volumes = [
        "${cfg.configDir}:/opt/data"
        "${settings}:/etc/hermes/config.yaml:ro"
      ];
    };
    services.caddy.virtualHosts = {
      ${cfg.url} = proxy 9120;
      ${desktopHost} = proxy 9119;
    };
  };
}
