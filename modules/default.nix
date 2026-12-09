{
  pkgs,
  ...
}:

{
  imports = [
    ./containers.nix
    ./hardware-configuration.nix
    ./secrets.nix
    ./storage.nix
    ./timers.nix
    ./user.nix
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

    interfaces = {
      enp1s0 = {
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

  # Console keyboard layout (derived from XKB Spanish layout so AltGr+Ñ and AltGr+4 behave as on desktop)
  services.xserver.xkb.layout = "es";
  console.useXkbConfig = true;

  # Use latest Linux kernel (e.g. for Intel N100 hardware support)
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Bootloader (systemd-boot on /boot EFI partition, keeps last 4 generations for rollbacks)
  boot.loader = {
    timeout = 3;
    systemd-boot = {
      enable = true;
      configurationLimit = 4;
    };
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };
  };

  # Clean /tmp on boot
  boot.tmp.cleanOnBoot = true;

  # Compressed in-RAM swap (no disk swap partition needed on 16GB headless server)
  zramSwap.enable = true;

  # SSH daemon for remote terminal access
  services.openssh = {
    enable = true;
  };

  # Tailscale client (Subnet Router + Exit Node for self-hosted Headscale)
  services.tailscale = {
    enable = true;
    useRoutingFeatures = "server";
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
