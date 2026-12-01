{ config, lib, ... }:
let
  cfg = config.homelab.services.immich;
  homelab = config.homelab;
  modelRevision = "main";
  nvidiaCdiService = "nvidia-container-toolkit-cdi-generator.service";
in {
  options.homelab.services.immich = {
    enable =
      lib.mkEnableOption "Self-hosted photo and video management solution";
    cudaMachineLearning.enable =
      lib.mkEnableOption "Immich machine learning with NVIDIA CUDA";
    user = lib.mkOption {
      default = "immich";
      type = lib.types.str;
      description = ''
        User to run the Immich container as
      '';
    };
    group = lib.mkOption {
      default = config.homelab.group;
      type = lib.types.str;
      description = ''
        Group to run the Immich container as
      '';
    };
    mediaDir = lib.mkOption {
      type = lib.types.str;
      default = "${config.homelab.mounts.merged}/Photos/Immich";
    };
    configDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/immich";
      description = "Directory containing Immich application state.";
    };
    url = lib.mkOption {
      type = lib.types.str;
      default = "photos.${homelab.baseDomain}";
    };
    homepage.name = lib.mkOption {
      type = lib.types.str;
      default = "Immich";
    };
    homepage.description = lib.mkOption {
      type = lib.types.str;
      default = "Self-hosted photo and video management solution";
    };
    homepage.icon = lib.mkOption {
      type = lib.types.str;
      default = "immich.svg";
    };
    homepage.category = lib.mkOption {
      type = lib.types.str;
      default = "Media";
    };
  };
  config = lib.mkIf cfg.enable {
    systemd.tmpfiles.rules = [
      "d ${cfg.mediaDir} 0775 ${cfg.user} ${homelab.group} - -"
      "d ${cfg.configDir} 0770 ${cfg.user} ${homelab.group} - -"
      "d /var/cache/immich-machine-learning/matplotlib 0770 ${cfg.user} ${homelab.group} - -"
      # Immich expects an encoded-video directory with a marker file for health checks.
      "d ${cfg.mediaDir}/encoded-video 0775 ${cfg.user} ${homelab.group} - -"
      "f ${cfg.mediaDir}/encoded-video/.immich 0664 ${cfg.user} ${homelab.group} - -"
    ];
    users.users.${cfg.user}.extraGroups = lib.mkBefore [ "video" "render" ];
    services.immich = {
      user = cfg.user;
      group = homelab.group;
      enable = true;
      port = 2283;
      mediaLocation = "${cfg.mediaDir}";
      machine-learning.environment.MACHINE_LEARNING_MODEL_REVISION =
        lib.mkIf cfg.cudaMachineLearning.enable modelRevision;
    };
    virtualisation.oci-containers.containers.immich-ml-cuda =
      lib.mkIf cfg.cudaMachineLearning.enable {
        image =
          "ghcr.io/immich-app/immich-machine-learning:v${config.services.immich.package.version}-cuda";
        devices = [ "nvidia.com/gpu=0" ];
        ports = [ "127.0.0.1:3004:3003" ];
        volumes = [ "immich-ml-cuda-models:/cache" ];
        extraOptions = [ "--memory=3g" ];
        environment = {
          MACHINE_LEARNING_MODEL_REVISION = modelRevision;
          MACHINE_LEARNING_REQUEST_THREADS = "1";
          MACHINE_LEARNING_MAX_BATCH_SIZE__OCR = "2";
          MACHINE_LEARNING_MODEL_TTL = "60";
        };
      };
    systemd.services = {
      immich-server.serviceConfig.RequiresMountsFor = [ cfg.mediaDir ];
      immich-server.serviceConfig.DeviceAllow = [
        "/dev/dri/renderD128"
        "/dev/nvidia0"
        "/dev/nvidiactl"
        "/dev/nvidia-uvm"
        "/dev/nvidia-uvm-tools"
        "/dev/nvidia-modeset"
      ];
      immich-server.serviceConfig.PrivateDevices = lib.mkForce false;
      immich-machine-learning.serviceConfig.Environment =
        [ "MPLCONFIGDIR=/var/cache/immich-machine-learning/matplotlib" ];
      podman-immich-ml-cuda = lib.mkIf cfg.cudaMachineLearning.enable {
        requires = [ nvidiaCdiService ];
        after = [ nvidiaCdiService ];
      };
    };
    services.caddy.virtualHosts."${cfg.url}" = {
      useACMEHost = homelab.baseDomain;
      extraConfig = ''
        reverse_proxy http://${config.services.immich.host}:${
          toString config.services.immich.port
        }
      '';
    };
  };

}
