{
  config,
  pkgs,
  lib,
  ...
}:
let
  semisecrets = (import ../../semisecrets.nix { inherit config lib pkgs; });
in
{

  # --- State Version ---
  system.stateVersion = "26.11";

  # --- Networking ---
  networking.hostName = "NixNasMono";

  # Enable DHCP on all interfaces to be safe
  networking.useDHCP = false;
  networking.interfaces.eth0.useDHCP = true;
  networking.firewall.enable = false; # DISABLE FIREWALL FOR DEBUGGING
  networking.nameservers = [
    "1.1.1.1"
    "1.0.0.1"
  ]; # Fallback DNS

  # --- Entropy Fix (Fixes SSH hang) ---
  services.haveged.enable = true;

  # --- SSH Access (Headless) ---
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
  };

  users.users = {
    root.password = "root";
    tina = {
      isNormalUser = true;
      description = "Tina";
      password = "6301";
      extraGroups = [
        "networkmanager"
        "wheel"
        "scanner"
        "lp"
        "docker"
        "qdiskinfo"
      ];
      openssh.authorizedKeys.keys = semisecrets.semisecrets.tina.keys.ssh;
    };
  };

  environment.systemPackages = with pkgs; [
    htop
    btop
    iproute2
    iperf
    fastfetch
    #neofetch
    sl
    cowsay
    fortune
    nfs-utils

    # GOD HELP
    (pkgs.writeShellScriptBin "nixos-rebuild" ''
      #!/bin/sh
      # Run the packaged nixos-rebuild from nixpkgs
      ${pkgs.nixos-rebuild}/bin/nixos-rebuild "$@"
    '')
  ];
}
