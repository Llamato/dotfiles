{ pkgs, ... }: {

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
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINmuHyyOtAxG1GSuqIoeeGfV8XfLQGzS6zalYuAumlD+ tina_modern"
        #"ssh-falcon1024 AAAADnNzaC1mYWxjb24xMDI0AAAHAQqaziOEHQMfjzzldpYUP3+mYzpujWGR8IvWrIJtdHyjFHdt61Q9UGj3QAdLcjQGXk1xcW0l6+2kHi1IZXh/y35BTixUj+sdsehlqGOnhWFkPepJonQkRm>
        #"ssh-falcon512 AAAADXNzaC1mYWxjb241MTIAAAOBCYselVfYAiMNMr/352O5W05OFNCDgR/VQOKtihMduSTDbZFYUxXU+b8Kh3IBg9A3aw0FcMp6PayAiu5oV5WL0zdoivJP1pGakIKUdFhdFCH9xtfIiJGQP9b>
      ];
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

  # --- State Version ---
  system.stateVersion = "26.11";
}
