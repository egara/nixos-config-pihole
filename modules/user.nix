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
    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCsa/Eo8VSd+QtdxIt17c69KMqACzVzjhbQGiwmNm/vj+Tx3wfH1G1s4n0aOhEyakI5n1/CZOMpvzCbw0YMotNLTivEOaXjkGA0eGe2tR3D9gz1oHiqGwu2VK9ovnXFNvIIFTKX4+jcxHrjVMrxucWD8Hv0505bbWZIRC1SNNRrbBGjyDUz7YMgpBGx4e9fudc5GxOEXFt6qzV/LsaYWnjutpjqeXNk9/f1ohj3PBHdMNUdc0bFgZLD9ZuSa/xHUO9Jf+4mflhSxIgEOQo1ixsBFMdmk0+35F/89dYAofqNmiiU1x4t/kTeA4gQ3uTRWktPK3AHva61KGk3aGMwnuAJrbQZ3FZF//PvLl6WUBngAURH9qCM2IDFXcorxopGARrn15jSFLO4Zv93RI/QOcBXRQlyABezkihgfoEkJC4fg/AjAcSvJq0aKMABHTQtWyPmmqnblUU74zaOzsAn8mhxgOOVltghyo6Se1dLP+p+mckyFRJGahliVnL6gHprA4k= egarcia@ironman"
    ];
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
