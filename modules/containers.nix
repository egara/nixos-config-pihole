{
  pkgs,
  ...
}:

{
  # Docker daemon
  virtualisation.docker = {
    enable = true;
    storageDriver = "overlay2";
  };

  # Docker Compose
  environment.systemPackages = with pkgs; [
    docker-compose
  ];
}
