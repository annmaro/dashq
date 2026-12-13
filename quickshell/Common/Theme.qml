pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    property var matugenObj: null
    property int matugenVersion: 0

    readonly property var ov: Config.barThemeOverride
    readonly property color cSurfaceSolid: (ov && ov.surface)
        ? ov.surface
        : (matugenObj ? matugenObj.surface : "#1c1c21")
    readonly property bool isDark: (0.2126 * cSurfaceSolid.r + 0.7152 * cSurfaceSolid.g + 0.0722 * cSurfaceSolid.b) < 0.5

    readonly property color cSurface: (ov && ov.barBg)
        ? ov.barBg
        : (isDark
            ? Qt.rgba(cSurfaceSolid.r * 0.35, cSurfaceSolid.g * 0.35, cSurfaceSolid.b * 0.35, Config.barOpacity)
            : Qt.rgba(cSurfaceSolid.r, cSurfaceSolid.g, cSurfaceSolid.b, Config.barOpacity))

    readonly property color cSurfaceContainer: (ov && ov.surfaceContainer)
        ? ov.surfaceContainer
        : (matugenObj
            ? (matugenObj.background ? matugenObj.background : Qt.rgba(matugenObj.surface.r, matugenObj.surface.g, matugenObj.surface.b, 0.78))
            : Qt.rgba(0.11, 0.11, 0.13, 0.78))
    readonly property color cSurfaceLow: (ov && ov.surfaceLow)
        ? ov.surfaceLow
        : (matugenObj && matugenObj.surfaceContainerLow
            ? Qt.rgba(matugenObj.surfaceContainerLow.r, matugenObj.surfaceContainerLow.g, matugenObj.surfaceContainerLow.b, 0.65)
            : Qt.rgba(0.12, 0.12, 0.14, 0.65))
    readonly property color cSurfaceHigh: matugenObj && matugenObj.surfaceContainerHigh
        ? Qt.rgba(matugenObj.surfaceContainerHigh.r, matugenObj.surfaceContainerHigh.g, matugenObj.surfaceContainerHigh.b, 0.78)
        : Qt.rgba(0.17, 0.17, 0.20, 0.78)
    readonly property color cSurfaceHighest: matugenObj && matugenObj.surfaceContainerHighest
        ? Qt.rgba(matugenObj.surfaceContainerHighest.r, matugenObj.surfaceContainerHighest.g, matugenObj.surfaceContainerHighest.b, 0.86)
        : Qt.rgba(0.21, 0.21, 0.25, 0.86)

    readonly property color cPrimary: (ov && ov.primary)
        ? ov.primary
        : (matugenObj ? matugenObj.primary : "#d8a657")
    readonly property color cOnPrimary: (ov && ov.onPrimary)
        ? ov.onPrimary
        : (matugenObj && matugenObj.onPrimary ? matugenObj.onPrimary : (matugenObj && matugenObj.on_primary ? matugenObj.on_primary : "#1c1c21"))
    readonly property color cSecondary: matugenObj ? matugenObj.secondary : "#a9b665"
    readonly property color cTertiary: (matugenObj && matugenObj.tertiary) ? matugenObj.tertiary : cSecondary
    readonly property color cError: matugenObj ? matugenObj.error : "#ea6962"
    readonly property color cOutline: (ov && ov.outline)
        ? ov.outline
        : (matugenObj ? matugenObj.outline : "#665c54")
    readonly property color cOutlineVariant: (matugenObj && matugenObj.outlineVariant) ? matugenObj.outlineVariant : Qt.rgba(cOutline.r, cOutline.g, cOutline.b, 0.35)
    readonly property color cOnSurface: (ov && ov.onSurface)
        ? ov.onSurface
        : (matugenObj && matugenObj.onSurface ? matugenObj.onSurface : (matugenObj && matugenObj.on_surface ? matugenObj.on_surface : "#ffffff"))
    readonly property color cOnSurfaceVar: (matugenObj && matugenObj.onSurfaceVariant)
        ? matugenObj.onSurfaceVariant
        : (matugenObj && matugenObj.on_surface_variant ? matugenObj.on_surface_variant : "#b0aeb8")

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
