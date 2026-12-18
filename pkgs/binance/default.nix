{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  coreutils,
  gnused,
  procps,
  alsa-lib,
  at-spi2-core,
  gtk3,
  libgbm,
  libglvnd,
  libnotify,
  libsecret,
  libuuid,
  libxscrnsaver,
  libxtst,
  nss,
  util-linux,
  xdg-utils,
  commandLineArgs ? "",
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "binance";
  version = "2.6.1";

  src = fetchurl {
    url = "https://download.binance.com/desktop/linux/production/binance-${finalAttrs.version}-amd64-linux.deb";
    hash = "sha512-plYOMx1lt+/esU8bRVmNVNmtJCoZalaPCPkoDUlrGV7TzeRfZ2xeVzSem0HJYfGsLSZCZ7OY/w4EGbAE1IFmPA==";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    at-spi2-core
    gtk3
    libxscrnsaver
    libxtst
    nss
  ];

  runtimeDependencies = [
    libgbm
    libglvnd
    libnotify
    libsecret
    libuuid
  ];

  dontConfigure = true;
  dontBuild = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib/binance $out/share
    cp -r opt/Binance/* $out/lib/binance/
    cp -r usr/share/* $out/share/

    # Disable built-in auto-updater.
    rm -f "$out/lib/binance/resources/app-update.yml" \
      "$out/lib/binance/resources/package-type"

    if [ -f "$out/share/applications/binance.desktop" ]; then
      substituteInPlace "$out/share/applications/binance.desktop" \
        --replace-fail "/opt/Binance/binance" "$out/bin/binance"
    fi

    # Filter out newer Fontconfig rules incompatible with the bundled Electron.
    install -m755 ${./fontconfig-compat.sh} "$out/lib/binance/fontconfig-compat"
    patchShebangs "$out/lib/binance/fontconfig-compat"

    runHook postInstall
  '';

  postFixup = ''
    makeWrapper "$out/lib/binance/binance" "$out/lib/binance/binance-wrapped" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : "${
        lib.makeBinPath [
          procps
          xdg-utils
        ]
      }" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}" \
      --add-flags ${lib.escapeShellArg commandLineArgs}

    # Binance queries ps by session ID using its main process PID.
    makeWrapper "$out/lib/binance/fontconfig-compat" "$out/bin/binance" \
      --prefix PATH : "${
        lib.makeBinPath [
          coreutils
          gnused
        ]
      }" \
      --add-flags "${lib.getExe' util-linux "setsid"} --wait $out/lib/binance/binance-wrapped"
  '';

  meta = {
    description = "Binance Desktop Application";
    homepage = "https://www.binance.com/";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "binance";
    platforms = [ "x86_64-linux" ];
  };
})
