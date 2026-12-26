{ pkgs, lib, ... }: {

  # --- Networking ---
  networking.hostName = lib.mkDefault "NixNas";

  # Enable DHCP on all interfaces to be safe
  networking.useDHCP = lib.mkDefault true;
  networking.interfaces.eth0.useDHCP = lib.mkDefault true;
  networking.firewall.enable = lib.mkDefault false; 

  # --- Entropy Fix (Fixes SSH hang) ---
  services.haveged.enable = true;

  # --- X11 forwarding ---
  services.xserver.enable = true;

  users.users = {
    root.password = "root";
  };

  environment.systemPackages = with pkgs; [
    busybox

    # GOD HELP
    (pkgs.writeShellScriptBin "nixos-rebuild" ''
      #!/bin/sh
      # Run the packaged nixos-rebuild from nixpkgs
      ${pkgs.nixos-rebuild}/bin/nixos-rebuild "$@"
    '')
  ];
}
