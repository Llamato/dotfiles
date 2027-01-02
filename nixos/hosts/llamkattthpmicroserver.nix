{
  self,
  config,
  pkgs,
  lib,
  ...
}:
let
  semisecrets = (import ../../semisecrets.nix { inherit config pkgs lib; });
in
{

  #Tinas edits
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.supportedFilesystems = [ "ext4" ];

  networking = {
    hostName = "LlamKatttHpMicroServer";
    networkmanager.enable = false;
    hostId = "7eeb63ab";
    extraHosts = "127.0.0.1 homelab.llamato.dev";
  };

  time.timeZone = "Europe/Berlin";

  users = {
    defaultUserHome = "/mnt/raid/home";

    users = {
      tina = {
        isNormalUser = true;
        home = "/mnt/raid/home/tina";
        extraGroups = [
          "networkmanager"
          "wheel"
          "jamlytics"
        ];
        openssh.authorizedKeys.keys = semisecrets.semisecrets.tina.keys.ssh;
      };

      kattt = {
        isNormalUser = true;
        home = "/mnt/raid/home/kattt";

        #openssh.authorizedKeys.keys = [ "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDE5gfkj8BLRw6KBWJhlKbr3PDPzEunDrLH70cLI2VQhlVNccUlcYebS8LdVkPyyzGh9xaSmn0zkIZq7kGZAeOy3rlSQz/sFQ0zRicfb6uD2GVndn51drJQPthdxypGhl24JClyN0knhrils4angEMZFkq+UZr8ku7/wJxiXSbiiO5TUU0L26Ijk2kCEcHlRrjMyANMznE3UYffqcwlLOd+udqOrPwC9Hk/DdyDRzLsXcPVE+6prgFg+vx5OEdvdAO6QuO1S1zxKq9hRDJ7mELEmWjmHjuvfEY+ZVRUaP7dFAejyr+I3GFshhZu7OkGtD5Gd0SF5P4jNzGobcEYaJsJ tina" ];
      };
      tyler = {
        isNormalUser = true;
        home = "/mnt/raid/home/tyler";
        description = "Guy I know from way back when...";
        initialPassword = "IamInHell";
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIw9ADAxAp4BiARz2gkSWvh0LbORToF1yy7rhlLkw5nQ eddsa-key-20260208"
        ];
        extraGroups = [
          "networkmanager"
          "wheel"
        ];
      };
      britta = {
        isNormalUser = true;
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKPDrD/x9R6b+rXVYVGpi6bMvk3AyiAbCU/KRxoUYLIv tina@TinasMomsNas"
        ];
      };
    };
  };
  environment.systemPackages = with pkgs; [
    screen
    inetutils
    ethtool
    btop
    pciutils
    usbutils
    lm_sensors
    fastfetch
    sl
    rsync
    sshfs
    monero-cli
    xmrig
    cifs-utils
  ];

  #Networking
  #networkmanager.enable = lib.mkForce false;
  networking = {
    firewall.enable = false;
    useNetworkd = true;
    useDHCP = false;
  };
  systemd.network = {
    enable = true;

    # LACP bond setup
    netdevs."10-bond0" = {
      netdevConfig = {
        Name = "bond0";
        Kind = "bond";
      };

      bondConfig = {
        Mode = "802.3ad";
        TransmitHashPolicy = "layer2+3";
        MIIMonitorSec = "1s";
      };
    };

    # Bond slaves
    networks."10-eno1" = {
      matchConfig.Name = "eno1";
      networkConfig.Bond = "bond0";
    };

    networks."10-eno2" = {
      matchConfig.Name = "eno2";
      networkConfig.Bond = "bond0";
    };

    networks."20-bond0" = {
      matchConfig.Name = "bond0";
      networkConfig = {
        Address = [ "192.168.3.11/24" ];
        Gateway = "192.168.3.1";
        DNS = [ "192.168.3.1" ];
      };
    };

    # Usb 2.5gbit/s Main
    networks."30-usb-main" = {
      matchConfig.Name = "enp4s0u1";
      networkConfig = {
        Address = [ "10.20.30.4/24" ];
        #Gateway = "10.20.30.1";
      };
      dhcpV4Config = {
        RouteMetric = 2000; # higher priority than bond
      };
    };
  };

  #Services
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      GatewayPorts = "clientspecified";
    };
  };
}
