import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../Common"

Item {
    id: widget
    property var barRoot: null
    property var tagStates: ({ "1": "empty", "2": "empty", "3": "empty" })
    property var tagIds: [1, 2, 3]

    implicitWidth: tagsRow.implicitWidth
    implicitHeight: tagsRow.implicitHeight

    Process {
        command: ["dashq-tags"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    var parsed = JSON.parse(data);
                    widget.tagStates = parsed;
                    var ids = Object.keys(parsed)
                        .map(function(k) { return parseInt(k, 10); })
                        .filter(function(n) { return !isNaN(n); })
                        .sort(function(a, b) { return a - b; });
                    if (JSON.stringify(ids) !== JSON.stringify(widget.tagIds)) {
                        widget.tagIds = ids;
                    }
                } catch (e) {}
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                Quickshell.execDetached(["mmsg", "dispatch", "viewtoleft,0"]);
            } else if (wheel.angleDelta.y < 0) {
                Quickshell.execDetached(["mmsg", "dispatch", "viewtoright,0"]);
            }
        }
    }

    RowLayout {
        id: tagsRow
        spacing: 3

        Repeater {
            model: widget.tagIds
            delegate: Rectangle {
                required property int modelData
                readonly property string st: widget.tagStates[String(modelData)] || "empty"
                readonly property bool isActive: st === "active"
                readonly property bool isOccupied: st === "occupied"
                readonly property bool isUrgent: st === "urgent"

                radius: 0
                implicitHeight: 28
                implicitWidth: Math.max(28, tagLbl.implicitWidth + 16)
                Behavior on implicitWidth {
                    SpringAnimation {
                        spring: 4.2
                        damping: 0.30
                        epsilon: 0.5
                    }
                }
                Behavior on color {
                    ColorAnimation { duration: 140 }
                }
                color: tagMa.containsMouse
                    ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.25)
                    : isActive ? Theme.cPrimary
                    : isUrgent ? Theme.cError
                    : isOccupied ? Qt.rgba(Theme.cSecondary.r, Theme.cSecondary.g, Theme.cSecondary.b, 0.28)
                    : "transparent"

                Rectangle {
                    visible: isActive
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 2
                    color: "#000000"
                }

                Text {
                    id: tagLbl
                    anchors.centerIn: parent
                    text: isUrgent ? ("! " + modelData) : String(modelData)
                    font.family: "DejaVu Sans"
                    font.pixelSize: 15
                    font.weight: (isActive || isUrgent) ? Font.Bold : Font.Normal
                    color: isActive ? "#000000" : isUrgent ? Theme.cSurfaceSolid : Theme.cOnSurface
                }

                MouseArea {
                    id: tagMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Quickshell.execDetached(["mmsg", "dispatch", "view," + modelData])
                }
            }
        }
    }
}
