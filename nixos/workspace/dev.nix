{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  kate-wakatime = pkgs.callPackage (inputs.rom-a-dotfiles + "/modules/kate-wakatime.nix") { };
in
{
  programs = {
    nix-ld = {
      enable = lib.mkForce false;
    };
    seahorse = {
      enable = true;
    };
    git = {
      enable = true;
      lfs.enable = true;
      prompt.enable = true;
      lfs.enablePureSSHTransfer = true;
    };
    direnv = {
      enable = true;
      loadInNixShell = true;
    };
  };

  environment.systemPackages = with pkgs; [
    kdePackages.kate
    renderdoc
    imhex
    lldb
    tracy
    bat
    bat-extras.batman
    gh
    lazygit
    github-desktop
    config.boot.kernelPackages.perf
    man-pages
    man-pages-posix
    bat
    cloc
    vscodium
    nixd
    nixfmt
    nixpkgs-review
    gh
    bun
    clinfo
    vice
    jdk8
    renderdoc
    kmod
    python3
    nmap
    ghidra
    meld
    file
    uutils-coreutils-noprefix
    distrobox
    dosfstools
    devenv
    fuse-emulator
    gdb
    ripgrep
    kate-wakatime
    copyq
    micro
    cmake
    ninja
    gcc
    e2fsprogs
    libclang
    nix-tree
    delta
  ];

  # clangd service
  systemd.user.services.clangd.enable = true;
}
