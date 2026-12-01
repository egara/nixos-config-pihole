{ ... }:

{
  # Ensure /mnt/defvol (BTRFS root) and /mnt/data (container data directory) exist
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

  # NFS server sharing /mnt/data on the local network (e.g. for Kodi)
  # NOTE: Remember to open port 2049 (TCP/UDP) if you enable networking.firewall later
  services.nfs.server = {
    enable = true;
    exports = ''
      /mnt/data 192.168.1.0/24(rw,sync,no_subtree_check)
    '';
  };
}
