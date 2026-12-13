import QtQuick
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../Common"

Row {
    id: widget
    property var barWindow: null
    spacing: 0
    visible: implicitWidth > 0

    Repeater {
        model: SystemTray.items
        delegate: Item {
            required property var modelData
            readonly property bool itemActive: modelData !== null && modelData.status !== Status.Passive
            visible: itemActive
            width: itemActive ? 24 : 0
            height: 24

            IconImage {
                id: iconImg
                anchors.centerIn: parent
                implicitSize: 18
                source: modelData.icon
            }

            Text {
                anchors.centerIn: parent
                visible: iconImg.status !== Image.Ready && iconImg.status !== Image.Loading
                text: {
                    const label = modelData.id || modelData.title || "?";
                    return label.charAt(0).toUpperCase();
                }
                color: Theme.cOnSurface
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                font.weight: Font.Medium
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton) {
                        modelData.activate();
                    } else if (mouse.button === Qt.RightButton && widget.barWindow) {
                        var pos = parent.mapToItem(widget.barWindow.contentItem, 0, 0);
                        modelData.display(widget.barWindow, pos.x, pos.y);
                    }
                }
            }
        }
    }
}
