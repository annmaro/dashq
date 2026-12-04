pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: config

    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/dashq"
    readonly property string configPath: configDir + "/config.json"

    property real barOpacity: 0.78
    property var startWidgets: [
        "widgets/LauncherWidget.qml",
        "widgets/TagsWidget.qml",
        "widgets/FocusedWidget.qml"
    ]
    property var centerWidgets: [
        "widgets/ClockWidget.qml",
        "widgets/MusicWidget.qml"
    ]
    property var endWidgets: [
        "widgets/BatteryWidget.qml",
        "widgets/WeatherWidget.qml",
        "widgets/SysinfoWidget.qml",
        "widgets/ClipboardWidget.qml",
        "widgets/BrightnessWidget.qml",
        "widgets/NetworkWidget.qml",
        "widgets/VolumeWidget.qml",
        "widgets/TrayWidget.qml",
        "widgets/NotificationsWidget.qml",
        "widgets/ControlCenterWidget.qml"
    ]
    property bool weatherHideCity: true
    property string matugenPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/MatugenColors.qml"
    property var controlCenterLayout: [
        { id: "wifi", spanW: 2, spanH: 1 },
        { id: "audio_out", spanW: 2, spanH: 1 },
        { id: "bluetooth", spanW: 2, spanH: 1 },
        { id: "audio_in", spanW: 2, spanH: 1 },
        { id: "dnd", spanW: 2, spanH: 1 },
        { id: "nightmode", spanW: 2, spanH: 1 },
        { id: "vpn", spanW: 2, spanH: 1 },
        { id: "disk", spanW: 2, spanH: 1 }
    ]
    property string lockPamConfig: "login"
    property string lockBackgroundMode: "screenshot"
    property string lockBackgroundPath: ""
    property real lockBlurStrength: 0.85
    property bool lockShowSeconds: false

    function expandHome(path) {
        if (typeof path !== "string") return "";
        if (path === "~") return Quickshell.env("HOME") || "";
        if (path.indexOf("~/") === 0) {
            return (Quickshell.env("HOME") || "") + path.slice(1);
        }
        return path;
    }

    function normalizeWidgets(list) {
        if (!Array.isArray(list)) return null;
        var hasObjects = list.some(function(item) {
            return item && typeof item === "object" && typeof item.source === "string";
        });
        if (!hasObjects) {
            return list.filter(function(item) { return typeof item === "string" && item !== ""; });
        }
        return list
            .filter(function(item) { return item && typeof item.source === "string" && item.source !== ""; })
            .slice()
            .sort(function(a, b) {
                var oa = typeof a.order === "number" ? a.order : 50;
                var ob = typeof b.order === "number" ? b.order : 50;
                return oa - ob;
            })
            .map(function(item) { return item.source; });
    }

    function applyText(rawText) {
        if (!rawText || rawText.trim() === "") return;
        try {
            var data = JSON.parse(rawText);
            if (data.bar) {
                if (typeof data.bar.opacity === "number") barOpacity = data.bar.opacity;
                if (data.bar.widgets) {
                    var s = normalizeWidgets(data.bar.widgets.start);
                    var c = normalizeWidgets(data.bar.widgets.center);
                    var e = normalizeWidgets(data.bar.widgets.end);
                    if (s) startWidgets = s;
                    if (c) centerWidgets = c;
                    if (e) endWidgets = e;
                }
            }
            if (data.weather && typeof data.weather.hideCity === "boolean") {
                weatherHideCity = data.weather.hideCity;
            }
            if (typeof data.matugenPath === "string" && data.matugenPath !== "") {
                matugenPath = expandHome(data.matugenPath);
            }
            if (data.controlCenter && Array.isArray(data.controlCenter.layout) && data.controlCenter.layout.length > 0) {
                controlCenterLayout = data.controlCenter.layout;
            }
            if (data.lock) {
                if (typeof data.lock.pamConfig === "string" && data.lock.pamConfig !== "") {
                    lockPamConfig = data.lock.pamConfig;
                }
                if (typeof data.lock.backgroundMode === "string" && data.lock.backgroundMode !== "") {
                    lockBackgroundMode = data.lock.backgroundMode;
                }
                if (typeof data.lock.backgroundPath === "string") {
                    lockBackgroundPath = expandHome(data.lock.backgroundPath);
                }
                if (typeof data.lock.blurStrength === "number") {
                    lockBlurStrength = Math.max(0.0, Math.min(1.0, data.lock.blurStrength));
                }
                if (typeof data.lock.showSeconds === "boolean") {
                    lockShowSeconds = data.lock.showSeconds;
                }
            }
        } catch (e) {}
    }

    FileView {
        id: configView
        path: config.configPath
        watchChanges: true
        onLoaded: config.applyText(configView.text())
        onFileChanged: reload()
    }
}
