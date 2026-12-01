import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../Common"

PanelWindow {
    id: pop
    property var barRoot: null
    property Item anchorItem: null
    property string popupName: ""
    property int islandRadius: 18
    default property alias content: popCol.data

    readonly property bool isOpen: barRoot
        ? (barRoot.activePopup === popupName || barRoot.hoverPopup === popupName)
        : false

    property int popupLeft: 8
    property int popupTop: 52
    property real animOffsetY: isOpen ? 0 : -14

    Behavior on animOffsetY {
        SpringAnimation {
            spring: 4.0
            damping: 0.26
            epsilon: 0.25
        }
    }

    function updatePosition() {
        if (!anchorItem || anchorItem.width <= 0) return;
        var pos = anchorItem.mapToItem(null, 0, 0);
        var centerX = pos.x + anchorItem.width / 2;
        var raw = Math.round(centerX - implicitWidth / 2);
        var maxLeft = Math.max(8, Math.round((screen ? screen.width : 1920) - implicitWidth - 8));
        popupLeft = Math.max(8, Math.min(raw, maxLeft));
        popupTop = Math.round(pos.y + anchorItem.height + 8);
    }

    onIsOpenChanged: if (isOpen) updatePosition()
    onImplicitWidthChanged: if (visible) updatePosition()

    visible: isOpen || popFrame.opacity > 0.01
    color: "transparent"

    WlrLayershell.namespace: "dashq-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
    }
    margins.left: popupLeft
    margins.top: Math.round(popupTop + animOffsetY)

    implicitWidth: popFrame.implicitWidth
    implicitHeight: popFrame.implicitHeight

    Rectangle {
        id: popFrame
        anchors.fill: parent
        opacity: pop.isOpen ? 1.0 : 0.0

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
