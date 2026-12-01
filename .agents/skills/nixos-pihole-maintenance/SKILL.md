---
name: nixos-pihole-maintenance
description: >-
  Mandatory technical guide and workflow for modifying or extending the NixOS
  configuration of the pihole server. Always activate when editing Nix modules,
  Docker/systemd services, networking/DNS, storage, or timers.
---

# Maintaining `nixos-config-pihole`

This project uses a **hybrid approach**:
- **Pure NixOS** for the base system, networking/DNS, Docker daemon, `proxy` network, BTRFS `/mnt/defvol` mount, `/mnt/data` NFS server, maintenance timers, and `systemd` services that orchestrate stacks.
- **External Docker Compose** in `/home/egarcia/drive/raspberry_pi_4/docker/` for containers and their secrets (restored from Dropbox via Duplicati).

## Mandatory Workflow

1. **Progressive discovery:** Read only the relevant reference in `references/` before touching code:
   - [architecture.md](./references/architecture.md) — Flake structure, modules, `egarcia` user, and Home Manager.
   - [containers-and-secrets.md](./references/containers-and-secrets.md) — `systemd` + `docker compose` services, `proxy` network, Phase 1 vs Phase 2, and secrets boundary.
   - [networking-and-dns.md](./references/networking-and-dns.md) — Static IP, DNS transition (`8.8.8.8` -> `192.168.1.30`), port 53, and firewall.
   - [storage-and-timers.md](./references/storage-and-timers.md) — BTRFS layout (`disko-config.nix`), `/mnt/defvol`, `/mnt/data` + NFS, and `systemd.timers` (restored scripts + nightly poweroff).
2. **Implement the change** keeping `modules/` modular and avoiding duplicated logic.
3. **Validate flake evaluation** (if you create new `.nix` files, run `git add -N` so Flakes can see them):
   ```bash
   nix eval .#nixosConfigurations.pihole.config.networking.hostName
   ```
4. **Update documentation:** Reflect any relevant changes in `README.md` and the corresponding `references/` file.
