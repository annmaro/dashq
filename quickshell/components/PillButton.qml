import QtQuick
import "../Common"

Rectangle {
    id: pill
    property var barRoot: null
    property string text: ""
    property color bg: Theme.cPrimary
    property color hoverBg: bg.a > 0
        ? Qt.rgba(bg.r, bg.g, bg.b, 0.85)
        : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
    property color fg: Theme.cOnPrimary
    property int fontSize: 15
    property int fontWeight: Font.DemiBold
    property string fontFamily: "DejaVu Sans"
    property string hoverPopupName: ""
    property bool keyFocused: false
    signal clicked(var mouse)
    signal wheeled(var wheel)

    radius: Config.barButtonRadius
    color: ma.containsMouse ? hoverBg : bg
    border.width: keyFocused ? 2 : 0
    border.color: bg === Theme.cPrimary ? Theme.cOnSurface : Theme.cPrimary
    implicitHeight: 28
    implicitWidth: lbl.implicitWidth + 16
    scale: ma.pressed ? 0.93 : ((ma.containsMouse || keyFocused) ? 1.04 : 1.0)

    Behavior on scale {
        SpringAnimation {
            spring: 4.5
            damping: 0.28
            epsilon: 0.005
        }
    }
    Behavior on color {
        ColorAnimation { duration: 140 }
    }

    Text {
        id: lbl
        anchors.centerIn: parent
        text: pill.text
        color: pill.fg
        font.family: pill.fontFamily
        font.pixelSize: pill.fontSize
        font.weight: pill.fontWeight
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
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
