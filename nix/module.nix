# NixOS module running the stack from this flake's source (self) with a systemd service.
self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib) mkEnableOption mkOption types;
  cfg = config.services.serverDockerStack;
  stack = "${pkgs.bash}/bin/bash ${self}/ServerDockerStack.sh";
in
{
  options.services.serverDockerStack = {
    enable = mkEnableOption "Server Docker Stack";

    environmentFile = mkOption {
      # str, not path: a path literal would be copied into the world-readable Nix store
      type = types.str;
      example = lib.literalExpression "config.sops.secrets.ServerDockerStackEnv.path";
      description = "Runtime path of the stack's .env file (see example.env). Keep it out of the Nix store (sops-nix, agenix...).";
    };

    user = mkOption {
      type = types.str;
      default = "ServerDockerStack";
      description = "User running the stack (gets the docker group).";
    };

    serviceName = mkOption {
      type = types.str;
      default = "serverdockerstack";
      description = "Name of the systemd service.";
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.docker = {
      enable = true;
      daemon.settings."log-driver" = "local"; # Override with lib.mkForce if needed
    };

    systemd.services.${cfg.serviceName} = {
      description = "Server Docker Stack Manager";
      after = [
        "network.target"
        "docker.service"
      ];
      requires = [ "docker.service" ];
      wantedBy = [ "multi-user.target" ];
      path = [ pkgs.docker ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        WorkingDirectory = "${self}";
        # Static configs come from the store (root-owned, read-only), whatever the env file says
        Environment = "GENERAL_BASE_DOCKER_STATIC_CONFIG_PATH=${self}/static_config";
        ExecStart = "${stack} up ${cfg.environmentFile} ${self}";
        ExecStop = "${stack} down ${cfg.environmentFile} ${self}";
        User = cfg.user;
        Group = config.users.users.nobody.group;
      };
    };

    users.users.${cfg.user} = {
      isNormalUser = true;
      description = "Server Docker Stack User";
      extraGroups = [ "docker" ];
      shell = pkgs.bash;
    };
  };
}
