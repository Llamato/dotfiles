{ pkgs, ... }:
let
  forZen5 =
    pkg:
    pkg.overrideAttrs (
      finalAttrs: prevAttrs: {
        env = (prevAttrs.env or { }) // {
          NIX_CFLAGS_COMPILE = "${prevAttrs.env.NIX_CFLAGS_COMPILE or ""} -march=znver5";
        };
      }
    );
in
{
  environment.systemPackages = map forZen5 (
    with pkgs;
    [
      zip
      unzip
      xz
      gnutar
      p7zip
      rsync
    ]
  );
}
