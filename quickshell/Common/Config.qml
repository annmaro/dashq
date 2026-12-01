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

    function applyText(rawText) {
        if (!rawText || rawText.trim() === "") return;
        try {
            var data = JSON.parse(rawText);
            if (data.bar) {
                if (typeof data.bar.opacity === "number") barOpacity = data.bar.opacity;
                if (data.bar.widgets) {
                    if (Array.isArray(data.bar.widgets.start)) startWidgets = data.bar.widgets.start;
                    if (Array.isArray(data.bar.widgets.center)) centerWidgets = data.bar.widgets.center;
                    if (Array.isArray(data.bar.widgets.end)) endWidgets = data.bar.widgets.end;
                }
            }
            if (data.weather && typeof data.weather.hideCity === "boolean") {
                weatherHideCity = data.weather.hideCity;
            }
            if (typeof data.matugenPath === "string" && data.matugenPath !== "") {
                matugenPath = data.matugenPath;
            }
            if (data.controlCenter && Array.isArray(data.controlCenter.layout) && data.controlCenter.layout.length > 0) {
                controlCenterLayout = data.controlCenter.layout;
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
