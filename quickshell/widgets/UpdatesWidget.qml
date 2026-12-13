import QtQuick
import Quickshell
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null
    property int updateCount: 0

    implicitWidth: btn.implicitWidth
    implicitHeight: btn.implicitHeight

    Process {
        id: checkProc
        command: ["sh", "-c", "(command -v checkupdates >/dev/null 2>&1 && checkupdates || pacman -Qu 2>/dev/null) | wc -l"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var n = parseInt(data.trim(), 10);
                if (!isNaN(n)) widget.updateCount = n;
            }
        }
    }

    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: checkProc.running = true
    }

    PillButton {
        id: btn
        barRoot: widget.barRoot
        iconName: widget.updateCount > 0 ? "system_update_alt" : "inventory_2"
        text: widget.updateCount > 0 ? String(widget.updateCount) : ""
        bg: widget.updateCount > 0 ? Theme.cSecondary : "transparent"
        hoverBg: widget.updateCount > 0 ? Qt.rgba(Theme.cSecondary.r, Theme.cSecondary.g, Theme.cSecondary.b, 0.85) : Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
        fg: widget.updateCount > 0 ? Theme.cOnPrimary : Theme.cOnSurface
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                checkProc.running = true;
            } else {
                Quickshell.execDetached(["footclient", "-e", "sh", "-c", "paru -Syu; printf 'Press Enter to close...'; read -r _"]);
            }
        }
    }
}
