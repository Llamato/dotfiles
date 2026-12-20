{ self, ... }: {
  services.hydra = {
    enable = true;
    hydraURL = "http://homelab.llamato.dev:3000";
    notificationSender = "hydra@localhost";
    useSubstitutes = true;
    extraConfig = ''
      allow_import_from_derivation = true
    '';
  };
  users = {
    groups.hydra = { };
    users.hydra = {
      isSystemUser = true;
      group = "hydra";
    };
  };
  nix = {
    settings.allowed-uris = [
      "github:"
      "git+https://github.com/"
      "git+ssh://github.com/"
    ];
    buildMachines = [
      {
        systems = [ "x86_64-linux" ];
        hostName = "localhost";
        supportedFeatures = [
          "nixos-test"
          "big-parallel"
          "benchmark"
          "kvm"
          "gccarch-znver5"
          "gccarch-armv7-a"
        ];
        maxJobs = 40;
        protocol = null;
      }
    ];
  };
  nixpkgs.config.permittedInsecurePackages = [
    "hydra-0-unstable-2026-03-13"
  ];
  programs.ssh.knownHosts."github.com".publicKeys = [
    {
      key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
    }
  ];
}
