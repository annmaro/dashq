import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../Common"
import "../components"

RowLayout {
    id: widget
    property var barRoot: null
    property int cpuPercent: 0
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
        iconName: "memory"
        text: widget.cpuPercent + "%"
        bg: widget.cpuWarn ? Theme.cError : "transparent"
        hoverBg: widget.cpuWarn ? Qt.rgba(Theme.cError.r, Theme.cError.g, Theme.cError.b, 0.85) : Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
        fg: widget.cpuWarn ? Theme.cOnPrimary : Theme.cOnSurface
        fontWeight: widget.cpuWarn ? Font.Bold : Font.Medium
    }
    PillButton {
        barRoot: widget.barRoot
        iconName: "developer_board"
        text: widget.memPercent + "%"
        bg: widget.cpuWarn ? Theme.cError : "transparent"
        hoverBg: widget.cpuWarn ? Qt.rgba(Theme.cError.r, Theme.cError.g, Theme.cError.b, 0.85) : Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
        fg: widget.cpuWarn ? Theme.cOnPrimary : Theme.cOnSurface
        fontWeight: widget.cpuWarn ? Font.Bold : Font.Medium
    }
}
