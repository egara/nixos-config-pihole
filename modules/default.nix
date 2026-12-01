{
  pkgs,
  ...
}:

{
  imports = [
    ./containers.nix
    ./storage.nix
    ./timers.nix
    ./user.nix
    # TODO: Add ./hardware-configuration.nix once generated on the target machine
  ];

  # Nix settings
  nixpkgs.config.allowUnfree = true;
  nix = {
    package = pkgs.nixVersions.latest;
    settings = {
      download-buffer-size = 524288000;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      warn-dirty = false;
    };
  };

  # Networking configuration (static IP, headless server without NetworkManager)
  networking = {
    hostName = "pihole";
    useDHCP = false;

    # NOTE: Check the actual interface name on the target hardware with `ip link`
    interfaces = {
      eth0 = {
        useDHCP = false;
        ipv4 = {
          addresses = [
            {
              address = "192.168.1.30";
              prefixLength = 24;
            }
          ];
        };
      };
    };

    defaultGateway = "192.168.1.1";
    nameservers = [
      "8.8.8.8"
    ];

    # Firewall disabled for initial setup (remember to restrict or open ports 22, 53, 80, 443 later)
    firewall.enable = false;
  };

  # Time zone and localization
  time.timeZone = "Europe/Madrid";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "es_ES.utf8";
      LC_IDENTIFICATION = "es_ES.utf8";
      LC_MEASUREMENT = "es_ES.utf8";
      LC_MONETARY = "es_ES.utf8";
      LC_NAME = "es_ES.utf8";
      LC_NUMERIC = "es_ES.utf8";
      LC_PAPER = "es_ES.utf8";
      LC_TELEPHONE = "es_ES.utf8";
      LC_TIME = "es_ES.utf8";
    };
  };

  # Console keyboard layout
  console.keyMap = "es";

  # Clean /tmp on boot
  boot.tmp.cleanOnBoot = true;

  # SSH daemon for remote terminal access
  services.openssh = {
    enable = true;
  };

  # Session environment variables
  environment.sessionVariables = {
    EDITOR = "nano";
  };

  # Basic server packages
  environment.systemPackages = with pkgs; [
    nvd # NixOS package version diff tool
    nano
    git
    curl
    wget
    htop
    bind # DNS utilities (dig, nslookup)
    inetutils
    nmap
    tcpdump
    killall
    openssl
    unzip
    p7zip

    # AI
    opencode
    antigravity-cli
  ];

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken.
  system.stateVersion = "26.05";
}
