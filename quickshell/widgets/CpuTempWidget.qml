import QtQuick
import Quickshell.Io
import "../Common"
import "../components"

PillButton {
    id: widget
    property var barRoot: null
    property int tempC: 0
    readonly property bool tempWarn: tempC > 80

    text: widget.tempC + "°C "
    bg: widget.tempWarn ? Theme.cError : "transparent"
    hoverBg: widget.tempWarn ? Qt.rgba(Theme.cError.r, Theme.cError.g, Theme.cError.b, 0.85) : Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
    fg: widget.tempWarn ? Theme.cOnPrimary : Theme.cOnSurface
    fontWeight: widget.tempWarn ? Font.Bold : Font.Medium

    Process {
        id: tempProc
        command: ["dashq-sysinfo"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    var s = JSON.parse(data);
                    widget.tempC = s.temp || 0;
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: if (!tempProc.running) tempProc.running = true
    }
}
