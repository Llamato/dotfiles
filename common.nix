{
  inputs,
  config,
  pkgs,
  ...
}:
let
in
{
  imports = [
    inputs.sops-nix.nixosModules.sops
    ./nixos/modules/dbus-switch-guard.nix
  ];
  nix = {
    #package = pkgs.lixPackageSets.stable.lix;
    optimise.automatic = true;
    settings = {
      extra-substituters = [
        #"http://homelab.llamato.dev:5000"
      ];
      extra-trusted-public-keys = [
        "192.168.3.14-1:WN5/PjgQlzQ+PSDMXjv+B5rXKzkFtRg1+/UkAmnEvkM="
        "wannabeonyxkey:CXdhCpPrgYrBikViE0s2izBdg0KuwyK5K9LFhkZ6zfQ="
        "hydrastomach:F7kYq6IN9AOTFNtvQ1f6GvoRMFGgcA4YEinI9cSz1Cc="
      ];
      trusted-users = [
        "root"
        "tina"
      ];
      system-features = [
        "nixos-test"
        "benchmark"
        "big-parallel"
        "kvm"
        "uid-range"
        "gccarch-znver5"
        "gccarch-sandybridge"
        "gccarch-armv7-a"
      ];
      log-lines = "35";
      max-jobs = "auto";
      nix-path = config.nix.nixPath;
      experimental-features = [
        "nix-command"
        "flakes"
        "auto-allocate-uids"
        "cgroups"
      ];
      allow-import-from-derivation = true;
      connect-timeout = 1;
      auto-allocate-uids = true;
      keep-outputs = true;
    };
  };
  nixpkgs = {
    config = {
      allowUnfree = true;
      android_sdk.accept_license = true;
    };
  };
  sops = {
    defaultSopsFile = ./secrets/secrets.yaml;
    defaultSopsFormat = "yaml";
  };
  programs.gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
      pinentryPackage = pkgs.pinentry-qt;
    };
  environment.systemPackages = with pkgs; [
    git
    sops
  ];
}
