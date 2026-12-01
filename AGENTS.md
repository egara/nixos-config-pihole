# AGENTS.md

Mandatory instructions for any agent/LLM working in this repository.

## Repository Purpose
Declarative **NixOS (Flakes + Home Manager)** configuration for the `pihole` home server (`x86_64-linux`), migrated from Ansible playbooks (`~/.ansible/computers/rpi4`).

## Non-Negotiable Rules
1. **Activate the project skill before editing:** Read `.agents/skills/nixos-pihole-maintenance/SKILL.md` and consult only the `references/` files relevant to your task.
2. **Zero secrets in `/nix/store` or Git:** Never include tokens (`DUCKDNS_TOKEN`, `CF_DNS_API_TOKEN`), passwords, `acme.json`, or `.env` files in `.nix` files. Secrets and `docker-compose.yml` files live in `/home/egarcia/drive/raspberry_pi_4/docker/` (backed up encrypted to Dropbox via Duplicati).
3. **Always validate before finishing:** After any change to `.nix` files, run:
   ```bash
   git add -N <new_files_if_any>
   nix eval .#nixosConfigurations.pihole.config.networking.hostName
   ```
4. **Living documentation (primary rule):** Every change to architecture, modules, services, ports, or deployment steps **must** be immediately reflected in:
   - [README.md](./README.md) (step-by-step user guide).
   - The corresponding files in `.agents/skills/nixos-pihole-maintenance/references/` (technical context for future LLMs).
5. **Atomic commits & direct push:** Make atomic commits per feature/functionality and push them directly to `origin`.
