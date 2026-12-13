{
  config,
  lib,
  dashqPkgs,
  ...
}:

let
  inherit (lib) mkEnableOption mkOption types;

  widgetType = types.submodule {
    options = {
      source = mkOption {
        type = types.str;
        description = "Relative QML path under quickshell/ for this widget.";
      };
      order = mkOption {
        type = types.int;
        default = 50;
        description = "Sort order within the bar section (smaller appears first).";
      };
    };
  };

  controlCenterCardType = types.submodule {
    options = {
      id = mkOption {
        type = types.str;
        description = "Control Center card identifier (e.g. wifi, bluetooth, dnd, night_mode, audio_out, audio_in, vpn, disk, power_profile).";
      };
      spanW = mkOption {
        type = types.int;
        default = 2;
        description = "Column span (1 to 4).";
      };
      spanH = mkOption {
        type = types.int;
        default = 1;
        description = "Row span (1 to 2).";
      };
    };
  };
in
{
  options.programs.dashq = {
    enable = mkEnableOption "dashq Quickshell desktop shell";

    package = mkOption {
      type = types.package;
      default = dashqPkgs.dashq;
      defaultText = lib.literalExpression "dashqPkgs.dashq";
      description = "The dashq package to use.";
    };

    systemd = {
      enable = mkEnableOption "dashq systemd user service";
      target = mkOption {
        type = types.str;
        default = config.wayland.systemd.target;
        defaultText = lib.literalExpression "config.wayland.systemd.target";
        description = "Systemd target to bind to.";
      };
    };

    bar = {
      preset = mkOption {
        type = types.str;
        default = "default";
        description = "Bar layout preset name (e.g. default, hyde-classic, hyde-02-sysinfo, hyde-03-split, hyde-07-media, hyde-dock, hyde-12-mpris, hyde-15-cava, hyde-minimal, hyde-bottom, khing-leaf, macos-menu, or a custom preset under ~/.config/dashq/layouts/).";
      };

      opacity = mkOption {
        type = types.float;
        default = 0.78;
        description = "Background opacity (0.0 to 1.0) of the dashq bar.";
      };

      widgets = {
        start = mkOption {
          type = types.listOf widgetType;
          default = [
            { source = "widgets/LauncherWidget.qml"; order = 10; }
            { source = "widgets/TagsWidget.qml"; order = 20; }
            { source = "widgets/FocusedWidget.qml"; order = 30; }
          ];
          description = "Widgets rendered in the start (left) section of the bar.";
        };

        center = mkOption {
          type = types.listOf widgetType;
          default = [
            { source = "widgets/ClockWidget.qml"; order = 10; }
            { source = "widgets/MusicWidget.qml"; order = 20; }
          ];
          description = "Widgets rendered in the center section of the bar.";
        };

        end = mkOption {
          type = types.listOf widgetType;
          default = [
            { source = "widgets/BatteryWidget.qml"; order = 10; }
            { source = "widgets/WeatherWidget.qml"; order = 20; }
            { source = "widgets/SysinfoWidget.qml"; order = 30; }
            { source = "widgets/ClipboardWidget.qml"; order = 40; }
            { source = "widgets/BrightnessWidget.qml"; order = 50; }
            { source = "widgets/NetworkWidget.qml"; order = 55; }
            { source = "widgets/VolumeWidget.qml"; order = 60; }
            { source = "widgets/TrayWidget.qml"; order = 70; }
            { source = "widgets/NotificationsWidget.qml"; order = 80; }
            { source = "widgets/ControlCenterWidget.qml"; order = 90; }
          ];
          description = "Widgets rendered in the end (right) section of the bar.";
        };
      };
    };

    weather = {
      hideCity = mkOption {
        type = types.bool;
        default = true;
        description = "Hide the city/location name and show only the country in the weather popup.";
      };
    };

    matugenPath = mkOption {
      type = types.str;
      default = "${config.xdg.configHome}/quickshell/MatugenColors.qml";
      defaultText = lib.literalExpression ''"''${config.xdg.configHome}/quickshell/MatugenColors.qml"'';
      description = "Path to the MatugenColors.qml file watched for live theme updates.";
    };

    controlCenter = {
      layout = mkOption {
        type = types.listOf controlCenterCardType;
        default = [
          { id = "wifi"; spanW = 2; spanH = 1; }
          { id = "audio_out"; spanW = 2; spanH = 1; }
          { id = "bluetooth"; spanW = 2; spanH = 1; }
          { id = "audio_in"; spanW = 2; spanH = 1; }
          { id = "dnd"; spanW = 2; spanH = 1; }
          { id = "nightmode"; spanW = 2; spanH = 1; }
          { id = "vpn"; spanW = 2; spanH = 1; }
          { id = "disk"; spanW = 2; spanH = 1; }
        ];
        description = ''
          Declarative layout for Control Center cards. Use the JSON button in the
          Control Center footer to export the current order and sizes as JSON and
          paste them here.
        '';
      };
    };

    lock = {
      pamConfig = mkOption {
        type = types.str;
        default = "login";
        description = "PAM service name under /etc/pam.d/ used to authenticate the lockscreen.";
      };

      backgroundMode = mkOption {
        type = types.enum [
          "screenshot"
          "image"
          "solid"
        ];
        default = "screenshot";
        description = "Lockscreen background source: blurred screen capture, custom image, or Matugen solid surface.";
      };

      backgroundPath = mkOption {
        type = types.str;
        default = "";
        description = "Path to a custom lockscreen background image (used when backgroundMode is \"image\" or as fallback).";
      };

      blurStrength = mkOption {
        type = types.float;
        default = 0.85;
        description = "Background blur strength (0.0 to 1.0).";
      };

      showSeconds = mkOption {
        type = types.bool;
        default = false;
        description = "Whether to display seconds in the lockscreen clock.";
      };

      inhibitOnFullscreenMedia = mkOption {
        type = types.bool;
        default = true;
        description = "Skip automatic dashq lock and inhibit Wayland idle while a video player or browser is playing media in fullscreen.";
      };
    };
  };
}
