{ ... }:
let
  pkgs = import (fetchTarball {
    url = "https://github.com/NixOS/nixpkgs-channels/archive/nixos-15.09.tar.gz";
    sha256 = "sha256-6YsLYDFRodegNKnP6utINbAvjI65sSS6BUzDMiFAOCI=";
  }) { };
in
{
  environment.systemPackages = with pkgs; [
    kde4.networkmanagement
    kde4.kdemultimedia
    kde4.kdegraphics
    kde4.kdeutils
    kde4.applications
    kde4.kdebindings
    kde4.kdeaccessibility
    kde4.kde_baseapps
    kde4.kactivities
    kde4.kdeadmin
    kde4.kdeartwork
    kde4.kde_base_artwork
    kde4.kdenetwork
    kde4.kdepim
    kde4.kdepimlibs
    kde4.kdeplasma_addons
    kde4.kdesdk
    kde4.kdetoys
    kde4.kde_wallpapers
    kde4.kdewebdev
    kde4.oxygen_icons
    kde4.kdebase_workspace
    kde4.kdelibs
    kde4.kdevelop
    kde4.kdevplatform

    kde4.qtcurve
    kde4.ColorSchemes
    kde4.desktopthemes
    kde4.kscreensaver
    kde4.kwin_styles
    kde4.partitionManager
    kde4.qt4
    kde4.yakuake

    kde4.kgpg

    #kde4.kdegames
    #kde4.kdeedu
  ];
}
