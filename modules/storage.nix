{ ... }:

{
  # Ensure /mnt/defvol exists for the top-level BTRFS volume
  systemd.tmpfiles.rules = [
    "d /mnt/defvol 0755 root root -"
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
