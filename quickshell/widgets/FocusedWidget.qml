import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

Item {
    id: widget
    implicitWidth: 28
    implicitHeight: 28
    visible: ToplevelManager.activeToplevel !== null

    readonly property var appIdAliases: ({
        "footclient": "foot"
    })

    IconImage {
        anchors.centerIn: parent
        implicitSize: 22
        source: {
            var tl = ToplevelManager.activeToplevel;
            if (!tl || !tl.appId) return "";
            var _appsCount = DesktopEntries.applications.values.length;
            var entry = DesktopEntries.heuristicLookup(tl.appId);
            if (entry && entry.icon) {
                var entryPath = Quickshell.iconPath(entry.icon, true);
                if (entryPath !== "") return entryPath;
            }
            var mapped = widget.appIdAliases[tl.appId] || tl.appId;
            return Quickshell.iconPath(mapped, true);
        }
    }
}
