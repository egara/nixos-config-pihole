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
}
