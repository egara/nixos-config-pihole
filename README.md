# nixos-config-pihole

Declarative **NixOS (Flakes + Home Manager)** configuration for the `pihole` home server (`x86_64-linux`), migrated from Ansible playbooks (`rpi4`).

Secrets and `docker-compose.yml` files are **not stored in this repository or in `/nix/store`**: they live in `/home/egarcia/drive/raspberry_pi_4/docker/` and are restored encrypted from Dropbox via **Duplicati**.

---

## Repository Structure

- `flake.nix` — Flake definition (`nixosConfigurations.pihole`, `nixpkgs` unstable, `home-manager`, and `disko`).
- `disko-config.nix` — Declarative disk layout for `/dev/sda` (`512M` EFI on `/boot` + BTRFS with `@`, `@home`, `@snapshots` subvolumes).
- `scripts/install.sh` — LiveCD installation script (runs `disko`, `nixos-install`, and copies the repo to `/home/egarcia/Zero/nixos-config-pihole`).
- `modules/default.nix` — Base system configuration (`systemd-boot`, `zramSwap`, static IP, SSH, localization, packages).
- `modules/user.nix` — `egarcia` user and `sudo` configuration.
- `modules/home.nix` — Home Manager configuration for `egarcia`.
- `modules/containers.nix` — Docker daemon, external `proxy` network, and `systemd` services for Traefik, Duplicati, and Pi-hole.
- `modules/storage.nix` — `/mnt/data` mount and NFS server (`192.168.1.0/24`).
- `modules/timers.nix` — `systemd` timers (maintenance scripts and daily 01:00 poweroff).
- `bootstrap/` — Secret-free templates (`traefik/` and `duplicati/`) for Phase 1 bootstrap.
- `AGENTS.md` and `.agents/skills/nixos-pihole-maintenance/` — Rules and modular documentation for LLMs.

---

## Setup From Scratch

### 0. Direct Installation from NixOS LiveCD (`disko` + BTRFS)
1. Boot the target server from a **NixOS LiveCD** (as a regular user, e.g. `nixos`).
2. Verify that the target 512 GB disk is `/dev/sda` (`lsblk`) and check the network interface name (`ip link`; `modules/default.nix` expects `enp1s0` with static IP `192.168.1.30/24`, gateway `192.168.1.1`, and temporary DNS `8.8.8.8`).
3. Clone this repository into `~/Zero/nixos-config-pihole` (if `git` is not available in the LiveCD shell, run `nix-shell -p git` first):
   ```bash
   mkdir -p ~/Zero
   git clone https://github.com/egara/nixos-config-pihole.git ~/Zero/nixos-config-pihole
   cd ~/Zero/nixos-config-pihole
   ```
4. If `modules/hardware-configuration.nix` is not yet committed for this hardware, generate it **without filesystems** (since `disko-config.nix` manages `/` and `/boot`, and `modules/storage.nix` manages `/mnt/defvol` and `/mnt/data`) and stage it:
   ```bash
   sudo nixos-generate-config --no-filesystems --show-hardware-config > modules/hardware-configuration.nix
   git add -N modules/hardware-configuration.nix
   ```
   *(Make sure `./hardware-configuration.nix` is uncommented in `modules/default.nix`.)*
5. Run the automated installation script (as a **regular user**, not `root` — it will prompt for `sudo`):
   ```bash
   ./scripts/install.sh
   ```
   This will:
   - Partition and format `/dev/sda` with `disko` (`512M` EFI on `/boot` + BTRFS `system` label with `@` → `/`, `@home` → `/home`, and `@snapshots`).
   - Create `/mnt/mnt/defvol` for the top-level BTRFS volume (`subvol=/`).
   - Run `nixos-install --no-root-password --flake .#pihole`.
   - Copy the repository to `/mnt/home/egarcia/Zero/nixos-config-pihole` and set `origin` to SSH (`git@github.com:egara/nixos-config-pihole.git`).
6. Reboot into the installed system, log in (or SSH), and set the password for `egarcia` using `passwd`.
   *(Note: `systemd-boot` keeps the last 10 generations at `/boot`, so you can roll back from the boot menu or with `sudo nixos-rebuild switch --rollback`.)*

---

### Phase 1: Traefik and Duplicati Bootstrap
NixOS will already have created `/home/egarcia/drive/raspberry_pi_4/docker` and the `proxy` Docker network.

1. Copy the secret-free bootstrap templates from `bootstrap/` into the runtime Docker directory:
   ```bash
   cp -r bootstrap/traefik /home/egarcia/drive/raspberry_pi_4/docker/
   cp -r bootstrap/duplicati /home/egarcia/drive/raspberry_pi_4/docker/
   ```
2. Create the `.env` files from the examples and fill in your secrets:
   ```bash
   cp /home/egarcia/drive/raspberry_pi_4/docker/traefik/.env.example /home/egarcia/drive/raspberry_pi_4/docker/traefik/.env
   cp /home/egarcia/drive/raspberry_pi_4/docker/duplicati/.env.example /home/egarcia/drive/raspberry_pi_4/docker/duplicati/.env
   nano /home/egarcia/drive/raspberry_pi_4/docker/traefik/.env
   nano /home/egarcia/drive/raspberry_pi_4/docker/duplicati/.env
   ```
3. Create an empty `acme.json` with strict permissions for Traefik:
   ```bash
   touch /home/egarcia/drive/raspberry_pi_4/docker/traefik/conf/acme.json
   chmod 600 /home/egarcia/drive/raspberry_pi_4/docker/traefik/conf/acme.json
   ```
4. Start both services via `systemd`:
   ```bash
   sudo systemctl start docker-traefik docker-duplicati
   ```
5. Verify they are running:
   ```bash
   docker ps
   ```

---

### Manual Step: Restore from Dropbox with Duplicati
1. Open the Duplicati web UI (`https://duplicati.estoes.es` or `http://192.168.1.30:8200`).
2. Restore your Dropbox backup into `/home/egarcia/drive/raspberry_pi_4`.
3. **Important path check:** If your restored Pi-hole `docker-compose.yml` still mounts `/home/ubuntu/drive/raspberry_pi_4/...`, update those paths to `/home/egarcia/drive/raspberry_pi_4/...`.

---

### Phase 2: Pi-hole, Local DNS, and Storage
1. Start the Pi-hole service (it will automatically detect the restored `docker-compose.yml`):
   ```bash
   sudo systemctl start docker-pihole
   ```
2. Verify Pi-hole resolves DNS queries from the server itself:
   ```bash
   dig @192.168.1.30 google.com
   ```
3. Update `networking.nameservers` in `modules/default.nix` to use Pi-hole as the local DNS:
   ```nix
   nameservers = [
     "192.168.1.30"
   ];
   ```
4. *(Recommended)* Check your USB drive UUID with `blkid` and replace `/dev/sda1` in `modules/storage.nix` with `/dev/disk/by-uuid/<UUID>`.
5. Apply the changes:
   ```bash
   sudo nixos-rebuild switch --flake .#pihole
   ```
   *(On NixOS `systemd-resolved` is disabled by default, so port 53 is free for Pi-hole and `/etc/resolv.conf` is updated automatically).*

---

## Useful Maintenance Commands

```bash
# Check status of systemd-managed Docker stacks
systemctl status docker-proxy-network docker-traefik docker-duplicati docker-pihole

# List scheduled timers (scripts and nightly poweroff)
systemctl list-timers

# Inspect logs for a service or script
journalctl -u docker-pihole -n 50 --no-pager
journalctl -u pihole-check -n 50 --no-pager
```
