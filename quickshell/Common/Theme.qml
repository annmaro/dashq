pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    property var matugenObj: null
    property int matugenVersion: 0

    readonly property color cSurface: Qt.rgba(0, 0, 0, Config.barOpacity)
    readonly property color cSurfaceSolid: matugenObj ? matugenObj.surface : "#1c1c21"
    readonly property color cSurfaceContainer: matugenObj
        ? (matugenObj.background ? matugenObj.background : Qt.rgba(matugenObj.surface.r, matugenObj.surface.g, matugenObj.surface.b, 0.70))
        : Qt.rgba(0.11, 0.11, 0.13, 0.70)
    readonly property color cSurfaceLow: matugenObj && matugenObj.surfaceContainerLow
        ? Qt.rgba(matugenObj.surfaceContainerLow.r, matugenObj.surfaceContainerLow.g, matugenObj.surfaceContainerLow.b, 0.55)
        : Qt.rgba(0.12, 0.12, 0.14, 0.55)
    readonly property color cSurfaceHigh: matugenObj && matugenObj.surfaceContainerHigh
        ? Qt.rgba(matugenObj.surfaceContainerHigh.r, matugenObj.surfaceContainerHigh.g, matugenObj.surfaceContainerHigh.b, 0.70)
        : Qt.rgba(0.17, 0.17, 0.20, 0.70)
    readonly property color cSurfaceHighest: matugenObj && matugenObj.surfaceContainerHighest
        ? Qt.rgba(matugenObj.surfaceContainerHighest.r, matugenObj.surfaceContainerHighest.g, matugenObj.surfaceContainerHighest.b, 0.80)
        : Qt.rgba(0.21, 0.21, 0.25, 0.80)
    readonly property color cPrimary: matugenObj ? matugenObj.primary : "#d8a657"
    readonly property color cOnPrimary: matugenObj ? matugenObj.onPrimary : "#1c1c21"
    readonly property color cSecondary: matugenObj ? matugenObj.secondary : "#a9b665"
    readonly property color cError: matugenObj ? matugenObj.error : "#ea6962"
    readonly property color cOutline: matugenObj ? matugenObj.outline : "#665c54"
    readonly property color cOnSurface: "#ffffff"
    readonly property color cOnSurfaceVar: (matugenObj && matugenObj.onSurfaceVariant) ? matugenObj.onSurfaceVariant : "#b0aeb8"

    function loadMatugenColors() {
        var path = Config.matugenPath;
        if (!path || path === "") return;
        matugenVersion += 1;
        var comp = Qt.createComponent("file://" + path + "?v=" + matugenVersion, Component.PreferSynchronous);
        if (comp.status === Component.Ready) {
            var obj = comp.createObject(theme);
            if (obj) {
                if (theme.matugenObj) theme.matugenObj.destroy();
                theme.matugenObj = obj;
            }
        }
    }

    Component.onCompleted: loadMatugenColors()

    Timer {
        id: matugenReloadTimer
        interval: 50
        repeat: false
        onTriggered: theme.loadMatugenColors()
    }

    FileView {
        path: Config.matugenPath
        watchChanges: true
        onFileChanged: matugenReloadTimer.restart()
    }
}
