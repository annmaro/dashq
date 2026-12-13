import QtQuick
import Quickshell
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null

    implicitWidth: btn.implicitWidth
    implicitHeight: btn.implicitHeight

    PillButton {
        id: btn
        barRoot: widget.barRoot
        iconName: "keyboard"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
        fg: Theme.cOnSurface
        onClicked: Quickshell.execDetached(["fuzzel-keybinds"])
    }
}
