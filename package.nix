{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  versionCheckHook,
  desktop-file-utils,
  addDriverRunpath,
  libxcb,
  libxkbcommon,
  llvmPackages,
  wayland,
  vulkan-loader,
  libglvnd,
}:
let
  sources = lib.importJSON ./sources.json;
  inherit (stdenv.hostPlatform) system;
  asset = sources.systems.${system};
  runtimeLibraryPath = lib.makeLibraryPath [
    wayland
    vulkan-loader
    libglvnd
  ];
in
stdenvNoCC.mkDerivation {
  pname = "delta";
  inherit (sources) version;

  src = fetchurl {
    inherit (asset) url hash;
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];
  buildInputs = [
    libxcb
    libxkbcommon
  ]
  ++ lib.optionals stdenv.hostPlatform.isx86_64 [ llvmPackages.libunwind ];

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/delta "$out/bin/delta"
    install -Dm755 bin/delta-app "$out/bin/delta-app"
    mkdir -p "$out/share"
    cp -a share/icons "$out/share/icons"
    install -Dm644 share/applications/dev.zed.Delta.desktop \
      "$out/share/applications/dev.zed.Delta.desktop"
    substituteInPlace "$out/share/applications/dev.zed.Delta.desktop" \
      --replace-fail "Exec=delta " "Exec=$out/bin/delta "

    runHook postInstall
  '';

  postFixup = ''
    for program in delta delta-app; do
      wrapProgram "$out/bin/$program" \
        --prefix LD_LIBRARY_PATH : "${runtimeLibraryPath}:${addDriverRunpath.driverLink}/lib" \
        --set DELTA_UPDATE_EXPLANATION \
          "Delta is managed by Nix; update your flake input to install a newer release."
    done
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    versionCheckHook
    desktop-file-utils
  ];
  versionCheckProgram = "${placeholder "out"}/bin/delta-app";
  postInstallCheck = ''
    desktop-file-validate "$out/share/applications/dev.zed.Delta.desktop"
    "$out/bin/delta" --version
  '';

  meta = {
    description = "Delta, Zed's AI coding assistant";
    homepage = "https://delta.dev";
    license = lib.licenses.unfree;
    platforms = builtins.attrNames sources.systems;
    mainProgram = "delta";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
