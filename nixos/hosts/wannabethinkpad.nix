{
  config,
  pkgs,
  lib,
  ...
}:
let
  semisecrets = (import ../../semisecrets.nix { inherit config pkgs lib; });
in
{

  system.stateVersion = "26.05";

  # Bootloader
  boot.loader.grub.configurationLimit = lib.mkForce 2;

  # Nix
  #nix.config.trusted-users = [ "root" "tina" ];
  nixpkgs.config.allowUnfree = true;
  nix.distributedBuilds = true;
  nixpkgs.config.allowUnsupportedSystem = true;

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  networking = {
    hostName = "wannabethinkpad";
    networkmanager.enable = true;
    #Somehow the firewall config is not being applied.
    firewall.enable = true;
  };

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

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    wget
    screen
    vesktop
    gparted
    localsend
    qemu
    powertop
    ncdu
    kdePackages.krfb
    muvm
    file
    cifs-utils
    sl
  ];

  # Vr Things
  programs.alvr.enable = true;

  # VNC for wayland
  programs.wayvnc.enable = true;

  # Enable firefox bowser
  programs.firefox.enable = true;

  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings.GatewayPorts = "yes";
    
  };

  # Enable sound without pipewire.
  services.pulseaudio = {
    enable = false;

  # Daemon configuration to fix auto-regulation
    extraConfig = ''
      # Disable echo cancellation/AGC
      unload-module module-echo-cancel
      load-module module-echo-cancel aec_method=webrtc aec_args="analog_gain_control=0,digital_gain_control=0"
      load-module module-bluetooth-policy
      load-module module-bluetooth-discover
    '';
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };


  # Enable the KDE Plasma Desktop Environment.
  services.displayManager.sddm.enable = false;
  services.desktopManager.plasma6.enable = true;

  users.users = {
    tina = {
      isNormalUser = true;
      description = "Tina";
      extraGroups = [
        "networkmanager"
        "wheel"
        "scanner"
        "lp"
        "docker"
        "dialout"
      ];
      openssh.authorizedKeys.keys = semisecrets.semisecrets.tina.keys.ssh;
    };
    zvit = {
      isNormalUser = true;
      description = "Zvit";
      initialPassword = "6301";
      extraGroups = [
        "networkmanager"
        "wheel"
        "scanner"
        "lp"
        "docker"
      ];
      openssh.authorizedKeys.keys = semisecrets.semisecrets.zvit.keys.ssh;
    };
  };
}
