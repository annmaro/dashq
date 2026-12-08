import QtQuick
import QtQuick.Layouts
import Quickshell
import "../Common"

InteractivePopup {
    id: popup
    popupName: "barpreset"

    ColumnLayout {
        spacing: 12
        Layout.preferredWidth: 460

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Bar Presets & HyDE Styles"
                color: Theme.cOnSurface
                font.family: "DejaVu Sans"
                font.pixelSize: 18
                font.weight: Font.Bold
                Layout.fillWidth: true
            }
            Text {
                text: "Esc"
                color: Theme.cOnSurfaceVar
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
            }
        }

        GridLayout {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            Layout.fillWidth: true

            Repeater {
                model: Config.availablePresets
                delegate: PillButton {
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 34
                    text: modelData
                    fontSize: 14
                    bg: Config.barPreset === modelData ? Theme.cPrimary : Theme.cSurfaceLow
                    fg: Config.barPreset === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: Config.setPreset(modelData)
                }
            }
        }

        RowLayout {
            spacing: 8
            Layout.fillWidth: true
            PillButton {
                Layout.fillWidth: true
                implicitHeight: 34
                text: "Top"
                fontSize: 14
                bg: Config.barPosition === "top" ? Theme.cPrimary : Theme.cSurfaceLow
                fg: Config.barPosition === "top" ? Theme.cOnPrimary : Theme.cOnSurface
                onClicked: Config.setPosition("top")
            }
            PillButton {
                Layout.fillWidth: true
                implicitHeight: 34
                text: "Bottom"
                fontSize: 14
                bg: Config.barPosition === "bottom" ? Theme.cPrimary : Theme.cSurfaceLow
                fg: Config.barPosition === "bottom" ? Theme.cOnPrimary : Theme.cOnSurface
                onClicked: Config.setPosition("bottom")
            }
            PillButton {
                Layout.fillWidth: true
                implicitHeight: 34
                text: Config.barTransparent ? "Transparent: On" : "Transparent: Off"
                fontSize: 14
                bg: Config.barTransparent ? Theme.cSecondary : Theme.cSurfaceLow
                fg: Config.barTransparent ? Theme.cOnPrimary : Theme.cOnSurface
                onClicked: Config.setTransparent(!Config.barTransparent)
            }
        }

        Text {
            text: "Island Shape"
            color: Theme.cOnSurfaceVar
            font.family: "DejaVu Sans"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        GridLayout {
            columns: 4
            columnSpacing: 6
            rowSpacing: 6
            Layout.fillWidth: true
            Repeater {
                model: ["pill", "pill-left", "pill-right", "pill-up", "pill-down", "pill-in", "pill-out", "leaf", "leaf-inverse", "square"]
                delegate: PillButton {
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 32
                    text: modelData
                    fontSize: 13
                    bg: Config.barGroupShape === modelData ? Theme.cPrimary : Theme.cSurfaceLow
                    fg: Config.barGroupShape === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: Config.setGroupShape(modelData)
                }
            }
        }

        Text {
            text: "Island Border"
            color: Theme.cOnSurfaceVar
            font.family: "DejaVu Sans"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        GridLayout {
            columns: 4
            columnSpacing: 6
            rowSpacing: 6
            Layout.fillWidth: true
            Repeater {
                model: ["none", "solid", "solid-top", "solid-bottom", "dotted", "dotted-top", "dotted-bottom"]
                delegate: PillButton {
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 32
                    text: modelData
                    fontSize: 13
                    bg: Config.barBorderStyle === modelData ? Theme.cSecondary : Theme.cSurfaceLow
                    fg: Config.barBorderStyle === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: Config.setBorderStyle(modelData)
                }
            }
        }

        Text {
            text: "↑↓←→ / Tab navigate · Enter apply · Esc close"
            color: Theme.cOnSurfaceVar
            font.family: "DejaVu Sans"
            font.pixelSize: 12
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
