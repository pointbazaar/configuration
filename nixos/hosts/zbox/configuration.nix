# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./disko.nix
      ../../modules/common/nix.nix
      ../../modules/common/users.nix
      ../../modules/github-runners.nix
    ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # 16 GiB swapfile matching the 16 GiB of RAM. It lives on the LUKS-encrypted
  # root filesystem (so it is encrypted at rest) and uses 16 GiB of the ~1.7 TiB
  # free space. Created automatically on first activation.
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16384; # MiB
    }
  ];

  networking.hostName = "zbox"; # Define your hostname.

  # Configure network connections interactively with nmcli or nmtui.
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Berlin";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  # services.pipewire = {
  #   enable = true;
  #   pulse.enable = true;
  # };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.

  users.users.alex.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICCEsLLhavERaNvjWOqeYMvQLlu4EyijOh4fQLoMOsjJ"
  ];

  security.sudo.wheelNeedsPassword = true;

  programs.firefox.enable = true;

  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
    };
  };

  environment.systemPackages = with pkgs; [
    git
    vim
    htop
    curl
    wget
    ripgrep
    tree
    lf
    pciutils
    usbutils
    kitty
    screenfetch
    unzip
    hyprlock
    hyprlauncher
    waybar
    opencode
    meson
    ninja
    gcc
    clang
    clang-tools
    # json-schema validation for C++
    valijson
    # template engine for C++
    inja
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  programs.git = {
    enable = true;
    config = {
      user = {
        name = "Alexander Hansen";
        email = "alex23667@gmail.com";
      };
      init.defaultBranch = "master";
      core.editor = "vim";
    };
  };

  # Self-hosted GitHub Actions runners. See ./github-runners.md for adding
  # organizations/repositories and provisioning their token files.
  my.github-runners = {
    enable = true;
    # Retry runner startup after failures (for example when the machine boots
    # without network connectivity) instead of leaving the unit failed. The
    # 30s delay is longer than the default systemd start-limit window (10s),
    # so retries are not throttled.
    serviceOverrides = {
      Restart = lib.mkForce "always";
      RestartSec = "30s";
    };
    extraLabels = [
      "nixos"
      "zbox"
    ];
    extraPackages = with pkgs; [
      meson
      ninja
      clang-tools
      unzip
      curl
      python313
    ];

    instances = {
      # Repository-level runner (pointbazaar is a personal account, so there
      # is no account-wide runner scope). Expects its PAT in
      # /var/lib/github-runners/tokens/libsubtractive.token.
      libsubtractive = {
        url = "https://github.com/pointbazaar/libsubtractive";
      };

      PackList = {
        url = "https://github.com/acfmhansen-a11y/PackList";
      };

      PyraMentis = {
        url = "https://github.com/FranknFurther-afk/PyraMentis";
        extraPackages = [pkgs.jdk17];
      };

      # One entry per GitHub organization (or repository). Each entry reads
      # its PAT from /var/lib/github-runners/tokens/<entry>.token unless
      # `tokenFile` is set explicitly. Example:
      #
      # my-org = {
      #   url = "https://github.com/my-org";
      #   count = 2;             # optional, default 1
      #   extraLabels = [ "gpu" ]; # optional
      #   docker = true;         # optional, needed for container jobs; grants host root!
      # };
    };
  };

  services.github-runners.PyraMentis.extraEnvironment = {
    JAVA_HOME = pkgs.jdk17.home;
  };

  # Allow workflows to execute dynamically linked binaries they download
  # (e.g. language setup actions). Add libraries via
  # `programs.nix-ld.libraries` if a workflow needs them.
  programs.nix-ld.enable = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11"; # Did you read the comment?

}

