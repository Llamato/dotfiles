{ pkgs, lib, ... }: {
  system.stateVersion = "25.11";

  nixpkgs = {
    hostPlatform = lib.mkDefault "x86_64-linux";
    config.allowUnfree = true;
  };
  
  networking = {
    networkmanager.enable = true;
    firewall.enable = false;
    hostName = "nixray";
  };

  time.timeZone = "Europe/Berlin";
  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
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
  };
  
  services.openssh = {
    enable = true;
  };

  users.users.tina = {
    isNormalUser = true;
    description = "tina";
    extraGroups = [
      "networkmanager"
      "wheel"
      "cdrom"
    ];
  };

  environment.systemPackages = with pkgs; [
    makemkv
    cifs-utils
    btop
    fastfetch
    sg3_utils
  ];
}