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

    readonly property bool isBottomBar: Config.barPosition === "bottom"
    readonly property bool isOpen: barRoot
        ? (barRoot.activePopup === popupName || barRoot.hoverPopup === popupName)
        : false

    property int popupLeft: 8
    property int popupTop: 52
    property int popupBottom: 52
    property real originX: popFrame.implicitWidth / 2
    readonly property int animPadX: 12
    readonly property int animPadTop: 10
    readonly property int animPadBottom: 24
    property real morph: isOpen ? 1.0 : 0.0

    Behavior on morph {
        SpringAnimation {
            spring: 5.0
            damping: 0.35
            epsilon: 0.002
        }
    }

    function updatePosition() {
        if (!anchorItem || anchorItem.width <= 0) return;
        var pos = anchorItem.mapToItem(null, 0, 0);
        var centerX = pos.x + anchorItem.width / 2;
        var frameW = popFrame.implicitWidth;
        var raw = Math.round(centerX - frameW / 2) - animPadX;
        var minLeft = Math.max(0, 8 - animPadX);
        var maxLeft = Math.max(minLeft, Math.round((screen ? screen.width : 1920) - frameW - 8 - animPadX));
        popupLeft = Math.max(minLeft, Math.min(raw, maxLeft));
        popupTop = Math.max(0, Math.round(pos.y + anchorItem.height + 8) - animPadTop);
        var winH = (barRoot && barRoot.barHeightHint) ? barRoot.barHeightHint : Config.barHeight;
        popupBottom = Math.max(0, winH + (Config.barMargin.bottom || 0) + 8 - animPadBottom);
        originX = Math.max(0, Math.min(frameW, centerX - (popupLeft + animPadX)));
    }

    onIsOpenChanged: if (isOpen) updatePosition()
    onImplicitWidthChanged: if (visible) updatePosition()

    visible: isOpen || popFrame.opacity > 0.01
    color: "transparent"

    WlrLayershell.namespace: "dashq-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region {
        x: pop.animPadX
        y: pop.animPadTop
        width: pop.isOpen ? popFrame.width : 0
        height: pop.isOpen ? popFrame.height : 0
        radius: pop.islandRadius
    }

    anchors {
        top: !pop.isBottomBar
        bottom: pop.isBottomBar
        left: true
    }
    margins.left: popupLeft
    margins.top: isBottomBar ? 0 : popupTop
    margins.bottom: isBottomBar ? popupBottom : 0

    implicitWidth: popFrame.implicitWidth + animPadX * 2
    implicitHeight: popFrame.implicitHeight + animPadTop + animPadBottom

    Rectangle {
        id: popFrame
        x: pop.animPadX
        y: pop.animPadTop
        width: implicitWidth
        height: implicitHeight
        opacity: pop.isOpen ? 1.0 : 0.0
        transform: [
            Scale {
                origin.x: pop.originX
                origin.y: pop.isBottomBar ? popFrame.height : 0
                xScale: 0.88 + 0.12 * pop.morph
                yScale: 0.88 + 0.12 * pop.morph
            },
            Translate {
                y: (pop.isBottomBar ? 8.0 : -8.0) * (1.0 - pop.morph)
            }
        ]

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        // Matches foot terminal opacity (~0.92 alpha * 0.70 window opacity = ~0.65)
        color: Qt.rgba(Theme.cSurfaceSolid.r, Theme.cSurfaceSolid.g, Theme.cSurfaceSolid.b, 0.65)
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
