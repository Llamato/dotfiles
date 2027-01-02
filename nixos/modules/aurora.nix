{
  aurora,
  pkgs,
  lib,
  config,
  ...
}:
let
  # The aurora-silicon/linux commit to build instead of the one this channel's
  # sources.json pins. Keep it on a commit whose Makefile still reads the same
  # version as pins.kernel-aurora.version (7.3.0): pkgs/kernel.nix asserts
  # include/config/kernel.release equals that pin.
  kernelRev = "f0b1f465865621eaecf419ef8b145c4acef2a230";
in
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
  # Aurora's kernel is pinned in nixos-aurora's sources.json (kernel-aurora), so
  # overriding the source is the only way to run a newer aurora-silicon/linux
  # commit than the channel ships. Mirror the overlay's own src shape -- fetchurl
  # with a flat hash, plus a `rev` attribute, because pkgs/kernel.nix reads
  # src.rev for provenance (auroraSourceCommit, $out/aurora-source-commit and
  # /etc/aurora/parity.json). Note lib.fakeSha256 is unusable here: it is bare
  # hex zeros with no hash type, which Lix refuses before it ever downloads, so
  # it never prints a "got:" hash. Use an SRI fake hash, or
  # `nix store prefetch-file --hash-type sha256 <url>` to get the real one.
  boot.kernelPackages = lib.mkForce (
    pkgs.linuxPackagesFor (
      pkgs.linux-asahi.kernel.override {
        # The 10GbE/Thunderbolt DMA fixes (see nixos/modules/aqc113-10g-perf.nix)
        # are applied to the source here rather than through boot.kernelPatches:
        # this .override appends to the kernel's existing patch list instead of
        # replacing it -- nixos-apple-silicon already threads
        # config.boot.kernelPatches into pkgs.linux-asahi.kernel itself -- so a
        # patch file named in boot.kernelPatches reaches the builder twice and
        # patch(1) refuses the second pass. Entries that only change the config
        # (patch = null, like aqc113.nix's AQTION) survive double application
        # unnoticed, which is why this went unseen until now.
        src =
          (pkgs.applyPatches {
            name = "linux-aurora-${kernelRev}-nic-10g";
            src = pkgs.fetchurl {
              name = "kernel-aurora-${kernelRev}.tar.gz";
              url = "https://codeload.github.com/aurora-silicon/linux/tar.gz/${kernelRev}";
              hash = "sha256-vrL1+Xr9BPnCdDu6zVwSHnTkJjZnpyF7iZ0mLo8YsGU=";
            };
            patches = [
              ../patches/kernel-0002-apple-dart-fq-map-flush.patch
              ../patches/kernel-0003-apple-cio-pcie-adapter.patch
            ];
          })
          # Keep the provenance of the tree the patches sit on top of.
          // {
            rev = kernelRev;
          };
        # linuxPackagesFor drops nixos-apple-silicon's
        # `_kernelPatches = config.boot.kernelPatches` wiring, so re-thread it:
        # aqc113.nix's enable-aqtion patch would otherwise vanish.
        #
        # The extra entry is what makes a newer source build at all: pkgs/kernel.nix
        # configures from nixos-aurora's vendored ALARM resolved config
        # (kernel/config), which provenance-pins to the channel's pinned commit and
        # is therefore stale for any newer tree. kernel/validate-config.py then
        # treats the newer tree's own arch/arm64/configs/asahi.config as the wanted
        # fragment and refuses the build wherever that baseline drops an option:
        #   CONFIG_HID_APPLE_MTP_KIWI: wanted m, got n
        #   CONFIG_USB_BILLBOARD: wanted m, got n
        #   CONFIG_TYPEC_TPS6598X_DEBUG_COMMANDS: wanted y, got n
        # Re-request exactly those three, as the newer defconfig wants them. Keep
        # this list in sync when the commit changes: diff the two asahi.configs, e.g.
        #   curl -sfL https://raw.githubusercontent.com/aurora-silicon/linux/<rev>/arch/arm64/configs/asahi.config
        # A required request whose dependency Kconfig cannot satisfy still fails the
        # build, which is the point of the check.
        kernelPatches = config.boot.kernelPatches ++ [
          {
            name = "aurora-newer-kernel-defconfig";
            patch = null;
            structuredExtraConfig = with lib.kernel; {
              HID_APPLE_MTP_KIWI = module;
              USB_BILLBOARD = module;
              TYPEC_TPS6598X_DEBUG_COMMANDS = yes;
            };
          }
        ];
      }
    )
  );
  #aurora.desktop = "minimal";
  programs.steam.enable = false;
  aurora.fexMesa.enable = false;
  aurora.speakerguardd.v2.enable = false;
  aurora.speakers.stack = "speakersafetyd";
}
