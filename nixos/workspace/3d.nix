{
  inputs,
  pkgs,
  ...
}:
let
  spacepilotDisplay = inputs.spacepilotDisplay.packages.${pkgs.system}.spacepilotDisplay.override {
    jamlytics = true;
  };
in
{
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="hidraw", KERNEL=="hidraw*", ATTRS{idVendor}=="046d", ATTRS{idProduct}=="c625", TAG+="systemd", ENV{SYSTEMD_WANTS}+="spacepilotJamlyticsDisplay.service"
  '';

  systemd.services.spacepilotJamlyticsDisplay = {
    unitConfig = {
      Description = "Display the jamlytics logo on connected 3dconnexion spacepilot devices";
      StartLimitBurst = 10;
      StartLimitIntervalSec = 30;
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${spacepilotDisplay}/bin/spacepilotdisplay ${spacepilotDisplay}/share/jamlytics.packed";
    };
  };
  hardware.spacenavd.enable = true;
  environment.systemPackages = with pkgs; [
    krita
    (blender.overrideAttrs (finalAttrs: prevAttrs: {
      # merge `env`, don't replace it: packages like unzip set `env.NIX_LDFLAGS`,
      # and a bare `env.NIX_CFLAGS_COMPILE = ...` shallow-merges over the whole
      # attrset and silently drops their linker flags (unzip then fails to link
      # against -lbz2).
      env = (prevAttrs.env or { }) // {
        NIX_CFLAGS_COMPILE = "${prevAttrs.env.NIX_CFLAGS_COMPILE or ""} -march=znver5";
      };
    }))
    freecad
    audacity
    spacenavd
    spacenav-cube-example
    spacepilotDisplay
  ];
}
