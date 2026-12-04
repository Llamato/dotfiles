{
  aurora,
  pkgs,
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    aurora.inputs.apple-silicon.overlays.default
    aurora.overlays.default
    (final: prev: {
      libfprint = prev.libfprint.overrideAttrs (old: {
        doInstallCheck = false;
        doCheck = false;
      });
    })
  ];
  boot.kernelPackages = lib.mkForce (
    pkgs.linuxPackagesFor (
      pkgs.linux-asahi.kernel.override {
        src = pkgs.fetchFromGitHub {
          owner = "aurora-silicon";
          repo = "linux";
          rev = "f0b1f465865621eaecf419ef8b145c4acef2a230";
          hash = lib.fakeSha256; # build once, copy the "got:" hash nix prints
        };
      }
    )
  );
  #aurora.desktop = "minimal";
  programs.steam.enable = false;
  aurora.fexMesa.enable = false;
}
