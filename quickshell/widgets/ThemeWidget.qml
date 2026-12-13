import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null
    property string currentMode: "auto"
    property string currentProfile: "default"
    property string currentTheme: "catppuccin-mocha"

    readonly property var hydeThemes: [
        { id: "catppuccin-mocha", label: "Catppuccin Mocha" },
        { id: "catppuccin-latte", label: "Catppuccin Latte" },
        { id: "rose-pine", label: "Rosé Pine" },
        { id: "tokyo-night", label: "Tokyo Night" },
        { id: "material-sakura", label: "Material Sakura" },
        { id: "graphite-mono", label: "Graphite Mono" },
        { id: "decay-green", label: "Decay Green" },
        { id: "edge-runner", label: "Edge Runner" },
        { id: "frosted-glass", label: "Frosted Glass" },
        { id: "gruvbox-retro", label: "Gruvbox Retro" },
        { id: "synth-wave", label: "Synth Wave" },
        { id: "nordic-blue", label: "Nordic Blue" }
    ]

    implicitWidth: btn.implicitWidth
    implicitHeight: btn.implicitHeight

    Process {
        id: statusProc
        command: ["theme-ctl", "status", "--json"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    var s = JSON.parse(data);
                    if (s.mode) widget.currentMode = s.mode;
                    if (s.profile) widget.currentProfile = s.profile;
                    if (s.theme) widget.currentTheme = s.theme;
                } catch (e) {}
            }
        }
    }

    function runCtl(args) {
        Quickshell.execDetached(["theme-ctl"].concat(args));
        refreshTimer.restart();
    }

    Timer {
        id: refreshTimer
        interval: 350
        repeat: false
        onTriggered: statusProc.running = true
    }

    Connections {
        target: widget.barRoot
        function onPopupOpened(name) {
            if (name === "theme") statusProc.running = true;
        }
    }

    PillButton {
        id: btn
        barRoot: widget.barRoot
        iconName: "palette"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.18)
        fg: Theme.cPrimary
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                Quickshell.execDetached(["waytrogen"]);
            } else if (widget.barRoot) {
                widget.barRoot.togglePopup("theme");
            }
        }
    }

    BarPopup {
        barRoot: widget.barRoot
        anchorItem: btn
        popupName: "theme"

        ColumnLayout {
            spacing: 10
            Layout.preferredWidth: 360

            Text {
                text: "Dynamic Theming (Matugen + HyDE)"
                color: Theme.cOnSurface
                font.family: "DejaVu Sans"
                font.pixelSize: 15
                font.weight: Font.Bold
            }

            Text {
                text: "Mode"
                color: Theme.cOnSurfaceVar
                font.family: "DejaVu Sans"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            RowLayout {
                spacing: 6
                Repeater {
                    model: ["auto", "dark", "light", "theme"]
                    delegate: PillButton {
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        fontSize: 13
                        bg: widget.currentMode === modelData ? Theme.cPrimary : Theme.cSurfaceLow
                        fg: widget.currentMode === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                        onClicked: widget.runCtl(["mode", modelData])
                    }
                }
            }

            Text {
                text: "Color Profile"
                color: Theme.cOnSurfaceVar
                font.family: "DejaVu Sans"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            GridLayout {
                columns: 3
                columnSpacing: 6
                rowSpacing: 6
                Layout.fillWidth: true
                Repeater {
                    model: ["default", "vibrant", "pastel", "mono", "expressive", "fidelity"]
                    delegate: PillButton {
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        fontSize: 12
                        bg: widget.currentProfile === modelData ? Theme.cSecondary : Theme.cSurfaceLow
                        fg: widget.currentProfile === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                        onClicked: widget.runCtl(["profile", modelData])
                    }
                }
            }

            Text {
                text: "HyDE Custom Themes"
                color: Theme.cOnSurfaceVar
                font.family: "DejaVu Sans"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            GridLayout {
                columns: 2
                columnSpacing: 6
                rowSpacing: 6
                Layout.fillWidth: true
                Repeater {
                    model: widget.hydeThemes
                    delegate: PillButton {
                        required property var modelData
                        Layout.fillWidth: true
                        readonly property bool active: widget.currentMode === "theme" && widget.currentTheme === modelData.id
                        text: modelData.label
                        fontSize: 12
                        bg: active ? Theme.cPrimary : Theme.cSurfaceLow
                        fg: active ? Theme.cOnPrimary : Theme.cOnSurface
                        onClicked: widget.runCtl(["theme", modelData.id])
                    }
                }
            }

            RowLayout {
                spacing: 6
                Layout.fillWidth: true
                PillButton {
                    Layout.fillWidth: true
                    text: "Next Wall"
                    fontSize: 12
                    bg: Theme.cSurfaceHigh
                    fg: Theme.cOnSurface
                    onClicked: widget.runCtl(["wallpaper", "next"])
                }
                PillButton {
                    Layout.fillWidth: true
                    text: "Random Wall"
                    fontSize: 12
                    bg: Theme.cSurfaceHigh
                    fg: Theme.cOnSurface
                    onClicked: widget.runCtl(["wallpaper", "random"])
                }
                PillButton {
                    Layout.fillWidth: true
                    text: "Waytrogen"
                    fontSize: 12
                    bg: Theme.cSurfaceHigh
                    fg: Theme.cOnSurface
                    onClicked: Quickshell.execDetached(["waytrogen"])
                }
            }
        }
    }
}
