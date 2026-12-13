import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null
    property var clipboardItems: []

    implicitWidth: clipBtn.implicitWidth
    implicitHeight: clipBtn.implicitHeight

    Connections {
        target: widget.barRoot
        function onPopupOpened(name) {
            if (name === "clipboard") clipProc.running = true;
        }
    }

    Process {
        id: clipProc
        command: ["dashq-clipboard"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    widget.clipboardItems = JSON.parse(data);
                } catch (e) {
                    widget.clipboardItems = [];
                }
            }
        }
    }

    PillButton {
        id: clipBtn
        barRoot: widget.barRoot
        iconName: "content_paste"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
        fg: Theme.cOnSurface
        onClicked: if (widget.barRoot) widget.barRoot.togglePopup("clipboard")
    }

    BarPopup {
        barRoot: widget.barRoot
        anchorItem: clipBtn
        popupName: "clipboard"

        Text {
            visible: widget.clipboardItems.length === 0
            text: "Clipboard empty"
            color: Theme.cOnSurface
            font.pixelSize: 13
        }

        Repeater {
            model: widget.clipboardItems
            delegate: PillButton {
                required property var modelData
                barRoot: widget.barRoot
                Layout.fillWidth: true
                text: modelData.label
                bg: "transparent"
                fg: Theme.cOnSurface
                fontSize: 13
                fontWeight: Font.Normal
                onClicked: {
                    Quickshell.execDetached(["sh", "-c", "cliphist decode '" + modelData.id + "' | wl-copy"]);
                    if (widget.barRoot) widget.barRoot.activePopup = "";
                }
            }
        }
    }
}
