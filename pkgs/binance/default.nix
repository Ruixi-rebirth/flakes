{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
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

let
  extraArgs =
    if lib.isList commandLineArgs then lib.escapeShellArgs commandLineArgs else commandLineArgs;
  hasOzonePlatform = lib.hasInfix "--ozone-platform" extraArgs;
in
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

  dontConfigure = true;
  dontBuild = true;

  unpackPhase = ''
    dpkg-deb -x $src .
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share
    cp -r opt $out/
    cp -r usr/share/* $out/share/
    rm -f "$out/opt/Binance/resources/app-update.yml" \
      "$out/opt/Binance/resources/package-type"

    if [ -f "$out/share/applications/binance.desktop" ]; then
      substituteInPlace "$out/share/applications/binance.desktop" \
        --replace-fail "/opt/Binance/binance" "$out/bin/binance"
    fi

    makeWrapper "$out/opt/Binance/binance" "$out/opt/Binance/binance-wrapped" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath finalAttrs.buildInputs}" \
      --prefix PATH : "${
        lib.makeBinPath [
          procps
          xdg-utils
        ]
      }"${
        lib.optionalString (!hasOzonePlatform)
          " --add-flags ${lib.escapeShellArg "\${NIXOS_OZONE_WL:+\${WAYLAND_DISPLAY:+--ozone-platform=wayland}}"}"
      }${lib.optionalString (extraArgs != "") " --add-flags ${lib.escapeShellArg extraArgs}"}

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
    mainProgram = "binance";
    platforms = [ "x86_64-linux" ];
  };
})
