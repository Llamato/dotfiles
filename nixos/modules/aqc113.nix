{ lib, ... }: {
  hardware.asahi.enable = true;

  boot.kernelPatches = [
    {
      name = "enable-aqtion";
      patch = null;
      structuredExtraConfig = with lib.kernel; {
        AQTION = module;
      };
    }
  ];

  # force in userspace
  boot.kernelModules = [ "atlantic" ];
}
