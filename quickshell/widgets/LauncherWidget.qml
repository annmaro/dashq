import QtQuick
import Quickshell
import "../Common"
import "../components"

PillButton {
    text: "\uf31f"
    fontFamily: "JetBrainsMono Nerd Font"
    fontSize: 19
    bg: "transparent"
    hoverBg: Qt.rgba(Theme.cTertiary.r, Theme.cTertiary.g, Theme.cTertiary.b, 0.20)
    fg: Theme.cTertiary
    onClicked: Quickshell.execDetached(["fuzzel"])
}
