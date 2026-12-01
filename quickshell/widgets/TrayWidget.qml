import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray
import Quickshell.Widgets

RowLayout {
    id: widget
    property var barWindow: null
    spacing: 4

    Repeater {
        model: SystemTray.items
        delegate: Item {
            required property var modelData
            implicitWidth: 22
            implicitHeight: 22

            IconImage {
                anchors.centerIn: parent
                implicitSize: 18
                source: modelData.icon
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
