import QtQuick
import "../Common"

Rectangle {
    id: pill
    property var barRoot: null
    property string text: ""
    property string iconName: ""
    property real iconFill: 1
    property int iconSize: 19
    property bool animateIcon: true
    property color bg: Theme.cPrimary
    property color hoverBg: bg.a > 0
        ? Qt.rgba(bg.r, bg.g, bg.b, 0.88)
        : "transparent"
    property color fg: Theme.cOnPrimary
    property int fontSize: 15
    property int fontWeight: Font.Medium
    property string fontFamily: "DejaVu Sans"
    property string hoverPopupName: ""
    property bool keyFocused: false
    signal clicked(var mouse)
    signal wheeled(var wheel)

    radius: Config.barButtonRadius
    color: stateLayer.containsMouse ? hoverBg : bg
    border.width: keyFocused ? 2 : 0
    border.color: bg === Theme.cPrimary ? Theme.cOnSurface : Theme.cPrimary
    implicitHeight: 28
    implicitWidth: contentRow.implicitWidth + 10
    scale: stateLayer.pressed ? 0.94 : ((stateLayer.containsMouse || keyFocused) ? 1.03 : 1.0)
    clip: true

    Behavior on scale {
        Anim {
            type: Anim.FastSpatial
        }
    }
    Behavior on color {
        CAnim {}
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: (pill.iconName !== "" && pill.text !== "") ? 4 : 0

        MaterialIcon {
            visible: pill.iconName !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pill.iconName
            fill: pill.iconFill
            iconSize: pill.iconSize
            animate: pill.animateIcon
            color: pill.fg
        }

        Text {
            id: lbl
            visible: pill.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pill.text
            color: pill.fg
            font.family: pill.fontFamily
            font.pixelSize: pill.fontSize
            font.weight: pill.fontWeight

            Behavior on color {
                CAnim {}
            }
        }
    }

    StateLayer {
        id: stateLayer
        color: pill.fg
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: {
            if (pill.barRoot && pill.hoverPopupName !== "") {
                pill.barRoot.openHoverPopup(pill.hoverPopupName);
            }
        }
        onExited: {
            if (pill.barRoot && pill.hoverPopupName !== "") {
                pill.barRoot.scheduleCloseHover(pill.hoverPopupName);
            }
        }
        onClicked: mouse => pill.clicked(mouse)
        onWheel: wheel => pill.wheeled(wheel)
    }
}
