import QtQuick
import QtQuick.Layouts
import Quickshell
import "../Common"

PopupWindow {
    id: pop
    property var barRoot: null
    property Item anchorItem: null
    property string popupName: ""
    property int islandRadius: 18
    default property alias content: popCol.data

    readonly property bool isOpen: barRoot
        ? (barRoot.activePopup === popupName || barRoot.hoverPopup === popupName)
        : false

    visible: isOpen || popFrame.opacity > 0.01
    color: "transparent"
    implicitWidth: popFrame.implicitWidth + 20
    implicitHeight: popFrame.implicitHeight + 28

    anchor {
        item: anchorItem
        edges: Edges.Bottom
        gravity: Edges.Bottom
    }

    Rectangle {
        id: popFrame
        anchors.horizontalCenter: parent.horizontalCenter
        y: pop.isOpen ? 8 : -4
        opacity: pop.isOpen ? 1.0 : 0.0
        scale: pop.isOpen ? 1.0 : 0.88
        transformOrigin: Item.Top

        Behavior on y {
            SpringAnimation {
                spring: 4.0
                damping: 0.26
                epsilon: 0.25
            }
        }
        Behavior on scale {
            SpringAnimation {
                spring: 4.0
                damping: 0.26
                epsilon: 0.005
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        color: Theme.cSurfaceContainer
        border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)
        border.width: 1
        radius: pop.islandRadius
        implicitWidth: popCol.implicitWidth + 36
        implicitHeight: popCol.implicitHeight + 32

        HoverHandler {
            onHoveredChanged: {
                if (!pop.barRoot) return;
                if (hovered) {
                    if (pop.barRoot.hoverPopup === pop.popupName) {
                        pop.barRoot.openHoverPopup(pop.popupName);
                    }
                } else {
                    if (pop.barRoot.hoverPopup === pop.popupName) {
                        pop.barRoot.scheduleCloseHover(pop.popupName);
                    }
                }
            }
        }

        ColumnLayout {
            id: popCol
            anchors.centerIn: parent
            spacing: 10
        }
    }
}
