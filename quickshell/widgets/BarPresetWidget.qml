import QtQuick
import QtQuick.Layouts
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
        iconName: "dashboard_customize"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.12)
        fg: Theme.cOnSurface
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                Config.nextPreset();
            } else if (widget.barRoot) {
                widget.barRoot.togglePopup("barpreset");
            }
        }
    }

    BarPopup {
        barRoot: widget.barRoot
        anchorItem: btn
        popupName: "barpreset"

        ColumnLayout {
            spacing: 10
            Layout.preferredWidth: 360

            Text {
                text: "Bar Presets & HyDE Styles"
                color: Theme.cOnSurface
                font.family: "DejaVu Sans"
                font.pixelSize: 15
                font.weight: Font.Bold
            }

            GridLayout {
                columns: 2
                columnSpacing: 6
                rowSpacing: 6
                Layout.fillWidth: true

                Repeater {
                    model: Config.availablePresets
                    delegate: PillButton {
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        fontSize: 12
                        bg: Config.barPreset === modelData ? Theme.cPrimary : Theme.cSurfaceLow
                        fg: Config.barPreset === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                        onClicked: Config.setPreset(modelData)
                    }
                }
            }

            RowLayout {
                spacing: 6
                Layout.fillWidth: true
                PillButton {
                    Layout.fillWidth: true
                    text: "Top"
                    fontSize: 12
                    bg: Config.barPosition === "top" ? Theme.cPrimary : Theme.cSurfaceLow
                    fg: Config.barPosition === "top" ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: Config.setPosition("top")
                }
                PillButton {
                    Layout.fillWidth: true
                    text: "Bottom"
                    fontSize: 12
                    bg: Config.barPosition === "bottom" ? Theme.cPrimary : Theme.cSurfaceLow
                    fg: Config.barPosition === "bottom" ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: Config.setPosition("bottom")
                }
                PillButton {
                    Layout.fillWidth: true
                    text: Config.barTransparent ? "Transparent: On" : "Transparent: Off"
                    fontSize: 12
                    bg: Config.barTransparent ? Theme.cSecondary : Theme.cSurfaceLow
                    fg: Config.barTransparent ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: Config.setTransparent(!Config.barTransparent)
                }
            }

            Text {
                text: "Island Shape"
                color: Theme.cOnSurfaceVar
                font.family: "DejaVu Sans"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            GridLayout {
                columns: 4
                columnSpacing: 5
                rowSpacing: 5
                Layout.fillWidth: true
                Repeater {
                    model: ["pill", "pill-left", "pill-right", "pill-up", "pill-down", "pill-in", "pill-out", "leaf", "leaf-inverse", "square"]
                    delegate: PillButton {
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        fontSize: 11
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
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            GridLayout {
                columns: 4
                columnSpacing: 5
                rowSpacing: 5
                Layout.fillWidth: true
                Repeater {
                    model: ["none", "solid", "solid-top", "solid-bottom", "dotted", "dotted-top", "dotted-bottom"]
                    delegate: PillButton {
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        fontSize: 11
                        bg: Config.barBorderStyle === modelData ? Theme.cSecondary : Theme.cSurfaceLow
                        fg: Config.barBorderStyle === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                        onClicked: Config.setBorderStyle(modelData)
                    }
                }
            }
        }
    }
}
