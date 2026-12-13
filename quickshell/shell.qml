//@ pragma Env QT_WAYLAND_DISABLE_WINDOWDECORATION=1
//@ pragma Env QSG_RENDER_LOOP=threaded
//@ pragma UseQApplication
//@ pragma AppId dev.dashq.shell

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "Common"
import "components"

ShellRoot {
    id: root

    property string activePopup: ""
    property string hoverPopup: ""
    readonly property int barHeightHint: Config.barHeight
    signal popupOpened(string name)

    Component.onCompleted: AppState.init()

    Timer {
        id: hoverCloseTimer
        interval: 220
        repeat: false
        onTriggered: root.hoverPopup = ""
    }

    function openHoverPopup(name) {
        hoverCloseTimer.stop();
        hoverPopup = name;
    }

    function scheduleCloseHover(name) {
        if (hoverPopup === name) {
            hoverCloseTimer.restart();
        }
    }

    function togglePopup(name) {
        hoverCloseTimer.stop();
        hoverPopup = "";
        if (activePopup === name) {
            activePopup = "";
        } else {
            activePopup = name;
            popupOpened(name);
        }
    }

    IpcHandler {
        target: "popup"
        function toggle(name: string): void {
            root.togglePopup(name);
        }
    }

    IpcHandler {
        target: "bar"
        function setPreset(name: string): void {
            Config.setPreset(name);
        }
        function nextPreset(): void {
            Config.nextPreset();
        }
        function prevPreset(): void {
            Config.prevPreset();
        }
        function setStyle(style: string): void {
            Config.setStyle(style);
        }
        function setPosition(pos: string): void {
            Config.setPosition(pos);
        }
        function setGroupShape(shape: string): void {
            Config.setGroupShape(shape);
        }
        function setBorderStyle(border: string): void {
            Config.setBorderStyle(border);
        }
        function setTransparent(flag: bool): void {
            Config.setTransparent(flag);
        }
    }

    function lockScreen() {
        hoverCloseTimer.stop();
        hoverPopup = "";
        activePopup = "";
        lockScreenItem.lock();
    }

    FullscreenMediaInhibitor {
        id: mediaInhibitor
    }

    PanelWindow {
        id: idleInhibitWindow
        visible: Config.lockInhibitOnFullscreenMedia && mediaInhibitor.inhibited
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "dashq-idle-inhibitor"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        IdleInhibitor {
            window: idleInhibitWindow
            enabled: idleInhibitWindow.visible
        }
    }

    IpcHandler {
        target: "lock"
        function lock(): void {
            if (Config.lockInhibitOnFullscreenMedia && mediaInhibitor.inhibited) {
                return;
            }
            root.lockScreen();
        }
        function forceLock(): void {
            root.lockScreen();
        }
        function isLocked(): bool {
            return lockScreenItem.locked;
        }
        function isInhibited(): bool {
            return Config.lockInhibitOnFullscreenMedia && mediaInhibitor.inhibited;
        }
    }

    LockScreen {
        id: lockScreenItem
    }

    PolkitDialog {}

    ThemePopup {
        barRoot: root
    }

    BarPresetPopup {
        barRoot: root
    }

    // Fullscreen transparent backdrop to dismiss active popup when clicking elsewhere
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.activePopup !== ""

            WlrLayershell.namespace: "dashq-backdrop"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: root.activePopup = ""
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWin
            required property var modelData
            screen: modelData

            readonly property bool isIslandMode: Config.barStyle === "islands" || Config.barStyle === "dock"
            readonly property bool isBottom: Config.barPosition === "bottom"

            WlrLayershell.namespace: "dashq"
            anchors {
                top: !barWin.isBottom
                bottom: barWin.isBottom
                left: true
                right: true
            }
            margins {
                top: (!barWin.isBottom && barWin.isIslandMode) ? (Config.barMargin.top || 0) : 0
                bottom: (barWin.isBottom && barWin.isIslandMode) ? (Config.barMargin.bottom || 0) : 0
                left: barWin.isIslandMode ? (Config.barMargin.horizontal || 0) : 0
                right: barWin.isIslandMode ? (Config.barMargin.horizontal || 0) : 0
            }
            implicitHeight: Config.barHeight
            color: "transparent"

            Rectangle {
                id: barBg
                anchors.fill: parent
                color: barWin.isIslandMode ? "transparent" : Theme.cSurface

                // Hairline separator for full / macOS bars
                Rectangle {
                    visible: !barWin.isIslandMode
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: barWin.isBottom ? parent.top : undefined
                    anchors.bottom: barWin.isBottom ? undefined : parent.bottom
                    height: 1
                    color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, Config.barStyle === "macos" ? 0.18 : 0.25)
                }

                // FULL / MACOS START SECTION
                RowLayout {
                    id: startBox
                    visible: !barWin.isIslandMode
                    anchors.left: parent.left
                    anchors.leftMargin: Config.barStyle === "macos" ? 10 : 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Config.barStyle === "macos" ? 1 : 2

                    Repeater {
                        model: barWin.isIslandMode ? [] : Config.startWidgets
                        delegate: Loader {
                            required property string modelData
                            readonly property bool widgetVisible: item !== null && item.visible
                            Layout.preferredWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.preferredHeight: widgetVisible ? item.implicitHeight : 0
                            Layout.minimumWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.maximumWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.alignment: Qt.AlignVCenter
                            source: modelData
                            onLoaded: {
                                if ("barRoot" in item) item.barRoot = root;
                                if ("barWindow" in item) item.barWindow = barWin;
                            }
                        }
                    }
                }

                // FULL / MACOS CENTER SECTION
                RowLayout {
                    id: centerBox
                    visible: !barWin.isIslandMode && centerBox.implicitWidth > 0
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: barWin.isIslandMode ? [] : Config.centerWidgets
                        delegate: Loader {
                            required property string modelData
                            readonly property bool widgetVisible: item !== null && item.visible
                            Layout.preferredWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.preferredHeight: widgetVisible ? item.implicitHeight : 0
                            Layout.minimumWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.maximumWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.alignment: Qt.AlignVCenter
                            source: modelData
                            onLoaded: {
                                if ("barRoot" in item) item.barRoot = root;
                                if ("barWindow" in item) item.barWindow = barWin;
                            }
                        }
                    }
                }

                // FULL / MACOS END SECTION
                RowLayout {
                    id: endBox
                    visible: !barWin.isIslandMode
                    anchors.right: parent.right
                    anchors.rightMargin: Config.barStyle === "macos" ? 10 : 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Config.barStyle === "macos" ? 1 : 2

                    Repeater {
                        model: barWin.isIslandMode ? [] : Config.endWidgets
                        delegate: Loader {
                            required property string modelData
                            readonly property bool widgetVisible: item !== null && item.visible
                            Layout.preferredWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.preferredHeight: widgetVisible ? item.implicitHeight : 0
                            Layout.minimumWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.maximumWidth: widgetVisible ? item.implicitWidth : 0
                            Layout.alignment: Qt.AlignVCenter
                            source: modelData
                            onLoaded: {
                                if ("barRoot" in item) item.barRoot = root;
                                if ("barWindow" in item) item.barWindow = barWin;
                            }
                        }
                    }
                }

                // ISLANDS / DOCK START GROUPS
                RowLayout {
                    visible: barWin.isIslandMode && Config.barStyle !== "dock"
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Repeater {
                        model: barWin.isIslandMode ? (Config.barGroups.start || []) : []
                        delegate: BarIsland {
                            required property var modelData
                            barRoot: root
                            barWindow: barWin
                            widgets: modelData.widgets || []
                            shape: modelData.shape || Config.barGroupShape
                            borderStyle: modelData.borderStyle || ""
                            isTransparent: modelData.transparent === 1 ? true : (modelData.transparent === 0 ? false : Config.barTransparent)
                        }
                    }
                }

                // ISLANDS / DOCK CENTER GROUPS
                RowLayout {
                    visible: barWin.isIslandMode
                    anchors.centerIn: parent
                    spacing: 6

                    Repeater {
                        model: barWin.isIslandMode ? (Config.barGroups.center || []) : []
                        delegate: BarIsland {
                            required property var modelData
                            barRoot: root
                            barWindow: barWin
                            widgets: modelData.widgets || []
                            shape: modelData.shape || Config.barGroupShape
                            borderStyle: modelData.borderStyle || ""
                            isTransparent: modelData.transparent === 1 ? true : (modelData.transparent === 0 ? false : Config.barTransparent)
                        }
                    }
                }

                // ISLANDS / DOCK END GROUPS
                RowLayout {
                    visible: barWin.isIslandMode && Config.barStyle !== "dock"
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Repeater {
                        model: barWin.isIslandMode ? (Config.barGroups.end || []) : []
                        delegate: BarIsland {
                            required property var modelData
                            barRoot: root
                            barWindow: barWin
                            widgets: modelData.widgets || []
                            shape: modelData.shape || Config.barGroupShape
                            borderStyle: modelData.borderStyle || ""
                            isTransparent: modelData.transparent === 1 ? true : (modelData.transparent === 0 ? false : Config.barTransparent)
                        }
                    }
                }
            }
        }
    }
}
