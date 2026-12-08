import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../Common"

PanelWindow {
    id: pop
    property var barRoot: null
    property string popupName: ""
    property int islandRadius: 18
    default property alias content: popCol.data

    readonly property bool isOpen: barRoot ? barRoot.activePopup === popupName : false
    readonly property int animPad: 16
    property real morph: isOpen ? 1.0 : 0.0
    property int focusedIndex: -1

    Behavior on morph {
        SpringAnimation {
            spring: 5.0
            damping: 0.35
            epsilon: 0.002
        }
    }

    function collectButtons(item, out) {
        if (!item || !item.visible) return;
        if (item.hasOwnProperty("keyFocused") && item.hasOwnProperty("clicked")) {
            out.push(item);
            return;
        }
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) {
            collectButtons(kids[i], out);
        }
    }

    function updateKeyFocus(newIdx) {
        var btns = [];
        collectButtons(popCol, btns);
        for (var i = 0; i < btns.length; i++) {
            btns[i].keyFocused = (i === newIdx);
        }
        focusedIndex = (newIdx >= 0 && newIdx < btns.length) ? newIdx : -1;
    }

    function moveLinear(delta) {
        var btns = [];
        collectButtons(popCol, btns);
        if (btns.length === 0) return;
        var next = focusedIndex < 0
            ? (delta > 0 ? 0 : btns.length - 1)
            : (focusedIndex + delta + btns.length) % btns.length;
        updateKeyFocus(next);
    }

    function moveVertical(dir) {
        var btns = [];
        collectButtons(popCol, btns);
        if (btns.length === 0) return;
        if (focusedIndex < 0 || focusedIndex >= btns.length) {
            updateKeyFocus(dir > 0 ? 0 : btns.length - 1);
            return;
        }
        var cur = btns[focusedIndex];
        var curPt = cur.mapToItem(popCol, cur.width / 2, cur.height / 2);
        var bestIdx = -1;
        var bestScore = 1e9;
        for (var i = 0; i < btns.length; i++) {
            if (i === focusedIndex) continue;
            var pt = btns[i].mapToItem(popCol, btns[i].width / 2, btns[i].height / 2);
            var dy = (pt.y - curPt.y) * dir;
            if (dy > 4) {
                var dx = Math.abs(pt.x - curPt.x);
                var score = dy * 2.5 + dx;
                if (score < bestScore) {
                    bestScore = score;
                    bestIdx = i;
                }
            }
        }
        if (bestIdx >= 0) {
            updateKeyFocus(bestIdx);
        } else {
            moveLinear(dir);
        }
    }

    function activateFocused() {
        var btns = [];
        collectButtons(popCol, btns);
        if (focusedIndex >= 0 && focusedIndex < btns.length) {
            btns[focusedIndex].clicked({ button: Qt.LeftButton });
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            focusScope.forceActiveFocus();
            updateKeyFocus(0);
        } else {
            updateKeyFocus(-1);
        }
    }

    visible: isOpen || popFrame.opacity > 0.01
    color: "transparent"

    WlrLayershell.namespace: "dashq-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        right: true
    }

    BackgroundEffect.blurRegion: Region {
        x: pop.animPad
        y: pop.animPad
        width: pop.isOpen ? popFrame.width : 0
        height: pop.isOpen ? popFrame.height : 0
        radius: pop.islandRadius
    }

    implicitWidth: popFrame.implicitWidth + animPad * 2
    implicitHeight: popFrame.implicitHeight + animPad * 2

    Rectangle {
        id: popFrame
        x: pop.animPad
        y: pop.animPad
        width: implicitWidth
        height: implicitHeight
        opacity: pop.isOpen ? 1.0 : 0.0
        transform: [
            Scale {
                origin.x: popFrame.width
                origin.y: popFrame.height / 2
                xScale: 0.92 + 0.08 * pop.morph
                yScale: 0.92 + 0.08 * pop.morph
            },
            Translate {
                x: 16 * (1.0 - pop.morph)
            }
        ]

        Behavior on opacity {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        // Matches foot terminal opacity (~0.92 alpha * 0.70 window opacity = ~0.65)
        color: Qt.rgba(Theme.cSurfaceSolid.r, Theme.cSurfaceSolid.g, Theme.cSurfaceSolid.b, 0.65)
        border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)
        border.width: 1
        radius: pop.islandRadius
        implicitWidth: popCol.implicitWidth + 48
        implicitHeight: popCol.implicitHeight + 44

        FocusScope {
            id: focusScope
            anchors.fill: parent
            focus: pop.isOpen

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    if (pop.barRoot) pop.barRoot.activePopup = "";
                    event.accepted = true;
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                    pop.moveLinear(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
                    pop.moveLinear(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down) {
                    pop.moveVertical(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up) {
                    pop.moveVertical(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    pop.activateFocused();
                    event.accepted = true;
                }
            }

            ColumnLayout {
                id: popCol
                anchors.centerIn: parent
                spacing: 10
            }
        }
    }
}
