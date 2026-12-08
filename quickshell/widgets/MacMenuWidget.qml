import QtQuick
import QtQuick.Layouts
import Quickshell
import "../Common"
import "../components"

RowLayout {
    id: widget
    property var barRoot: null
    spacing: 2

    PillButton {
        barRoot: widget.barRoot
        text: "File"
        fontSize: 13
        fontWeight: Font.Normal
        bg: "transparent"
        fg: Theme.cOnSurface
        implicitHeight: 24
        onClicked: Quickshell.execDetached(["thunar"])
    }
    PillButton {
        barRoot: widget.barRoot
        text: "Term"
        fontSize: 13
        fontWeight: Font.Normal
        bg: "transparent"
        fg: Theme.cOnSurface
        implicitHeight: 24
        onClicked: Quickshell.execDetached(["footclient"])
    }
    PillButton {
        barRoot: widget.barRoot
        text: "View"
        fontSize: 13
        fontWeight: Font.Normal
        bg: "transparent"
        fg: Theme.cOnSurface
        implicitHeight: 24
        onClicked: {
            if (widget.barRoot) widget.barRoot.togglePopup("barpreset");
        }
    }
    PillButton {
        barRoot: widget.barRoot
        text: "Help"
        fontSize: 13
        fontWeight: Font.Normal
        bg: "transparent"
        fg: Theme.cOnSurface
        implicitHeight: 24
        onClicked: Quickshell.execDetached(["fuzzel-keybinds"])
    }
}
