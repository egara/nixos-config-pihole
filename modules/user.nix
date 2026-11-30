{
  username,
  ...
}:

{
  # Administrator account. Don't forget to change the default password with `passwd`.
  users.users.${username} = {
    password = "administrador";
    isNormalUser = true;
    description = "Eloy";
    extraGroups = [
      "wheel"
      "docker"
    ];
  };

  # Sudo configuration
  security.sudo = {
    enable = true;
    execWheelOnly = false;
    wheelNeedsPassword = true;
    extraConfig = "#includedir /etc/sudoers.d";
  };
}
