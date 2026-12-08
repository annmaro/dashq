import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../Common"

Item {
    id: widget
    property var barRoot: null

    readonly property var windowsList: {
        var vals = ToplevelManager.toplevels.values;
        return vals ? vals : [];
    }

    visible: windowsList.length > 0
    implicitWidth: visible ? row.implicitWidth : 0
    implicitHeight: 28

    RowLayout {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: widget.windowsList
            delegate: Rectangle {
                required property var modelData
                readonly property bool isActive: ToplevelManager.activeToplevel === modelData

                implicitWidth: 28
                implicitHeight: 26
                radius: Config.barButtonRadius > 0 ? Config.barButtonRadius : 6
                color: isActive
                    ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.28)
                    : (ma.containsMouse ? Theme.cSurfaceHigh : "transparent")
                border.width: isActive ? 1 : 0
                border.color: Theme.cPrimary

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: {
                        var id = modelData.appId || "";
                        var _apps = DesktopEntries.applications.values.length;
                        var entry = DesktopEntries.heuristicLookup(id);
                        if (entry && entry.icon) {
                            var ep = Quickshell.iconPath(entry.icon, true);
                            if (ep !== "") return ep;
                        }
                        return Quickshell.iconPath(id === "footclient" ? "foot" : id, true);
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton) {
                            modelData.close();
                        } else {
                            modelData.activate();
                        }
                    }
                }
            }
        }
    }
}
