{ ... }:

{
  # Ensure /mnt/data exists with permissions matching the Ansible setup
  systemd.tmpfiles.rules = [
    "d /mnt/data 0777 nobody nogroup -"
  ];

  # Automount USB drive for media/data storage
  # TODO: Once on the target machine, replace `/dev/sda1` with `/dev/disk/by-uuid/<UUID>` from `blkid`
  fileSystems."/mnt/data" = {
    device = "/dev/sda1";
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
