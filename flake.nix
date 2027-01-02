{
  description = "Tina's NixOS configurations and dotfiles";

  inputs = {
    #nixos package repos
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-jamlytics.url = "git+ssh://git@github.com/Jamlytics/nixpkgs.git?ref=main";

    #nix darwin package repos
    nixpkgs-darwin.url = "github:nixos/nixpkgs/nixpkgs-26.05-darwin";
    nix-darwin.url = "github:LnL7/nix-darwin/nix-darwin-26.05";

    #specialty hardware support
    apple-silicon.url = "github:nix-community/nixos-apple-silicon";
    aurora.url = "github:aurora-silicon/nixos-aurora/channel-testing";
    nixos-muvm-fex.url = "github:nrabulinski/nixos-muvm-fex";

    #Ai
    strata-nix.url = "github:Yunor743/strata.nix";

    #btop
    btop.url = "github:Llamato/btop/testing";

    #3dxdisp
    spacepilotDisplay.url = "github:Llamato/3dxdisp/master";

    #logitech
    /*
      openlogi = {
        url = "github:AprilNEA/OpenLogi";
        inputs.nixpkgs.follows = "nixpkgs";
      };
    */

    #security
    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #hyprland and it's addons
    easymotion = {
      url = "github:zakk4223/hyprland-easymotion";
      inputs.hyprland.follows = "nixpkgs";
    };

    #software made by Tina
    gcalc.url = "github:llamato/gcalc";
    gcrypt.url = "github:llamato/gcrypt";
    gbounce.url = "github:llamato/glossyBallBounce";
    cbmtext.url = "github:llamato/cbmText";

    #software made by friends
    kurogane.url = "github:0x48piraj/kurogane/master";
    wrong8007.url = "github:llamato/wrong8007/ko.cer.patch";
    devnotify = {
      url = "github:ShyAssassin/devnotify";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rom-a-dotfiles = {
      url = "github:HyprGirl/dotfiles";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      nix-darwin,
      apple-silicon,
      aurora,
      strata-nix,
      wrong8007,
      ...
    }@inputs:
    let
      inherit (self) outputs;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "armv7l-linux"
      ];
      lib = nixpkgs.lib;
      forAllSystems = lib.genAttrs systems;
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
      disableTestsOverlay =
        final: prev:
        let
          disableChecks =
            mkDerivation: args:
            if builtins.isFunction args then
              mkDerivation (
                finalAttrs:
                (args finalAttrs)
                // {
                  doCheck = false;
                  doInstallCheck = false;
                }
              )
            else
              mkDerivation (
                args
                // {
                  doCheck = false;
                  doInstallCheck = false;
                }
              );
        in
        {
          stdenv = prev.stdenv // {
            mkDerivation = disableChecks prev.stdenv.mkDerivation;
          };
          stdenvNoCC = prev.stdenvNoCC // {
            mkDerivation = disableChecks prev.stdenvNoCC.mkDerivation;
          };
        };
      rtd129xPlatform = {
        system = "aarch64-linux";
        gcc = {
          arch = "armv8-a+crc+crypto";
          tune = "cortex-a53";
        };
      };
      sandybridgePlatform = import nixpkgs {
          system = "x86_64-linux";
          gcc.arch = "sandybridge";
          gcc.tune = "sandybridge";
      };
      zen5platform = import nixpkgs {
        localSystem = {
          system = "x86_64-linux";
          gcc.arch = "znver5";
          gcc.tune = "znver5";
        };
        config.allowUnfree = true;
        overldays = [ disableTestsOverlay ];
      };
      pkgsCrossFor =
        system:
        import nixpkgs {
          inherit system;
          localSystem = "x86_64-linux";
          crossSystem = system;
          config.allowUnfree = true;
        };
      makePackagesInPathWith =
        pkgs: packagesPath:
        let
          lib = pkgs.lib;
          system = pkgs.stdenv.hostPlatform.system;
        in
        lib.filterAttrs (pname: pdrv: builtins.elem system pdrv.meta.platforms) (
          builtins.listToAttrs (
            map
              (packageName: {
                name = packageName;
                value = pkgs.callPackage "${packagesPath}/${packageName}/package.nix" { };
              })
              (
                builtins.attrNames (
                  lib.filterAttrs (name: value: value == "directory") (builtins.readDir packagesPath)
                )
              )
          )
        );
    in
    {
      packages = forAllSystems (system: makePackagesInPathWith (pkgsFor system) ./nixos/packages);

      lib = {
        foldl1 =
          op: list:
          if list == [ ] then
            throw "foldl1: empty list"
          else
            builtins.foldl' op (builtins.head list) (builtins.tail list);

        startsWith = with builtins; pattern: str: (length (match "^(${pattern}).*" str)) > 0;
        endsWith = with builtins; pattern: str: (length (match "*.^(${pattern})" str)) > 0;

        normalizeLicense =
          license:
          if builtins.isList license then
            if builtins.length license > 1 then
              self.lib.foldl1 (
                acc: first: second:
                nixpkgs.lib.licenses.AND first second
              )
            else
              builtins.head license
          else
            license;
      };

      nixosConfigurations =
        let
          specialArgs = {
            inherit inputs outputs self;
          };
        in
        {
          wannabeonyx = nixpkgs.lib.nixosSystem {
            specialArgs = specialArgs // {
              overlays = [ disableTestsOverlay ];
            };
            system = "x86_64-linux";
            modules = [
              /*{
                nixpkgs.hostPlatform = {
                    system = "x86_64-linux";
                    gcc.arch = "znver5";
                    gcc.tune = "znver5";
                  };
                  #overlays =  [ disableTestsOverlay ];
                }*/

              ./common.nix

              ./nixos/hosts/wannabeonyx.nix
              ./nixos/hosts/wannabeonyx-hw.nix              

              #openlogi.nixosModules.default
              ./nixos/modules/kde4.nix
          

              ./nixos/services/commenssh.nix

              ./nixos/workspace/qssh.nix
              ./nixos/workspace/hyprland.nix
              ./nixos/workspace/communications.nix
              ./nixos/workspace/dev.nix
              ./nixos/workspace/reveng.nix
              ./nixos/workspace/eda.nix
              ./nixos/workspace/3d.nix
              ./nixos/workspace/benchmark.nix
              ./nixos/workspace/office.nix
              ./nixos/workspace/media.nix
              ./nixos/workspace/monitoring.nix
              ./nixos/workspace/ime.nix
              ./nixos/workspace/lto.nix
              #./zvitWg.nix
            ];
          };

          wannabeinthebasement = nixpkgs.lib.nixosSystem rec {
            inherit specialArgs;
            system = "x86_64-linux";
            modules = [
              
              {
                nixpkgs.hostPlatform = {
                  system = "x86_64-linux";
                  gcc.arch = "sandybridge";
                  gcc.tune = "sandybridge";
                };
              }

              ./common.nix

              ./nixos/hosts/wannabeinthebasement.nix
              ./nixos/hosts/wannabeinthebasement-hw.nix

              ./nixos/modules/dellfancontrol.nix

              (import ./nixos/modules/jamlytics.nix (
                let
                  pkgs = pkgsFor system;
                  lib = pkgs.lib;
                in
                {
                  inherit pkgs lib;
                  homedir = "/home";
                }
              ))

              ./nixos/services/nfs.nix
              ./nixos/services/virtualmaschines.nix
              ./nixos/services/storageserver.nix
              ./nixos/services/hydraheart.nix
              ./nixos/services/hydrastomach.nix
              ./nixos/services/devserver.nix
              (import ./nixos/services/smb.nix {
                shares = [
                  "osraid"
                  "stripe"
                ];
              })
            ];
          };

          llamkatttserver = nixpkgs-unstable.lib.nixosSystem rec {
            inherit specialArgs;
            system = "x86_64-linux";
            modules = [
              ./common.nix

              ./nixos/hosts/llamkattthpmicroserver.nix
              ./nixos/hosts/llamkattthpmicroserver-hw.nix

              (import ./nixos/modules/jamlytics.nix (
                let
                  pkgs = pkgsFor system;
                  lib = pkgs.lib;
                in
                {
                  inherit pkgs lib;
                  homedir = "/mnt/raid/home";
                }
              ))

              #./nixos/services/qssh.nix
              ./nixos/services/nfs.nix
              ./nixos/services/virtualmaschines.nix
              ./nixos/services/devserver.nix
              ./nixos/services/storageserver.nix
              ./nixos/services/murmur.nix
              #./nixos/services/qbittorrent-nox.nix
              ./nixos/services/hydrastomach.nix

              (import ./nixos/services/wireguard.nix {
                peers = [
                  {
                    publicKey = "q6ezuOFhYdjmQzcO/h/1R6R+Q9nmtgww7FtwpsaXd2w=";
                    address = "10.10.0.2";
                  } # zvit
                  {
                    publicKey = "B1QWfWuJpl4pLMS8MeGXukwSLnVBGXAMSJaPnoMII2U=";
                    address = "10.10.0.3";
                  } # quinten
                  {
                    publicKey = "XFl0rIujwW85KZOVG0MGTWh5dBmQ2Jw9zG1tERWoxzg=";
                    address = "10.10.0.4";
                  } # piyush
                  {
                    publicKey = "wncstUP1Jet5xt6jaaH5vb9Cn1U8olw8WcdnCme16Hg=";
                    address = "10.10.0.5";
                  } # Tina
                  {
                    publicKey = "8AJ4ElmJGXhAwA4y0yGTLm8frOYxcUgj2dM8f/X3nzg=";
                    address = "10.10.0.6";
                  } # Tina-Phone
                ];
                firewallDevice = "bond0";
              })
              (import ./nixos/services/smb.nix {
                shares = [
                  "raid"
                ];
              })
              (import ./nixos/services/bunserver.nix {
                pkgs = nixpkgs.legacyPackages.${system};
                bun = self.packages.${system}.bun-baseline;
                servingDirectory = "/mnt/raid/www/public";
              })

            ];
          };
          wannabethinkpad = aurora.inputs.nixpkgs.lib.nixosSystem rec {
            system = "aarch64-linux";
            specialArgs = { inherit inputs outputs aurora; };
            modules = [
              ./common.nix

              ./nixos/hosts/wannabethinkpad.nix
              ./nixos/hosts/wannabethinkpad-hw.nix

              aurora.inputs.apple-silicon.nixosModules.default
              aurora.nixosModules.default
              aurora.nixosModules.installed
              ./nixos/modules/aurora.nix
              ./nixos/modules/aqc113.nix
              ./nixos/modules/aqc113-10g-perf.nix
              ./nixos/modules/modelm.nix
              ./nixos/modules/cosmic.nix

              ./nixos/workspace/dev.nix
              ./nixos/workspace/eda.nix
              #./nixos/workspace/3d.nix
              ./nixos/workspace/office.nix
              ./nixos/workspace/communications.nix
              ./nixos/workspace/monitoring.nix
              ./nixos/workspace/benchmark.nix
              ./nixos/workspace/media.nix
              (import ./nixos/workspace/uni.nix {
                pkgs = nixpkgs-unstable.legacyPackages.${system};
              })
            ];
          };

          wannabewannabethinkpad = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              ./common.nix

              ./nixos/hosts/wannabethinkpad.nix
              ./nixos/hosts/wannabewannabethinkpad-hw.nix

              ./nixos/workspace/hyprland.nix
              ./nixos/workspace/dev.nix
            ];
          };

          actuallythinkpad = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              ./common.nix

              ./nixos/hosts/actuallythinkpad.nix
              ./nixos/hosts/actuallythinkpad-hw.nix

              ./nixos/workspace/dev.nix
              ./nixos/workspace/communications.nix
              ./nixos/workspace/office.nix
              ./nixos/workspace/monitoring.nix
            ];
          };

          wannaberiscv = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              ./common.nix

              ./nixos/hosts/wannaberiscv.nix
              ./nixos/hosts/wannaberiscv-hw.nix

              wrong8007.nixosModules.default

              ./nixos/workspace/dev.nix
              ./nixos/workspace/3d.nix
              ./nixos/workspace/office.nix
              ./nixos/workspace/media.nix
              ./nixos/workspace/monitoring.nix
              ./nixos/workspace/benchmark.nix
            ];
          };

          nixnasduo = nixpkgs.lib.nixosSystem {
            system = "aarch64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              {
                nixpkgs.buildPlatform = "x86_64-linux";
                nixpkgs.hostPlatform = rtd129xPlatform;
              }

              ./common.nix

              ./nixos/hosts/nixnasduo.nix
              ./nixos/hosts/nixnasduo-hw.nix

              ./nixos/modules/nixnas.nix

              #./nixos/services/qbittorrent-nox.nix
              ./nixos/services/hydrastomach.nix
            ];
          };

          nixnasmono = nixpkgs.lib.nixosSystem {
            system = "aarch64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              {
                nixpkgs.buildPlatform = "x86_64-linux";
                nixpkgs.hostPlatform = rtd129xPlatform;
              }

              ./common.nix

              ./nixos/hosts/nixnasmono.nix
              ./nixos/hosts/nixnas-hw.nix

              ./nixos/modules/nixnas.nix
            ];
          };

          wannabenixnas = nixpkgs.lib.nixosSystem {
            system = "aarch64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              {
                nixpkgs.buildPlatform = "x86_64-linux";
                nixpkgs.hostPlatform = rtd129xPlatform;
              }

              ./common.nix

              ./nixos/hosts/wannabenixnas.nix
              ./nixos/hosts/wannabenixnas-hw.nix

              ./nixos/modules/nixnas.nix
            ];
          };

          bpim1 = nixpkgs.lib.nixosSystem {
            specialArgs = { inherit inputs outputs; };
            modules = [
              {
                nixpkgs.hostPlatform = "armv7l-linux";
                nixpkgs.buildPlatform = "x86_64-linux";
              }

              ./nixos/hosts/bpim1.nix
              ./nixos/hosts/bpim1-hw.nix
            ];
          };

          wannabethinkpadsmother = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              ./common.nix

              ./nixos/hosts/actuallythinkpad.nix
              ./nixos/hosts/wannabethinkpadsmother-hw.nix

              ./nixos/workspace/dev.nix
            ];
          };

          nixray = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              ./common.nix

              ./nixos/hosts/nixray.nix
              ./nixos/hosts/nixray-hw.nix
            ];
          };

          idonotevenknowwhatiwantthistobe = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs outputs; };
            modules = [
              ./common.nix

              ./nixos/hosts/actuallythinkpad.nix
              ./nixos/hosts/idonotevenknowwhatiwantthistobe-hw.nix

              ./nixos/workspace/dev.nix
            ];
          };
        };
      darwinConfigurations = {
        apowerbooksgrandchild = nix-darwin.lib.darwinSystem {
          system = "aarch64-darwin";
          specialArgs = { inherit inputs outputs; };
          modules = [
            #./common.nix
            ./darwin/hosts/apowerbooksgrandchild.nix
          ];
        };
      };

      hydraJobs = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            localSystem = "x86_64-linux";
            crossSystem = system;
            config.allowUnfree = true;
          };
          lib = pkgs.lib;
        in
        lib.filterAttrs (_: pdrv: lib.meta.availableOn pkgs.stdenv.hostPlatform pdrv) (
          lib.filterAttrs (
            pname: package:
            lib.licenses.isFree (self.lib.normalizeLicense (package.meta.license or lib.licenses.free))
          ) (makePackagesInPathWith pkgs ./nixos/packages)
        )
      );
    };
}
