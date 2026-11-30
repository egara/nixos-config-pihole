# Storage, NFS, and Timers (`miscelanea.yaml`)

## Storage and NFS (`modules/storage.nix`)
- `/mnt/data`: Created via `tmpfiles` with `0777 nobody nogroup`.
- `fileSystems."/mnt/data"`: Initially configured with `/dev/sda1`, `fsType = "auto"`, options `user,umask=000,utf8,nodev,nofail`.
  - **Pending on target host:** Replace `/dev/sda1` with `/dev/disk/by-uuid/<UUID>` (from `blkid`) to avoid device name changes across reboots.
- `services.nfs.server`: Exports `/mnt/data` to `192.168.1.0/24(rw,sync,no_subtree_check)`.

## Scheduled Tasks (`modules/timers.nix`)
Replaces Ansible crontabs using `systemd.services` + `systemd.timers`:
- `pihole-check` (`minutely`): `~/drive/raspberry_pi_4/scripts/pihole.sh`
- `duckdns-update` (`*:0/5`): `~/drive/raspberry_pi_4/scripts/duck.sh`
- `autoremove-torrents` (`*:0/10`): `~/drive/raspberry_pi_4/scripts/autoremove-torrents.sh`
- `nightly-poweroff` (`*-*-* 01:00:00`): `systemctl poweroff` (`Persistent = false`).

### Notes on Scripts in NixOS
- All script jobs use `ConditionPathExists` so they stay idle until Duplicati restores `~/drive/raspberry_pi_4/scripts/`.
- They run via `${pkgs.bash}/bin/bash` with an explicit `PATH` (`bash`, `coreutils`, `curl`, `docker`, `findutils`, `gawk`, `gnugrep`, `gnused`) because `/bin/bash` does not exist by default on NixOS.
