import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Services.Pipewire
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null

    implicitWidth: volBtn.implicitWidth
    implicitHeight: volBtn.implicitHeight

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    PillButton {
        id: volBtn
        barRoot: widget.barRoot
        readonly property var sink: Pipewire.defaultAudioSink
        readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
        readonly property real volNorm: sink && sink.audio ? sink.audio.volume : 0
        readonly property int volPct: Math.round(volNorm * 100)
        iconName: Icons.getVolumeIcon(volNorm, muted)
        text: volPct + "%"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cSecondary.r, Theme.cSecondary.g, Theme.cSecondary.b, 0.18)
        fg: Theme.cSecondary
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton && sink && sink.audio) {
                sink.audio.muted = !sink.audio.muted;
            } else if (widget.barRoot) {
                widget.barRoot.togglePopup("volume");
            }
        }
        onWheeled: wheel => {
            if (!sink || !sink.audio) return;
            var delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + delta));
        }
    }

    BarPopup {
        barRoot: widget.barRoot
        anchorItem: volBtn
        popupName: "volume"

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Volume"
            color: Theme.cOnSurface
            font.weight: Font.Bold
            font.pixelSize: 14
        }

        Slider {
            from: 0
            to: 100
            stepSize: 5
            value: volBtn.volPct
            implicitWidth: 160
            onMoved: {
                if (volBtn.sink && volBtn.sink.audio) {
                    volBtn.sink.audio.volume = value / 100.0;
                }
            }
        }
    }
}
