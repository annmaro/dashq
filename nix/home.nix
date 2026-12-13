{
  config,
  lib,
  pkgs,
  ...
}@args:

let
  cfg = config.programs.dashq;
  jsonFormat = pkgs.formats.json { };

  sortWidgets = list: map (w: w.source) (lib.sort (a: b: a.order < b.order) list);

  dashqConfig = {
    bar = {
      preset = cfg.bar.preset;
      opacity = cfg.bar.opacity;
      widgets = {
        start = sortWidgets cfg.bar.widgets.start;
        center = sortWidgets cfg.bar.widgets.center;
        end = sortWidgets cfg.bar.widgets.end;
      };
    };
    weather = {
      hideCity = cfg.weather.hideCity;
    };
    matugenPath = cfg.matugenPath;
    controlCenter = {
      layout = map (c: {
        inherit (c) id spanW spanH;
      }) cfg.controlCenter.layout;
    };
    lock = {
      inherit (cfg.lock)
        pamConfig
        backgroundMode
        backgroundPath
        blurStrength
        showSeconds
        inhibitOnFullscreenMedia
        ;
    };
  };
in
{
  imports = [
    (import ./options.nix args)
  ];

  config = lib.mkIf cfg.enable {
    home.packages = [
      cfg.package
    ];

    xdg.configFile."dashq/config.json".source = jsonFormat.generate "dashq-config.json" dashqConfig;

    systemd.user.services.dashq = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "dashq (Quickshell top island status bar)";
        PartOf = [ cfg.systemd.target ];
        After = [ cfg.systemd.target ];
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };
      Service = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install = {
        WantedBy = [ cfg.systemd.target ];
      };
    };

    systemd.user.services.dashq-notify-logger = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "dashq session notification logger for fnott";
        PartOf = [ cfg.systemd.target ];
        After = [
          cfg.systemd.target
          "fnott.service"
        ];
        ConditionEnvironment = "DBUS_SESSION_BUS_ADDRESS";
      };
      Service = {
        ExecStart = "${cfg.package}/bin/dashq-notify-logger";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install = {
        WantedBy = [ cfg.systemd.target ];
      };
    };
  };
}
