# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  lib,
  pkgs,
  ...
}:
let
  semisecrets = (import ../../semisecrets.nix { inherit config lib pkgs; });

  startsWith = with builtins; pattern: str: (length (match "^(${pattern}).*" str)) > 0;

  endsWith = with builtins; pattern: str: (length (match "*.^(${pattern})" str)) > 0;

  isSshKey = key: startsWith "ssh-" key;

  makeUser =
    name:
    {
      keys ? [ ],
      useSystemKeys ? false,
      useUserKeys ? false,
    }:
    let
      gtoPath = pstr: /. + pstr;
      homeDir = "/home/${name}";
      userKeyDir = homeDir + "/" + ".ssh";

      getKeyFiles =
        with builtins;
        dir: map (file: readFile file) (lib.fileset.fileFilter (file: endsWith ".pub" file.name) dir);

      systemKeyFiles =
        username:
        let
          keyDir = "/mnt/raid/home/tina/dotfiles/keys";
        in
        lib.fileset.fileFilter (file: startsWith username file.name) keyDir;

      userKeyFiles = getKeyFiles userKeyDir;

      userKeys = with builtins; filter (key: isSshKey key) (userKeyFiles name);
      systemKeys = with builtins; filter (key isSshKey key) systemKeyFiles;
      keyStrings =
        with builtins;
        map (
          key:
          if pathExists (gtoPath key) then
            readFile (gtoPath key)
          else if isSshKey key then
            key
          else
            throw "keyfile does not exist or key format is invalid"
        ) keys;
    in
    {
      isNormalUser = true;
      extraGroups = [
        "jamlytics"
        "users"
      ];
      home = homeDir;
      createHome = true;
      openssh.authorizedKeys.keys = semisecrets.keys.ssh;
    };
in
{

  # Extra filesystems
  boot.supportedFilesystems = [
    "xfs"
    "ntfs"
    "bitlocker"
    "exfat"
    "vfat"
    "zfs"
    "f2fs"
  ];
  boot.zfs.extraPools = [ "stripe-pool" ];

  # Emulated systems
  boot.binfmt.emulatedSystems = [
    "aarch64-linux"
    "armv7l-linux"
  ];

  #boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

  # Set your time zone.
  time.timeZone = "Europe/Berlin";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  #services.xserver.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "de";
    variant = "";
  };

  # Configure console keymap
  console.keyMap = "de";

  # Enable CUPS to print documents.
  #services.printing.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users = {
    mutableUsers = true;
    users = {
      tina = {
        isNormalUser = true;
        description = "tina";
        initialPassword = "6301";
        extraGroups = [
          "networkmanager"
          "wheel"
        ];
        openssh.authorizedKeys.keys = semisecrets.semisecrets.tina.keys.ssh;
      };
    };
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # --- Entropy Fix (Fixes SSH hang) ---
  services.haveged.enable = true;

  # --- SSH Access (Headless) ---
  /*
    services.openssh = {
      enable = true;
      permitRootLogin = "yes";
    };
  */
  services.openssh.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    screen
    ledmon
    wget
    rsync
    sshfs
    ethtool
    inetutils
    iperf3
    vnstat
    gptfdisk
    btop
    fastfetch
    megacli
    ipmitool
    pciutils
    lshw
    minicom
    sysstat
    iotop
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable custom fan controller
  services.dellfancontroller.enable = true;

  networking.hostName = "wannabeinthebasement";
  networking.hostId = "00006301";
  networking.firewall.enable = false;
  networking.useNetworkd = true;
  networking.useDHCP = false;
  systemd.network = {
    enable = true;

    # LACP bond setup
    netdevs."10-bond0" = {
      netdevConfig = {
        Name = "bond0";
        Kind = "bond";
      };

      bondConfig = {
        Mode = "802.3ad";
        TransmitHashPolicy = "layer3+4";
        MIIMonitorSec = "1s";
      };
    };

    # Bond slaves
    networks."10-eno1" = {
      matchConfig.Name = "eno1";
      networkConfig.Bond = "bond0";
    };

    networks."10-eno2" = {
      matchConfig.Name = "eno2";
      networkConfig.Bond = "bond0";
    };

    networks."10-eno3" = {
      matchConfig.Name = "eno3";
      networkConfig.Bond = "bond0";
    };

    networks."10-eno4" = {
      matchConfig.Name = "eno4";
      networkConfig.Bond = "bond0";
    };

    # Bond IP config (static)
    networks."20-bond0" = {
      matchConfig.Name = "bond0";
      networkConfig = {
        Address = [ "192.168.3.14/24" ];
        Gateway = "192.168.3.1";
        DNS = [ "192.168.3.1" ];
      };
    };

    # 10gbit/s Fibre Main
    networks."30-fibre-main" = {
      enable = true;
      matchConfig.Name = "enp67s0f0";
      networkConfig = {
        Address = [ "10.20.30.3/24" ];
        #Gateway = "10.20.30.1";
      };
    };

    # 10gbit/s Copper Main
    networks."40-copper-main" = {
      enable = false;
      matchConfig.Name = "enp67s0f1";
      networkConfig = {
        Address = [ "10.20.30.3/24" ];
        #Gateway = "10.20.30.1";
      };

      dhcpV4Config = {
        RouteMetric = 2000; # higher priority than bond
      };
    };
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
