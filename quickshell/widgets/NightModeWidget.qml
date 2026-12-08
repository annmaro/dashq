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
        text: widget.active ? "󰖔" : "󰖙"
        fontFamily: "JetBrainsMono Nerd Font"
        fontSize: 16
        bg: widget.active ? Theme.cPrimary : Theme.cSurfaceLow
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
