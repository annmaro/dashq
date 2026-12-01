import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../Common"
import "../components"

RowLayout {
    id: widget
    property var barRoot: null
    property int cpuPercent: 0
    property int tempC: 0
    property int memPercent: 0
    readonly property bool cpuWarn: cpuPercent > 80

    spacing: 5

    Process {
        id: sysinfoProc
        command: ["dashq-sysinfo"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    var s = JSON.parse(data);
                    widget.cpuPercent = s.cpu || 0;
                    widget.tempC = s.temp || 0;
                    widget.memPercent = s.mem || 0;
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: if (!sysinfoProc.running) sysinfoProc.running = true
    }

    PillButton {
        barRoot: widget.barRoot
        text: widget.cpuPercent + "% "
        bg: widget.cpuWarn ? Theme.cError : Theme.cPrimary
        fg: widget.cpuWarn ? Theme.cSurfaceSolid : Theme.cOnPrimary
        fontWeight: widget.cpuWarn ? Font.Bold : Font.DemiBold
    }
    PillButton {
        barRoot: widget.barRoot
        text: widget.tempC + "°C "
        bg: widget.cpuWarn ? Theme.cError : Theme.cPrimary
        fg: widget.cpuWarn ? Theme.cSurfaceSolid : Theme.cOnPrimary
        fontWeight: widget.cpuWarn ? Font.Bold : Font.DemiBold
    }
    PillButton {
        barRoot: widget.barRoot
        text: widget.memPercent + "% "
        bg: widget.cpuWarn ? Theme.cError : Theme.cPrimary
        fg: widget.cpuWarn ? Theme.cSurfaceSolid : Theme.cOnPrimary
        fontWeight: widget.cpuWarn ? Font.Bold : Font.DemiBold
    }
}
