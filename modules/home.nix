{
  pkgs,
  username,
  ...
}:

{
  home = {
    username = "${username}";
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";

    # User-specific CLI packages can be added here
    packages = with pkgs; [
      # Example: tmux, bat, ripgrep, etc.
    ];
  };

  programs.home-manager.enable = true;
}
