# Containers, Secrets, and Two-Phase Workflow

## Secrets Boundary
- Plaintext secrets, `docker-compose.yml` files with hardcoded secrets, `acme.json`, and plaintext `.env` files **must NOT** be stored in this repository or in `/nix/store`.
- Phase 1 secrets (`DUCKDNS_TOKEN`, `CF_DNS_API_TOKEN`, `TRAEFIK_BASICAUTH_USERS`, `SETTINGS_ENCRYPTION_KEY`, `DUPLICATI_WEBSERVICE_PASSWORD`) are stored **SOPS-encrypted** in `secrets/secrets.yaml` (`.sops.yaml`, single dedicated `age` key).
- `modules/secrets.nix` uses `sops-nix` (key at `/var/lib/sops-nix/key.txt`) to decrypt in RAM and render `/run/secrets/rendered/traefik.env` and `/run/secrets/rendered/duplicati.env`.
- Secret-free templates for Phase 1 (`traefik` and `duplicati`) live in `bootstrap/` using `${VAR}` placeholders.
- Runtime files and restored Phase 2 secrets live in `/home/egarcia/drive/raspberry_pi_4/docker/` and are backed up encrypted to Dropbox via **Duplicati**.
- `.gitignore` excludes `.env`, `*.env`, `acme.json`, and `data/`.

## Orchestration in `modules/containers.nix`
- `boot.kernelModules`: Loads `ip_tables`, `iptable_nat`, and `iptable_filter` so containers using legacy `iptables` (such as WireGuard / `wg-easy`) can initialize NAT rules.
- `virtualisation.docker`: `enable = true`, `storageDriver = "overlay2"`, `daemon.settings.dns = [ "1.1.1.1" "8.8.8.8" ]`.
- `systemd.tmpfiles.rules`: Ensures `/home/egarcia/drive/raspberry_pi_4/docker` (`0775 egarcia users`) and `traefik/conf/acme.json` (`0600 egarcia users`) exist.
- `systemd.services.docker-proxy-network`: Creates the external `proxy` Docker network if it does not exist.
- `systemd` services based on `docker compose` (via the `mkComposeService` helper, supporting optional `envFile` via `--env-file` and `bootstrapDir` via `ExecStartPre` non-destructive copy):
  - `docker-traefik`: Auto-bootstraps from `bootstrap/traefik` if `docker-compose.yml` is missing, and runs using `sops.templates."traefik.env".path`.
  - `docker-duplicati`: Auto-bootstraps from `bootstrap/duplicati` if `docker-compose.yml` is missing, and runs using `sops.templates."duplicati.env".path`.
  - `docker-pihole`: Starts `/home/egarcia/drive/raspberry_pi_4/docker/pihole/docker-compose.yml` if present (after Duplicati restore) and runs `docker exec pihole pihole -a -i all` non-interactively (non-blocking).

## Differences from Ansible (`rpi4`)
- Legacy compose files from `rpi4` may still reference `/home/ubuntu/drive/raspberry_pi_4/...` (for example in `pihole/docker-compose.yml`). After restoring on NixOS, those paths must point to `/home/egarcia/drive/raspberry_pi_4/...`.
