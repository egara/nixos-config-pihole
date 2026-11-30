# Flake and Module Architecture

- **Main flake:** `flake.nix`
  - Inputs: `nixpkgs` (`nixos-unstable`) and `home-manager` (`follows = "nixpkgs"`).
  - Defined host: `nixosConfigurations.pihole` (`x86_64-linux`, `username = "egarcia"`).
  - `specialArgs` and `home-manager.extraSpecialArgs` pass `inputs` and `username`.
- **System modules (`modules/`):**
  - `modules/default.nix`: Entry point. Imports `containers.nix`, `storage.nix`, `timers.nix`, `user.nix` (and pending `./hardware-configuration.nix` on the target machine). Configures Nix (flakes, allowUnfree), networking, locale (`Europe/Madrid`, `es`), SSH, and base packages.
  - `modules/user.nix`: User `egarcia` (`isNormalUser = true`, primary group `users`, `extraGroups = [ "wheel" "docker" ]`) and `sudo`.
  - `modules/home.nix`: Home Manager configuration for `egarcia`.
  - `modules/containers.nix`: Docker daemon, `proxy` network, and `systemd` services for `docker compose`.
  - `modules/storage.nix`: `/mnt/data` mount and NFS server.
  - `modules/timers.nix`: `systemd` timers for maintenance scripts and nightly poweroff.

## Important Notes
- The primary group of `egarcia` on NixOS is `users` (not `egarcia`). Any `systemd.tmpfiles.rules` entry must use `egarcia users`.
- `system.stateVersion` and `home.stateVersion` are set to `"26.05"`.
