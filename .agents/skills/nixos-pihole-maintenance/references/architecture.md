# Flake and Module Architecture

- **Main flake:** `flake.nix`
  - Inputs: `nixpkgs` (`nixos-unstable`), `home-manager` (`follows = "nixpkgs"`), and `disko` (`follows = "nixpkgs"`).
  - Defined host: `nixosConfigurations.pihole` (`x86_64-linux`, `username = "egarcia"`).
  - `specialArgs` and `home-manager.extraSpecialArgs` pass `inputs` and `username`.
- **Disk & Installer:**
  - `disko-config.nix`: Declarative GPT layout on `/dev/sda` (`512M` EFI `vfat` at `/boot` + `100%` BTRFS `system` with `@`, `@home`, `@snapshots`).
  - `scripts/install.sh`: LiveCD installer script (`disko --mode zap_create_mount`, `nixos-install --flake .#pihole`, rsync to `/mnt/home/egarcia/Zero/nixos-config-pihole`).
- **System modules (`modules/`):**
  - `modules/default.nix`: Entry point. Imports `containers.nix`, `hardware-configuration.nix`, `storage.nix`, `timers.nix`, and `user.nix`. Configures `systemd-boot` (`/boot`, `configurationLimit = 4`), `zramSwap.enable = true`, Nix (flakes, allowUnfree), networking, locale (`Europe/Madrid`, `es`), SSH, and base packages.
  - `modules/hardware-configuration.nix`: Hardware-specific kernel/initrd modules (`x86_64-linux`, Intel microcode, generated with `--no-filesystems`).
  - `modules/user.nix`: User `egarcia` (`isNormalUser = true`, primary group `users`, `extraGroups = [ "wheel" "docker" ]`, declarative SSH key `rpi4.pub`) and `sudo`.
  - `modules/home.nix`: Home Manager configuration for `egarcia`.
  - `modules/containers.nix`: Docker daemon, `proxy` network, and `systemd` services for `docker compose`.
  - `modules/storage.nix`: `/mnt/defvol` mount (top-level BTRFS volume), `/mnt/data` local directory, and NFS server.
  - `modules/timers.nix`: `systemd` timers for maintenance scripts and nightly poweroff.

## Important Notes
- The primary group of `egarcia` on NixOS is `users` (not `egarcia`). Any `systemd.tmpfiles.rules` entry must use `egarcia users`.
- `system.stateVersion` and `home.stateVersion` are set to `"26.05"`.
