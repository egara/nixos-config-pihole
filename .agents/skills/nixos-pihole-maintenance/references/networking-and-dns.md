# Networking, Firewall, and Pi-hole as Local DNS

## Network Configuration (`modules/default.nix`)
- Static IP: `192.168.1.30/24` on `networking.interfaces.eth0` (verify the actual interface name with `ip link` on the target hardware).
- Gateway: `192.168.1.1`.
- `networking.useDHCP = false`.

## DNS Management (Phase 1 vs Phase 2)
- On NixOS, `systemd-resolved` is disabled by default (`services.resolved.enable = false`), so **port 53 is free** for the Pi-hole container without manually disabling any service.
- `/etc/resolv.conf` is declaratively managed by NixOS from `networking.nameservers`. Never edit it manually.
- **Phase 1 (Bootstrap):** Keep `networking.nameservers = [ "8.8.8.8" ];` so the host can pull Docker images and reach Dropbox via Duplicati before Pi-hole is running.
- **Phase 2 (Post-restore):** Once Pi-hole is restored and running, switch to `networking.nameservers = [ "192.168.1.30" ];` (or `[ "192.168.1.30" "1.1.1.1" ]`) and apply with `nixos-rebuild switch`.

## Firewall
- Currently `networking.firewall.enable = false;` for initial setup.
- If enabled later, open at least: `22` (SSH), `53` TCP/UDP (DNS), `67` UDP (DHCP if used by Pi-hole), `80` and `443` (Traefik), `853` (DNS-over-TLS if used), and `2049` TCP/UDP (NFS).
