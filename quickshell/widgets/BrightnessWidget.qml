import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null
    property int brightnessPercent: 50

    implicitWidth: brightBtn.implicitWidth
    implicitHeight: brightBtn.implicitHeight

    Connections {
        target: widget.barRoot
        function onPopupOpened(name) {
            if (name === "brightness") brightProc.running = true;
        }
    }

    Process {
        id: brightProc
        command: ["dashq-brightness"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim());
                if (!isNaN(v)) {
                    widget.brightnessPercent = v;
                    AppState.saveBrightness(v);
                }
            }
        }
    }

    Timer {
        interval: 500
        running: true
        repeat: true
        onTriggered: if (!brightProc.running) brightProc.running = true
    }

    PillButton {
        id: brightBtn
        barRoot: widget.barRoot
        iconName: Icons.getBrightnessIcon(widget.brightnessPercent)
        text: widget.brightnessPercent + "%"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cSecondary.r, Theme.cSecondary.g, Theme.cSecondary.b, 0.18)
        fg: Theme.cSecondary
        onClicked: if (widget.barRoot) widget.barRoot.togglePopup("brightness")
        onWheeled: wheel => {
            if (wheel.angleDelta.y > 0) {
                Quickshell.execDetached(["brightnessctl", "set", "+5%"]);
            } else if (wheel.angleDelta.y < 0) {
                Quickshell.execDetached(["brightnessctl", "set", "5%-"]);
            }
        }
    }

    BarPopup {
        barRoot: widget.barRoot
        anchorItem: brightBtn
        popupName: "brightness"

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Brightness"
            color: Theme.cOnSurface
            font.weight: Font.Bold
            font.pixelSize: 14
        }

        Slider {
            from: 5
            to: 100
            stepSize: 5
            value: widget.brightnessPercent
            implicitWidth: 160
            onMoved: Quickshell.execDetached(["brightnessctl", "set", Math.round(value) + "%"])
        }
    }
}
