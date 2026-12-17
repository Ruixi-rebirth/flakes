{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  asar,
  nodejs,
  autoPatchelfHook,
  makeWrapper,
  coreutils,
  gnused,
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
}:

stdenv.mkDerivation rec {
  pname = "binance";
  version = "2.1.0";

  src = fetchurl {
    url = "https://github.com/binance/desktop/releases/download/v${version}/binance-${version}-amd64-linux.deb";
    sha256 = "8b05ddbeb15f0d40e9554d27a37bb0695ac01da3f96ab5626da2d9fb8cce560c";
  };

  nativeBuildInputs = [
    dpkg
    nodejs
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    at-spi2-core
    gtk3
    libgbm
    libglvnd
    libnotify
    libsecret
    libuuid
    libxscrnsaver
    libxtst
    nss
  ];

  unpackPhase = ''
    dpkg-deb -x $src .
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share
    cp -r opt $out/
    cp -r usr/share/* $out/share/

    chmod u+w "$out/opt/Binance/resources/app.asar"
    node ${./enable-hardware-acceleration.cjs} \
      "${asar}/lib/node_modules/@electron/asar" "$out/opt/Binance/resources/app.asar"

    if [ -f "$out/share/applications/binance.desktop" ]; then
      substituteInPlace "$out/share/applications/binance.desktop" \
        --replace-fail "/opt/Binance/binance" "$out/bin/binance"
    fi

    makeWrapper "$out/opt/Binance/binance" "$out/opt/Binance/binance-wrapped" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath buildInputs}" \
      --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform=wayland}}"

    install -m755 ${./fontconfig-compat.sh} "$out/opt/Binance/fontconfig-compat"
    patchShebangs "$out/opt/Binance/fontconfig-compat"

    # Binance queries ps by session ID using its main process PID.
    makeWrapper "$out/opt/Binance/fontconfig-compat" "$out/bin/binance" \
      --prefix PATH : "${
        lib.makeBinPath [
          coreutils
          gnused
        ]
      }" \
      --add-flags "${lib.getExe' util-linux "setsid"} --wait $out/opt/Binance/binance-wrapped"

    runHook postInstall
  '';

  meta = {
    description = "Binance Desktop Application";
    homepage = "https://www.binance.com/";
    platforms = [ "x86_64-linux" ];
  };
}
