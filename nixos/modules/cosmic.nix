{ pkgs, ... }: {
  services.desktopManager.cosmic.enable = true;
  environment.systemPackages = with pkgs; [
    wl-clipboard
  ];
}
