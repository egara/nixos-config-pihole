# Containers, Secrets, and Two-Phase Workflow

## Secrets Boundary
- `docker-compose.yml`, `traefik.yml`, `acme.json`, and other configurations containing tokens/passwords **must NOT** be stored in this repository or in `/nix/store`.
- They live in `/home/egarcia/drive/raspberry_pi_4/docker/` and are backed up encrypted to Dropbox via **Duplicati**.

## Orchestration in `modules/containers.nix`
- `virtualisation.docker`: `enable = true`, `storageDriver = "overlay2"`, `daemon.settings.dns = [ "1.1.1.1" "8.8.8.8" ]`.
- `systemd.tmpfiles.rules`: Ensures `/home/egarcia/drive/raspberry_pi_4/docker` exists (`0775 egarcia users`).
- `systemd.services.docker-proxy-network`: Creates the external `proxy` Docker network if it does not exist.
- `systemd` services based on `docker compose` (via the `mkComposeService` helper):
  - `docker-traefik`: Starts `/home/egarcia/drive/raspberry_pi_4/docker/traefik/docker-compose.yml` if present (`ConditionPathExists`).
  - `docker-duplicati`: Starts `/home/egarcia/drive/raspberry_pi_4/docker/duplicati/docker-compose.yml` if present.
  - `docker-pihole`: Starts `/home/egarcia/drive/raspberry_pi_4/docker/pihole/docker-compose.yml` if present (after Duplicati restore) and runs `docker exec pihole pihole -a -i all` non-interactively (non-blocking).

## Differences from Ansible (`rpi4`)
- Legacy compose files from `rpi4` may still reference `/home/ubuntu/drive/raspberry_pi_4/...` (for example in `pihole/docker-compose.yml`). After restoring on NixOS, those paths must point to `/home/egarcia/drive/raspberry_pi_4/...`.
