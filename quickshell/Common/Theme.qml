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
        ? Qt.rgba(matugenObj.surfaceContainer.r, matugenObj.surfaceContainer.g, matugenObj.surfaceContainer.b, 0.92)
        : Qt.rgba(0.15, 0.15, 0.18, 0.92)
    readonly property color cSurfaceLow: (matugenObj && matugenObj.surfaceContainerLow) ? matugenObj.surfaceContainerLow : "#1e1e24"
    readonly property color cSurfaceHigh: (matugenObj && matugenObj.surfaceContainerHigh) ? matugenObj.surfaceContainerHigh : "#2b2b34"
    readonly property color cSurfaceHighest: (matugenObj && matugenObj.surfaceContainerHighest) ? matugenObj.surfaceContainerHighest : "#353540"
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
