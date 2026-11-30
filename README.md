# nixos-config-pihole

Declarative **NixOS (Flakes + Home Manager)** configuration for the `pihole` home server (`x86_64-linux`), migrated from Ansible playbooks (`rpi4`).

Secrets and `docker-compose.yml` files are **not stored in this repository or in `/nix/store`**: they live in `/home/egarcia/drive/raspberry_pi_4/docker/` and are restored encrypted from Dropbox via **Duplicati**.

---

## Repository Structure

- `flake.nix` — Flake definition (`nixosConfigurations.pihole`, `nixpkgs` unstable, and `home-manager`).
- `modules/default.nix` — Base system configuration (static IP, SSH, localization, packages).
- `modules/user.nix` — `egarcia` user and `sudo` configuration.
- `modules/home.nix` — Home Manager configuration for `egarcia`.
- `modules/containers.nix` — Docker daemon, external `proxy` network, and `systemd` services for Traefik, Duplicati, and Pi-hole.
- `modules/storage.nix` — `/mnt/data` mount and NFS server (`192.168.1.0/24`).
- `modules/timers.nix` — `systemd` timers (maintenance scripts and daily 01:00 poweroff).
- `AGENTS.md` and `.agents/skills/nixos-pihole-maintenance/` — Rules and modular documentation for LLMs.

---

## Setup From Scratch

### 0. Base NixOS Preparation
1. Install base NixOS on the target server and generate `hardware-configuration.nix`:
   ```bash
   sudo nixos-generate-config --show-hardware-config > modules/hardware-configuration.nix
   ```
2. Uncomment `./hardware-configuration.nix` in `modules/default.nix`.
3. Check the actual network interface name with `ip link` and update `modules/default.nix` if it is not `eth0` (configured static IP: `192.168.1.30/24`, gateway `192.168.1.1`).
4. Ensure `networking.nameservers` in `modules/default.nix` temporarily points to `[ "8.8.8.8" ]` (required before Pi-hole is restored).
5. Apply the initial configuration:
   ```bash
   sudo nixos-rebuild switch --flake .#pihole
   ```
6. Change the default password for `egarcia` using `passwd`.

---

### Phase 1: Traefik and Duplicati Bootstrap
NixOS will already have created `/home/egarcia/drive/raspberry_pi_4/docker` and the `proxy` Docker network.

1. Manually copy the initial **Traefik** (`conf/traefik.yml`, `conf/acme.json` with `600` permissions, and `docker-compose.yml`) and **Duplicati** (`docker-compose.yml`) folders to:
   - `/home/egarcia/drive/raspberry_pi_4/docker/traefik/`
   - `/home/egarcia/drive/raspberry_pi_4/docker/duplicati/`
2. Start both services via `systemd`:
   ```bash
   sudo systemctl start docker-traefik docker-duplicati
   ```
3. Verify they are running:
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
