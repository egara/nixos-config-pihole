{
  pkgs,
  username,
  ...
}:

let
  dockerBaseDir = "/home/${username}/drive/raspberry_pi_4/docker";

  # Helper to manage a docker-compose stack via systemd without storing secrets in /nix/store.
  # The service stays inactive until its docker-compose.yml exists on disk.
  mkComposeService =
    {
      name,
      after ? [ ],
      extraServiceConfig ? { },
    }:
    let
      stackDir = "${dockerBaseDir}/${name}";
      composeBin = "${pkgs.docker-compose}/bin/docker-compose";
    in
    {
      description = "Docker Compose stack for ${name}";
      after = [
        "docker.service"
        "docker-proxy-network.service"
      ]
      ++ after;
      requires = [
        "docker.service"
        "docker-proxy-network.service"
      ];
      wantedBy = [ "multi-user.target" ];
      unitConfig.ConditionPathExists = "${stackDir}/docker-compose.yml";
      path = [
        pkgs.docker
        pkgs.docker-compose
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        WorkingDirectory = stackDir;
        ExecStart = "${composeBin} up -d";
        ExecStop = "${composeBin} down";
      }
      // extraServiceConfig;
    };
in
{
  # Docker daemon
  virtualisation.docker = {
    enable = true;
    storageDriver = "overlay2";
    daemon.settings = {
      # Allow containers to resolve DNS independently of host resolv.conf
      dns = [
        "1.1.1.1"
        "8.8.8.8"
      ];
    };
  };

  # Ensure base directory for container data/compose files exists
  systemd.tmpfiles.rules = [
    "d /home/${username}/drive 0775 ${username} users -"
    "d /home/${username}/drive/raspberry_pi_4 0775 ${username} users -"
    "d ${dockerBaseDir} 0775 ${username} users -"
  ];

  systemd.services = {
    # Ensure the external 'proxy' Docker network used by Traefik and services exists
    docker-proxy-network = {
      description = "Ensure Docker 'proxy' network exists";
      after = [ "docker.service" ];
      requires = [ "docker.service" ];
      wantedBy = [ "multi-user.target" ];
      path = [ pkgs.docker ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        docker network inspect proxy >/dev/null 2>&1 || docker network create proxy
      '';
    };

    # Phase 1: Bootstrap stacks (copied manually before Duplicati restore)
    docker-traefik = mkComposeService {
      name = "traefik";
    };

    docker-duplicati = mkComposeService {
      name = "duplicati";
      after = [ "docker-traefik.service" ];
    };

    # Phase 2: Restored stack (starts automatically once restored by Duplicati)
    docker-pihole = mkComposeService {
      name = "pihole";
      after = [ "docker-traefik.service" ];
      extraServiceConfig = {
        # Ensure Pi-hole listens on all interfaces (non-interactive equivalent of `pihole -a -i all`)
        ExecStartPost = "-${pkgs.docker}/bin/docker exec pihole pihole -a -i all";
      };
    };
  };

  # Docker Compose
  environment.systemPackages = with pkgs; [
    docker-compose
  ];
}
