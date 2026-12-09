{
  config,
  lib,
  pkgs,
  ...
}:
{

  programs.nix-ld.enable = lib.mkDefault true;
  programs.git = {
    enable = true;
    lfs.enable = true;
    prompt.enable = true;
    lfs.enablePureSSHTransfer = true;
  };
  services.iperf3 = {
    enable = true;
    openFirewall = true;
  };
  environment.systemPackages = with pkgs; [
    imhex
    #lldb
    bat
    bat-extras.batman
    gh
    lazygit
    config.boot.kernelPackages.perf
    man-pages
    man-pages-posix
    cloc
    clinfo
    kmod
    dtc
    python3
    nmap
    meld
    file
    ubootTools
    screen
    atftp
    p7zip
    zstd
    delta
    binwalk
    nodejs
    (pkgs.callPackage ../packages/serial-tether/package.nix { })
    jq
    e2fsprogs
  ];

  # clangd service
  systemd.user.services.clangd.enable = true;

  # Adb setup
  #programs.adb.enable = true;
  #users.users.tina.extraGroups = [ "adbusers" ];
  #snixpkgs.config.android_sdk.accept_license = true;
}
