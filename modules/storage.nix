{ ... }:

{
  # Ensure /mnt/defvol and /mnt/data exist with expected permissions
  systemd.tmpfiles.rules = [
    "d /mnt/defvol 0755 root root -"
    "d /mnt/data 0777 nobody nogroup -"
  ];

  # Mount top-level BTRFS volume for snapshot management (@, @home, @snapshots)
  fileSystems."/mnt/defvol" = {
    device = "/dev/disk/by-label/system";
    fsType = "btrfs";
    options = [
      "subvol=/"
      "compress=zstd"
      "noatime"
    ];
  };

  # Automount USB drive for media/data storage (/dev/sda is the OS disk)
  # TODO: Once on the target machine, replace `/dev/sdb1` with `/dev/disk/by-uuid/<UUID>` from `blkid`
  fileSystems."/mnt/data" = {
    device = "/dev/sdb1";
    fsType = "auto";
    options = [
      "user"
      "umask=000"
      "utf8"
      "nodev"
      "nofail"
    ];
  };

  # NFS server sharing /mnt/data on the local network
  # NOTE: Remember to open port 2049 (TCP/UDP) if you enable networking.firewall later
  services.nfs.server = {
    enable = true;
    exports = ''
      /mnt/data 192.168.1.0/24(rw,sync,no_subtree_check)
    '';
  };
}
