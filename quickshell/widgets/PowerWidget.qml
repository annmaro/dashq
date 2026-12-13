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
        iconName: "power_settings_new"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cError.r, Theme.cError.g, Theme.cError.b, 0.18)
        fg: Theme.cError
        onClicked: Quickshell.execDetached(["fuzzel-logout"])
    }
}
