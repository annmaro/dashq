import QtQuick
import Quickshell
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null
    property bool active: false

    implicitWidth: btn.implicitWidth
    implicitHeight: btn.implicitHeight

    Process {
        id: probe
        command: ["pgrep", "-x", "wlsunset"]
        running: true
        onExited: (code, _status) => {
            widget.active = (code === 0);
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        onTriggered: probe.running = true
    }

    PillButton {
        id: btn
        barRoot: widget.barRoot
        iconName: widget.active ? "dark_mode" : "light_mode"
        iconFill: widget.active ? 1 : 0
        bg: widget.active ? Theme.cPrimary : "transparent"
        hoverBg: widget.active ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.85) : Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
        fg: widget.active ? Theme.cOnPrimary : Theme.cOnSurface
        onClicked: {
            Quickshell.execDetached(["toggle-night-mode"]);
            recheckTimer.restart();
        }
    }

    Timer {
        id: recheckTimer
        interval: 250
        repeat: false
        onTriggered: probe.running = true
    }
}
