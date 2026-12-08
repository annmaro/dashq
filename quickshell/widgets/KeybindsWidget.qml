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
        text: "󰌌"
        fontFamily: "JetBrainsMono Nerd Font"
        fontSize: 16
        bg: Theme.cSurfaceLow
        fg: Theme.cOnSurface
        onClicked: Quickshell.execDetached(["fuzzel-keybinds"])
    }
}
