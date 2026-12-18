{
  lib,
  stdenv,
  fetchurl,
  unzip,
  jre,
  makeWrapper,
}:

let
  # Platform directory inside the zip, keyed by Nix system.
  platformMap = {
    "x86_64-linux" = "linux-amd64";
    "aarch64-linux" = "linux-aarch64";
    "aarch64-darwin" = "macos-aarch64";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "multipaint";
  version = "2026.1";

  src = fetchurl {
    url = "https://multipaint.kameli.net/multipaint_P4.zip";
    hash = "sha256-TQJxxn98wIgg3vDKicCk6eyUIBJxxfa9nlgxPIUN0fc=";
  };

  strictDeps = true;
  __structuredAttrs = true;

  nativeBuildInputs = [
    unzip
    makeWrapper
  ];

  buildInputs = [ jre ];

  unpackPhase = ''
    runHook preUnpack
    unzip -q $src
    runHook postUnpack
  '';

  sourceRoot = "multipaint/${platformMap.${stdenv.hostPlatform.system}}";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/share/multipaint
    cp -r lib data $out/share/multipaint
    makeWrapper ${jre}/bin/java $out/bin/multipaint \
      --add-flags "-Djna.nosys=true \
      -Djava.library.path=$out/share/multipaint/lib \
      -cp $out/share/multipaint/lib/multipaint.jar:$out/share/multipaint/lib/jogl-all.jar:$out/share/multipaint/lib/gluegen-rt.jar:$out/share/multipaint/lib/core.jar \
      multipaint"
    runHook postInstall
  '';

  meta = {
    description = "Paint program for retro 8-bit computer screen modes";
    homepage = "https://multipaint.kameli.net/";
    license = lib.licenses.unfreeRedistributable;
    platforms = lib.attrNames platformMap;
    mainProgram = "multipaint";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
