{
  lib,
  stdenvNoCC,
  makeWrapper,
  writeShellApplication,
  writeText,
  quickshell,
  python3,
  dbus,
  jq,
  coreutils,
  gawk,
  gnugrep,
  gnused,
  procps,
  brightnessctl,
  networkmanager,
  bluez,
  fnott,
  cliphist,
  grim,
  wl-clipboard,
  systemd,
  wlctl ? null,
}:

let
  dashqWeather = writeShellApplication {
    name = "dashq-weather";
    runtimeInputs = [ python3 ];
    text = ''
      exec python3 ${../scripts/weather.py} "$@"
    '';
  };

  tagsFilter = writeText "dashq-tags.jq" (builtins.readFile ../scripts/tags.jq);

  dashqTags = writeShellApplication {
    name = "dashq-tags";
    runtimeInputs = [
      jq
      coreutils
    ];
    text = ''
      set -euo pipefail
      mmsg get all-tags 2>/dev/null | jq -c -f "${tagsFilter}" || echo '{"1":"empty","2":"empty","3":"empty"}'
      stdbuf -oL mmsg watch all-tags 2>/dev/null | jq --unbuffered -c -f "${tagsFilter}"
    '';
  };

  dashqSysinfo = writeShellApplication {
    name = "dashq-sysinfo";
    runtimeInputs = [
      gawk
      coreutils
    ];
    text = builtins.readFile ../scripts/sysinfo.sh;
  };

  dashqNotifyLogger = writeShellApplication {
    name = "dashq-notify-logger";
    runtimeInputs = [
      dbus
      python3
      coreutils
    ];
    text = builtins.readFile ../scripts/notify-logger.sh;
  };

  dashqNotifications = writeShellApplication {
    name = "dashq-notifications";
    runtimeInputs = [
      fnott
      jq
      coreutils
    ];
    text = builtins.readFile ../scripts/notifications.sh;
  };

  dashqClipboard = writeShellApplication {
    name = "dashq-clipboard";
    runtimeInputs = [
      cliphist
      jq
      coreutils
    ];
    text = builtins.readFile ../scripts/clipboard.sh;
  };

  dashqBrightness = writeShellApplication {
    name = "dashq-brightness";
    runtimeInputs = [
      brightnessctl
      coreutils
    ];
    text = builtins.readFile ../scripts/brightness.sh;
  };

  dashqNetwork = writeShellApplication {
    name = "dashq-network";
    runtimeInputs = [
      networkmanager
      jq
      gawk
      coreutils
    ];
    text = builtins.readFile ../scripts/network.sh;
  };

  dashqControlCenter = writeShellApplication {
    name = "dashq-controlcenter";
    runtimeInputs = [
      coreutils
      systemd
      gawk
      gnugrep
      gnused
      jq
      procps
      brightnessctl
      networkmanager
      bluez
      fnott
      wl-clipboard
    ];
    text = builtins.readFile ../scripts/controlcenter.sh;
  };

  runtimeHelpers = [
    dashqWeather
    dashqTags
    dashqSysinfo
    dashqNotifyLogger
    dashqNotifications
    dashqClipboard
    dashqBrightness
    dashqNetwork
    dashqControlCenter
    brightnessctl
    cliphist
    grim
    wl-clipboard
  ]
  ++ lib.optional (wlctl != null) wlctl;
in
stdenvNoCC.mkDerivation {
  pname = "dashq";
  version = "0.1.0";

  src = ../quickshell;

  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/quickshell/dashq $out/bin
    cp -r ./* $out/share/quickshell/dashq/

    for bin in ${lib.concatMapStringsSep " " (p: "${p}/bin/*") runtimeHelpers}; do
      ln -s "$bin" "$out/bin/"
    done

    cat > $out/bin/dashq <<EOF
    #!${stdenvNoCC.shell}
    export PATH="$out/bin:\$PATH"
    case "\''${1:-}" in
      lock)
        lock_method="lock"
        if [ "\''${2:-}" = "--force" ] || [ "\''${2:-}" = "-f" ]; then
          lock_method="forceLock"
        fi
        if ${lib.getExe quickshell} ipc -p "$out/share/quickshell/dashq" call lock "$lock_method" >/dev/null 2>&1; then
          exit 0
        fi
        exec ${lib.getExe quickshell} -p "$out/share/quickshell/dashq/lock.qml"
        ;;
      ipc|list|kill|log)
        sub="\$1"
        shift
        exec ${lib.getExe quickshell} "\$sub" -p "$out/share/quickshell/dashq" "\$@"
        ;;
      *)
        exec ${lib.getExe quickshell} -p "$out/share/quickshell/dashq" "\$@"
        ;;
    esac
    EOF
    chmod +x $out/bin/dashq

    cat > $out/bin/dashq-lock <<EOF
    #!${stdenvNoCC.shell}
    exec "$out/bin/dashq" lock "\$@"
    EOF
    chmod +x $out/bin/dashq-lock

    runHook postInstall
  '';

  meta = {
    description = "Lightweight, modular Quickshell desktop shell for Wayland";
    license = lib.licenses.mit;
    mainProgram = "dashq";
    platforms = lib.platforms.linux;
  };
}
