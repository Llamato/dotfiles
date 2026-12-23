{ lib, pkgs, ... }:
let
  sshKeys = [
    "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDE5gfkj8BLRw6KBWJhlKbr3PDPzEunDrLH70cLI2VQhlVNccUlcYebS8LdVkPyyzGh9xaSmn0zkIZq7kGZAeOy3rlSQz/sFQ0zRicfb6uD2GVndn51drJQPthdxypGhl24JClyN0knhrils4angEMZFkq+UZr8ku7/wJxiXSbiiO5TUU0L26Ijk2kCEcHlRrjMyANMznE3UYffqcwlLOd+udqOrPwC9Hk/DdyDRzLsXcPVE+6prgFg+vx5OEdvdAO6QuO1S1zxKq9hRDJ7mELEmWjmHjuvfEY+ZVRUaP7dFAejyr+I3GFshhZu7OkGtD5Gd0SF5P4jNzGobcEYaJsJ tina"
  ];
  password = "llamato";
in
{
  imports = [ ../modules/dbus-switch-guard.nix ];

  #Change this only after reinstall
  system.stateVersion = "25.05";

  # Don't ship nixos-generate-config on this headless board: it pulls
  # bcachefs-tools -> rust-bindgen -> clang -> compiler-rt, which does not
  # cross-compile to armv7l in 26.11.
  system.tools.nixos-generate-config.enable = false;

  time.timeZone = "Europe/Berlin";
  i18n.defaultLocale = "en_US.UTF-8";

  nix.settings = {
    sandbox = false;
    #sandbox-fallback = true;
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    extra-platforms = [ "gccarch-armv7-a" ];
    trusted-users = sshKeys;
  };

  nixpkgs = {
    config = {
      allowUnfree = true;
      allowEmulation = true;
      allowUnsupportedSystem = true;
      doCheckByDefault = false;
      doInstallCheck = false;
    };
    overlays = [
      (
        final: prev:
        prev.lib.optionalAttrs (prev.stdenv.buildPlatform != prev.stdenv.hostPlatform) {
          fastfetch-unwrapped = prev.fastfetch-unwrapped.overrideAttrs (o: {
            buildInputs = prev.lib.remove prev.rpm (
              prev.lib.remove prev.enlightenment.efl o.buildInputs
            );
            cmakeFlags = o.cmakeFlags ++ [
              (prev.lib.cmakeBool "ENABLE_EET" false)
              (prev.lib.cmakeBool "ENABLE_RPM" false)
            ];
          });
        }
      )
      # libultrahdr 1.4.0 unconditionally compiles its NEON sources on armv7l, but
      # nixpkgs removes the -mfpu=neon compile flags. GCC 16 then fails with
      # "target specific option mismatch". Use the scalar path on this board.
      (_final: prev: {
        libultrahdr = prev.libultrahdr.overrideAttrs (old: {
          cmakeFlags = (old.cmakeFlags or [ ]) ++ [ "-DUHDR_ENABLE_INTRINSICS=OFF" ];
        });
      })
    ];
  };

  hardware = {
    deviceTree.enable = false;
    enableRedistributableFirmware = true;
    # Headless server; Mesa's Rust drivers don't cross-compile to armv7l
    # in 26.11. The kernel framebuffer/serial console still work.
    graphics.enable = false;
  };

  users.users = {
    root = {
      initialPassword = password;
      openssh.authorizedKeys.keys = sshKeys;
    };
    tina = {
      isNormalUser = true;
      description = "llamato";
      extraGroups = [ "networkmanager" "wheel" "input" "dailout" ];
      initialPassword = password;
      openssh.authorizedKeys.keys = sshKeys; 
    };
  };

  environment.systemPackages = with pkgs; [
    git
    wget
    sl
    fastfetch-unwrapped
    hyfetch
    ethtool
    mtr
    minicom
    picocom
    ncdu_1
    screen
    tmux
    socat
    file
    delta
    ripgrep
    btop
    htop
    atftp
    python313
    python313Packages.spidev
    dtc
    (pkgs.callPackage ../packages/serial-tether/package.nix { })
  ];

  services = {
    openssh = {
      enable = true;
      settings = {
        KbdInteractiveAuthentication = lib.mkDefault false;
        PasswordAuthentication = lib.mkDefault true;
        PermitRootLogin = "yes"; # Debug / dev !!!
      };
    };
  };

  networking = {
    hostName = "nixBpiM1";
    useNetworkd = false;
    useDHCP = false;
    firewall.enable = false;
  };

  systemd.network = {
    enable = true;
    networks."99-ethernet-default-dhcp" = {
      matchConfig.Name = "end0";
      networkConfig = {
        DHCP = "yes";
        MulticastDNS = true;
      };
      linkConfig = {
        RequiredForOnline = "routable";
        ActivationPolicy = "always-up";
      };
    };
  };

  systemd.services.bring-up-end0 = {
    description = "Bring up end0 network interface";
    after = [
      "network.target"
      "systemd-networkd.service"
    ];
    wants = [ "network.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.iproute2}/bin/ip link set end0 up";
    };
    wantedBy = [ "multi-user.target" ];
  };
}
