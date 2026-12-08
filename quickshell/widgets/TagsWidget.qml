import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../Common"

Item {
    id: widget
    property var barRoot: null
    property var tagStates: ({})
    property var tagIds: []

    readonly property string compositor: {
        if (Quickshell.env("NIRI_SOCKET")) return "niri";
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) return "hyprland";
        if (Quickshell.env("SWAYSOCK")) return "sway";
        var d = (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase();
        if (d.indexOf("niri") !== -1) return "niri";
        if (d.indexOf("hypr") !== -1) return "hyprland";
        if (d.indexOf("sway") !== -1) return "sway";
        return "mango";
    }

    function switchTag(id) {
        if (compositor === "niri") {
            Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(id)]);
        } else if (compositor === "hyprland") {
            Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(id)]);
        } else if (compositor === "sway") {
            Quickshell.execDetached(["swaymsg", "workspace", "number", String(id)]);
        } else {
            Quickshell.execDetached(["mmsg", "dispatch", "view," + id]);
        }
    }

    function stepTag(delta) {
        if (compositor === "niri") {
            Quickshell.execDetached(["niri", "msg", "action", delta < 0 ? "focus-workspace-up" : "focus-workspace-down"]);
        } else if (compositor === "hyprland") {
            Quickshell.execDetached(["hyprctl", "dispatch", "workspace", delta < 0 ? "r-1" : "r+1"]);
        } else if (compositor === "sway") {
            Quickshell.execDetached(["swaymsg", "workspace", delta < 0 ? "prev" : "next"]);
        } else {
            Quickshell.execDetached(["mmsg", "dispatch", delta < 0 ? "viewtoleft,0" : "viewtoright,0"]);
        }
    }

    visible: tagIds.length > 0
    implicitWidth: visible ? tagsRow.implicitWidth : 0
    implicitHeight: visible ? tagsRow.implicitHeight : 0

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
                widget.stepTag(-1);
            } else if (wheel.angleDelta.y < 0) {
                widget.stepTag(1);
            }
        }
    }

    RowLayout {
        id: tagsRow
        spacing: 6

        Repeater {
            model: widget.tagIds
            delegate: Rectangle {
                required property int modelData
                readonly property string st: widget.tagStates[String(modelData)] || "empty"
                readonly property bool isActive: st === "active"
                readonly property bool isOccupied: st === "occupied"
                readonly property bool isUrgent: st === "urgent"

                radius: height / 2
                implicitHeight: 12
                implicitWidth: isActive ? 30 : (isOccupied ? 18 : 12)
                Behavior on implicitWidth {
                    SpringAnimation {
                        spring: 4.5
                        damping: 0.30
                        epsilon: 0.5
                    }
                }
                Behavior on color {
                    ColorAnimation { duration: 140 }
                }
                color: tagMa.containsMouse
                    ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.70)
                    : isActive ? Theme.cPrimary
                    : isUrgent ? Theme.cError
                    : isOccupied ? Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.42)
                    : Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.18)

                MouseArea {
                    id: tagMa
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: widget.switchTag(modelData)
                }
            }
        }
    }
}
