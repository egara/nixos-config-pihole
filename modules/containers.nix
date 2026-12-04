{
  config,
  pkgs,
  username,
  ...
}:

let
  dockerBaseDir = "/home/${username}/drive/raspberry_pi_4/docker";

  # Helper to manage a docker-compose stack via systemd without storing secrets in /nix/store.
  # When bootstrapDir is set, copies secret-free templates once if docker-compose.yml is missing.
  # Otherwise, the service stays inactive until its docker-compose.yml is restored on disk.
  mkComposeService =
    {
      name,
      after ? [ ],
      envFile ? null,
      bootstrapDir ? null,
      extraServiceConfig ? { },
    }:
    let
      stackDir = "${dockerBaseDir}/${name}";
      composeBin = "${pkgs.docker-compose}/bin/docker-compose";
      envArg = if envFile != null then "--env-file ${envFile} " else "";
      bootstrapScript = pkgs.writeShellScript "bootstrap-${name}" ''
        if [ ! -f "${stackDir}/docker-compose.yml" ]; then
          mkdir -p "${stackDir}"
          cp -rn --no-preserve=mode "${bootstrapDir}/." "${stackDir}/"
          chown -R ${username}:users "${stackDir}"
        fi
      '';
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
      unitConfig =
        if bootstrapDir == null then
          { ConditionPathExists = "${stackDir}/docker-compose.yml"; }
        else
          { };
      path = [
        pkgs.docker
        pkgs.docker-compose
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        WorkingDirectory = stackDir;
        ExecStart = "${composeBin} ${envArg}up -d";
        ExecStop = "${composeBin} ${envArg}down";
      }
      // (if bootstrapDir != null then { ExecStartPre = "${bootstrapScript}"; } else { })
      // extraServiceConfig;
    };
in
{
  # Kernel modules required by containers using legacy iptables (e.g. WireGuard / wg-easy)
  boot.kernelModules = [
    "ip_tables"
    "iptable_nat"
    "iptable_filter"
  ];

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

  # Ensure base directory for container data/compose files and Traefik acme.json exist
  systemd.tmpfiles.rules = [
    "d /home/${username}/drive 0775 ${username} users -"
    "d /home/${username}/drive/raspberry_pi_4 0775 ${username} users -"
    "d ${dockerBaseDir} 0775 ${username} users -"
    "d ${dockerBaseDir}/duplicati 0775 ${username} users -"
    "d ${dockerBaseDir}/traefik 0775 ${username} users -"
    "d ${dockerBaseDir}/traefik/conf 0775 ${username} users -"
    "f ${dockerBaseDir}/traefik/conf/acme.json 0600 ${username} users -"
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

    # Phase 1: Bootstrap stacks (templates copied if missing, env vars injected from sops-nix)
    docker-traefik = mkComposeService {
      name = "traefik";
      envFile = config.sops.templates."traefik.env".path;
      bootstrapDir = ../bootstrap/traefik;
    };

    docker-duplicati = mkComposeService {
      name = "duplicati";
      after = [ "docker-traefik.service" ];
      envFile = config.sops.templates."duplicati.env".path;
      bootstrapDir = ../bootstrap/duplicati;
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
