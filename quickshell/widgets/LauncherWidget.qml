import QtQuick
import Quickshell
import "../components"

PillButton {
    text: ""
    fontFamily: "JetBrainsMono Nerd Font"
    fontSize: 18
    fontWeight: Font.Normal
    onClicked: Quickshell.execDetached(["fuzzel"])
}
