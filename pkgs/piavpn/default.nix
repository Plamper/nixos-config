{ lib
, stdenv
, fetchurl
, amneziawg-go
, autoPatchelfHook
, coreutils
, dbus
, fontconfig
, freetype
, glib
, libcap_ng
, libdrm
, libglvnd
, libice
, libnl
, libnsl
, libsm
, libx11
, libxau
, libxdmcp
, libxkbcommon
, openssl
, pcre2
, systemd
, systemdLibs
, wayland
, xterm
, zlib
}:

stdenv.mkDerivation rec {
  pname = "piavpn";
  version = "3.8-08539";

  src = fetchurl {
    url = "https://installers.privateinternetaccess.com/download/pia-linux-${version}.run";
    hash = "sha256-o88uK1DSlpO6WPCuIy5SxXhfAkSlbm7QBbaEsYdnOZ8=";
  };

  sourceRoot = "source";

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  nativeBuildInputs = [
    autoPatchelfHook
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    dbus
    fontconfig
    freetype
    glib
    libcap_ng
    libdrm
    libglvnd
    libice
    libnl
    libnsl
    libsm
    libx11
    libxau
    libxdmcp
    libxkbcommon
    openssl
    pcre2
    systemdLibs
    wayland
    zlib
  ];

  # Libraries loaded dynamically via dlopen() at runtime.
  # Note: we do NOT wrap pia-client/piactl/pia-daemon with makeWrapper because
  # pia-daemon authenticates IPC peers via SO_PEERCRED + /proc/<pid>/exe and
  # rejects `.pia-client-wrapped` / `.piactl-wrapped`. Instead, autoPatchelfHook
  # embeds all required library paths (including $out/opt/piavpn/lib) directly
  # into each binary's RUNPATH.
  runtimeDependencies = map lib.getLib [
    libcap_ng
    libdrm
    libglvnd
    libnl
    libnsl
    libxkbcommon
    wayland
  ];

  # Optional Qt6 plugins/QML modules bundled in the installer whose Qt6
  # shared libraries are not shipped by PIA itself.
  autoPatchelfIgnoreMissingDeps = [
    "libQt63D*.so.6"
    "libQt6Bodymovin.so.6"
    "libQt6Concurrent.so.6"
    "libQt6EglFSDeviceIntegration.so.6"
    "libQt6EglFsKmsSupport.so.6"
    "libQt6Labs*.so.6"
    "libQt6QmlLocalStorage.so.6"
    "libQt6QmlXmlListModel.so.6"
    "libQt6QuickParticles.so.6"
    "libQt6QuickTimeline.so.6"
    "libQt6Sql.so.6"
    "libQt6StateMachine*.so.6"
    "libQt6Svg.so.6"
    "libQt6VirtualKeyboard.so.6"
    "libQt6WlShellIntegration.so.6"
  ];

  unpackPhase = ''
    runHook preUnpack
    sh "$src" --noexec --target source
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/opt/piavpn" "$out/bin"

    cp -a piafiles/* "$out/opt/piavpn/"
    cp -a installfiles/*.sh "$out/opt/piavpn/bin/"
    chmod +x "$out/opt/piavpn/bin/"*.sh
    patchShebangs "$out/opt/piavpn/bin/"*.sh

    # Replace bundled Go binary with Nix-built amneziawg-go so autoPatchelfHook
    # does not corrupt the Go ELF layout (which otherwise segfaults in dl_main).
    ln -sf "${amneziawg-go}/bin/amneziawg-go" "$out/opt/piavpn/bin/pia-amneziawg-go"

    # Point mutable daemon settings/state directories to /opt/piavpn/{etc,var}
    ln -s /opt/piavpn/etc "$out/opt/piavpn/etc"
    ln -s /opt/piavpn/var "$out/opt/piavpn/var"

    # Update Qt paths to point into the Nix store
    substituteInPlace "$out/opt/piavpn/bin/qt.conf" \
      --replace-fail "/opt/piavpn" "$out/opt/piavpn"

    # Patch helper scripts for NixOS paths
    substituteInPlace "$out/opt/piavpn/bin/openvpn-updown.sh" \
      --replace-fail "/usr/bin/busctl" "${systemd}/bin/busctl" \
      --replace-fail "| tr :" "| ${coreutils}/bin/tr :"

    substituteInPlace "$out/opt/piavpn/bin/error-notice.sh" \
      --replace-fail 'readonly installDir="/opt/''${brandCode}vpn"' "readonly installDir=\"$out/opt/piavpn\""

    substituteInPlace "$out/opt/piavpn/bin/run-in-terminal.sh" \
      --replace-fail "/usr/bin/xterm" "${xterm}/bin/xterm"

    # Desktop entry and icon
    install -Dm644 installfiles/app-icon.png "$out/share/pixmaps/piavpn.png"
    install -Dm644 installfiles/piavpn.desktop "$out/share/applications/piavpn.desktop"
    substituteInPlace "$out/share/applications/piavpn.desktop" \
      --replace-fail "Path=/opt/piavpn/bin/" "Path=$out/opt/piavpn/bin/" \
      --replace-fail "/opt/piavpn/bin/pia-client" "$out/bin/pia-client"

    # Systemd unit for pia-daemon
    install -Dm644 installfiles/piavpn.service "$out/lib/systemd/system/piavpn.service"
    substituteInPlace "$out/lib/systemd/system/piavpn.service" \
      --replace-fail 'Environment="LD_LIBRARY_PATH=/opt/piavpn/lib"' 'Environment="SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt"' \
      --replace-fail "ExecStart=/opt/piavpn/bin/pia-daemon" $'ExecStartPre='"${coreutils}/bin/mkdir -p /opt/piavpn/etc /opt/piavpn/var"$'\nExecStart='"$out/bin/pia-daemon"

    for bin in pia-client pia-daemon piactl pia-support-tool; do
      ln -s "$out/opt/piavpn/bin/$bin" "$out/bin/$bin"
    done

    runHook postInstall
  '';

  preFixup = ''
    addAutoPatchelfSearchPath "$out/opt/piavpn/lib"
  '';

  meta = {
    description = "Private Internet Access VPN client";
    homepage = "https://www.privateinternetaccess.com/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "pia-client";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
