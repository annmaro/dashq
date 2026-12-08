import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../Common"

InteractivePopup {
    id: popup
    popupName: "theme"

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

    Process {
        id: statusProc
        command: ["theme-ctl", "status", "--json"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    var s = JSON.parse(data);
                    if (s.mode) popup.currentMode = s.mode;
                    if (s.profile) popup.currentProfile = s.profile;
                    if (s.theme) popup.currentTheme = s.theme;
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

    onIsOpenChanged: {
        if (isOpen) statusProc.running = true;
    }

    ColumnLayout {
        spacing: 12
        Layout.preferredWidth: 460

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Dynamic Theming (Matugen + HyDE)"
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

        Text {
            text: "Mode"
            color: Theme.cOnSurfaceVar
            font.family: "DejaVu Sans"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        RowLayout {
            spacing: 8
            Layout.fillWidth: true
            Repeater {
                model: ["auto", "dark", "light", "theme"]
                delegate: PillButton {
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 34
                    text: modelData
                    fontSize: 15
                    bg: popup.currentMode === modelData ? Theme.cPrimary : Theme.cSurfaceLow
                    fg: popup.currentMode === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: popup.runCtl(["mode", modelData])
                }
            }
        }

        Text {
            text: "Color Profile"
            color: Theme.cOnSurfaceVar
            font.family: "DejaVu Sans"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        GridLayout {
            columns: 3
            columnSpacing: 8
            rowSpacing: 8
            Layout.fillWidth: true
            Repeater {
                model: ["default", "vibrant", "pastel", "mono", "expressive", "fidelity"]
                delegate: PillButton {
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 34
                    text: modelData
                    fontSize: 14
                    bg: popup.currentProfile === modelData ? Theme.cSecondary : Theme.cSurfaceLow
                    fg: popup.currentProfile === modelData ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: popup.runCtl(["profile", modelData])
                }
            }
        }

        Text {
            text: "HyDE Custom Themes"
            color: Theme.cOnSurfaceVar
            font.family: "DejaVu Sans"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }

        GridLayout {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            Layout.fillWidth: true
            Repeater {
                model: popup.hydeThemes
                delegate: PillButton {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 34
                    readonly property bool active: popup.currentMode === "theme" && popup.currentTheme === modelData.id
                    text: modelData.label
                    fontSize: 14
                    bg: active ? Theme.cPrimary : Theme.cSurfaceLow
                    fg: active ? Theme.cOnPrimary : Theme.cOnSurface
                    onClicked: popup.runCtl(["theme", modelData.id])
                }
            }
        }

        RowLayout {
            spacing: 8
            Layout.fillWidth: true
            PillButton {
                Layout.fillWidth: true
                implicitHeight: 34
                text: "Next Wall"
                fontSize: 14
                bg: Theme.cSurfaceHigh
                fg: Theme.cOnSurface
                onClicked: popup.runCtl(["wallpaper", "next"])
            }
            PillButton {
                Layout.fillWidth: true
                implicitHeight: 34
                text: "Random Wall"
                fontSize: 14
                bg: Theme.cSurfaceHigh
                fg: Theme.cOnSurface
                onClicked: popup.runCtl(["wallpaper", "random"])
            }
            PillButton {
                Layout.fillWidth: true
                implicitHeight: 34
                text: "Waytrogen"
                fontSize: 14
                bg: Theme.cSurfaceHigh
                fg: Theme.cOnSurface
                onClicked: {
                    Quickshell.execDetached(["waytrogen"]);
                    if (popup.barRoot) popup.barRoot.activePopup = "";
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
