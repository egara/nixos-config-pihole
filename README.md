# nixos-config-pihole

Declarative **NixOS (Flakes + Home Manager)** configuration for the `pihole` home server (`x86_64-linux`), migrated from Ansible playbooks (`rpi4`).

Secrets and `docker-compose.yml` files are **not stored in this repository or in `/nix/store`**: they live in `/home/egarcia/drive/raspberry_pi_4/docker/` and are restored encrypted from Dropbox via **Duplicati**.

---

## Repository Structure

- `flake.nix` — Flake definition (`nixosConfigurations.pihole`, `nixpkgs` unstable, `home-manager`, `disko`, and `sops-nix`).
- `disko-config.nix` — Declarative disk layout for `/dev/sda` (`512M` EFI on `/boot` + BTRFS with `@`, `@home`, `@snapshots` subvolumes).
- `.sops.yaml` & `secrets/secrets.yaml` — SOPS/age configuration and encrypted Phase 1 secrets (decrypted in RAM by `sops-nix`).
- `scripts/install.sh` — LiveCD installation script (runs `disko`, installs `/var/lib/sops-nix/key.txt` if present, runs `nixos-install`, and copies the repo to `/home/egarcia/Zero/nixos-config-pihole`).
- `modules/default.nix` — Base system configuration (`systemd-boot`, `zramSwap`, static IP, SSH, localization, packages).
- `modules/secrets.nix` — `sops-nix` configuration rendering `traefik.env` and `duplicati.env` in `/run/secrets/rendered/`.
- `modules/user.nix` — `egarcia` user and `sudo` configuration.
- `modules/home.nix` — Home Manager configuration for `egarcia`.
- `modules/containers.nix` — Docker daemon, external `proxy` network, and `systemd` services for Traefik, Duplicati, and Pi-hole.
- `modules/storage.nix` — `/mnt/defvol` mount (top-level BTRFS volume), `/mnt/data` directory, and NFS server (`192.168.1.0/24`).
- `modules/timers.nix` — `systemd` timers (maintenance scripts and daily 01:00 poweroff).
- `bootstrap/` — Secret-free templates (`traefik/` and `duplicati/`) for Phase 1 bootstrap.
- `AGENTS.md` and `.agents/skills/nixos-pihole-maintenance/` — Rules and modular documentation for LLMs.

---

## Setup From Scratch

### 0. Direct Installation from NixOS LiveCD (`disko` + BTRFS)
1. Boot the target server from a **NixOS LiveCD** (as a regular user, e.g. `nixos`).
2. Verify that the target 512 GB disk is `/dev/sda` (`lsblk`) and check the network interface name (`ip link`; `modules/default.nix` expects `enp1s0` with static IP `192.168.1.30/24`, gateway `192.168.1.1`, and temporary DNS `8.8.8.8`).
3. *(Optional, for automatic `sops-nix` decryption on first boot)* Copy your dedicated `age` key (`~/.ssh/pihole_age.key` from your workstation) to `~/.ssh/pihole_age.key` or `/tmp/pihole_age.key` on the LiveCD.
4. Run the one-line installer (clones the repo, partitions `/dev/sda` with `disko`, installs `/var/lib/sops-nix/key.txt` if present, runs `nixos-install`, and copies the repo to `/home/egarcia/Zero/nixos-config-pihole`):
   ```bash
   curl -sL https://raw.githubusercontent.com/egara/nixos-config-pihole/main/scripts/install.sh | bash
   ```
   *(If `git` is not included in your LiveCD image, run `nix-shell -p git` first.)*
5. Reboot into the installed system, log in (or SSH), and set the password for `egarcia` using `passwd`.
   *(Note: `systemd-boot` keeps the last 4 generations at `/boot`, so you can roll back from the boot menu or with `sudo nixos-rebuild switch --rollback`.)*

---

### Phase 1: Traefik and Duplicati Bootstrap (Automated with `sops-nix`)
NixOS automatically prepares `/home/egarcia/drive/raspberry_pi_4/docker`, copies the secret-free `bootstrap/traefik` and `bootstrap/duplicati` templates (if not already present), creates an empty `acme.json` (`0600`), creates the `proxy` Docker network, decrypts `traefik.env` / `duplicati.env` into `/run/secrets/rendered/` from `secrets/secrets.yaml` (using `/var/lib/sops-nix/key.txt`), and starts both services.

1. *(If not already populated)* Edit `secrets/secrets.yaml` from your workstation (`sops secrets/secrets.yaml`) to set the 5 Phase 1 values (`DUCKDNS_TOKEN`, `CF_DNS_API_TOKEN`, `TRAEFIK_BASICAUTH_USERS`, `SETTINGS_ENCRYPTION_KEY`, `DUPLICATI_WEBSERVICE_PASSWORD`), commit, and push.
2. On the server (if you updated `secrets/secrets.yaml` after installation), pull and apply:
   ```bash
   cd ~/Zero/nixos-config-pihole
   git pull
   sudo nixos-rebuild switch --flake .#pihole
   ```
3. Verify both containers are running:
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
4. Apply the changes:
   ```bash
   sudo nixos-rebuild switch --flake .#pihole
   ```
   *(On NixOS `systemd-resolved` is disabled by default, so port 53 is free for Pi-hole and `/etc/resolv.conf` is updated automatically).*

---

### Phase 3: Self-Hosted VPN (`Headscale` + `Headplane` + NixOS `tailscale`)
`modules/default.nix` enables `services.tailscale` with `useRoutingFeatures = "server"` so `pihole` can act as a **Subnet Router** (`192.168.1.0/24`) and **Exit Node** for the self-hosted **Headscale + Headplane** stack (`https://headscale.estoes.es:8443` and `/admin`) running via Docker Compose in `/home/egarcia/drive/raspberry_pi_4/docker/headscale/`.

#### What Duplicati Restores vs. Manual Steps on a Fresh Install
- **Covered by Duplicati backup (`/home/egarcia/drive/raspberry_pi_4/docker/`):**
  - `headscale/` (`docker-compose.yaml`, `headscale-config/config.yaml`, `headscale-data/db.sqlite`, `headscale-data/noise_private.key`, `headplane-config/config.yaml`, `headplane-data/`, `headplane-api-key.txt`).
  - `cloudflare-ddns/docker-compose.yaml` (including `cloudflare-ddns-unproxied` for `headscale.estoes.es` with `PROXIED=false`).
  - `pihole/` Local DNS (`192.168.1.30 headscale.estoes.es headscale` in `pihole.toml`, needed so `pihole` and LAN clients resolve `headscale.estoes.es` locally instead of hitting the router's WAN IP).
- **NOT covered by Duplicati (host state in `/var/lib/tailscale/`):**
  - After a fresh NixOS installation, `pihole` generates a new Tailscale machine key, so it must be re-registered in Headscale and have its routes re-approved.
  - Because `headscale` and `cloudflare-ddns` are not `systemd`-managed in `modules/containers.nix`, start them with `docker-compose up -d` after restoring the backup.

#### Step-by-Step Setup / Re-registration
1. Start the `cloudflare-ddns` and `headscale` stacks (if not already running):
   ```bash
   cd /home/egarcia/drive/raspberry_pi_4/docker/cloudflare-ddns && docker-compose up -d
   cd /home/egarcia/drive/raspberry_pi_4/docker/headscale && docker-compose up -d
   ```
2. *(First-time setup only, if `db.sqlite` is brand new)* Create the Headscale user and an API key for Headplane:
   ```bash
   docker exec headscale headscale users create egarcia
   docker exec headscale headscale apikeys create --expiration 365d > /home/egarcia/drive/raspberry_pi_4/docker/headscale/headplane-api-key.txt
   chmod 600 /home/egarcia/drive/raspberry_pi_4/docker/headscale/headplane-api-key.txt
   ```
3. *(Fresh NixOS reinstall only)* If an old `pihole` node still exists in the restored `db.sqlite`, delete it first so the new one is not renamed to `pihole-1`:
   ```bash
   docker exec headscale headscale nodes list
   docker exec headscale headscale nodes delete -i <OLD_NODE_ID>
   ```
4. Register `pihole` against Headscale as Subnet Router + Exit Node (`--accept-dns=false` keeps `pihole`'s own `/etc/resolv.conf` pointing directly to `192.168.1.30` instead of `100.100.100.100`):
   ```bash
   sudo tailscale up --login-server https://headscale.estoes.es:8443 --advertise-routes=192.168.1.0/24 --advertise-exit-node --accept-dns=false
   ```
   Copy the `--auth-id` shown in the output URL and approve the registration:
   ```bash
   docker exec headscale headscale auth register --auth-id <AUTH_ID> --user egarcia
   ```
5. Approve the advertised routes (`192.168.1.0/24` and Exit Node `0.0.0.0/0,::/0`):
   ```bash
   docker exec headscale headscale nodes list
   docker exec headscale headscale nodes approve-routes --identifier <NODE_ID> --routes 192.168.1.0/24,0.0.0.0/0,::/0
   ```
6. **Log in to Headplane Web UI:**
   - Open `https://headscale.estoes.es:8443/admin` (or `:443/admin` on LAN) and paste the API key from:
     ```bash
     cat /home/egarcia/drive/raspberry_pi_4/docker/headscale/headplane-api-key.txt
     ```
7. **Connect client devices:**
   - **Linux:** `sudo tailscale up --login-server https://headscale.estoes.es:8443 --accept-routes --operator=egarcia` (use `tailscale set --exit-node=100.64.0.1 --exit-node-allow-lan-access=true` to route all internet traffic through home).
   - **Mobile / Windows / macOS:** In the official Tailscale app, choose **Use alternate server** (`https://headscale.estoes.es:8443`), then run `docker exec headscale headscale auth register --auth-id <AUTH_ID> --user egarcia` (or approve it in Headplane).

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
