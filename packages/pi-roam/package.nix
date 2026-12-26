{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

let
  manifest = lib.importJSON ./manifest.json;
  fetchPiece =
    piece:
    fetchurl {
      url = "https://dl.earendil.com/pi-roam/stable/files/${piece.file}";
      inherit (piece) sha256;
    };
in
assert lib.assertMsg (manifest.format == 2) "Pi Roam's release manifest changed format";
stdenv.mkDerivation {
  pname = "pi-roam";
  version = manifest.build;

  srcs = map fetchPiece [
    manifest.pieces.pi-roam
    manifest.pieces.node.linux-x64
    manifest.pieces.piEnv.linux-x64
  ];

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];

  dontUnpack = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    root=$out/lib/pi-roam
    read -r server node piEnv <<< "$srcs"
    mkdir -p $out/bin $root/node $root/pi-env
    tar -xzf $server -C $root
    tar -xzf $node -C $root/node
    tar -xzf $piEnv -C $root/pi-env

    cat > $out/bin/pi-roam <<EOF
    #!${stdenv.shell}
    exec $root/node/bin/node $root/node_modules/@earendil-works/pi-roam/dist/pi-roam.js "\$@"
    EOF
    chmod +x $out/bin/pi-roam

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    HOME=$TMPDIR $out/bin/pi-roam paths --json > /dev/null
    $out/lib/pi-roam/node/bin/esbuild --version > /dev/null
  '';

  meta = {
    description = "Pi Roam server and command";
    homepage = "https://pi.dev/roam";
    mainProgram = "pi-roam";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
