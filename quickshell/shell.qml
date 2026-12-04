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

    // Shared popup state across bar widgets
    property string activePopup: ""
    property string hoverPopup: ""
    signal popupOpened(string name)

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

    function lockScreen() {
        hoverCloseTimer.stop();
        hoverPopup = "";
        activePopup = "";
        lockScreenItem.lock();
    }

    IpcHandler {
        target: "lock"
        function lock(): void {
            root.lockScreen();
        }
        function isLocked(): bool {
            return lockScreenItem.locked;
        }
    }

    LockScreen {
        id: lockScreenItem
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

            WlrLayershell.namespace: "dashq"
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: 44
            color: "transparent"

            Rectangle {
                id: barBg
                anchors.fill: parent
                color: Theme.cSurface

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
                }

                // START SECTION
                RowLayout {
                    id: startBox
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: Config.startWidgets
                        delegate: Loader {
                            required property string modelData
                            Layout.alignment: Qt.AlignVCenter
                            source: modelData
                            onLoaded: {
                                if ("barRoot" in item) item.barRoot = root;
                                if ("barWindow" in item) item.barWindow = barWin;
                            }
                        }
                    }
                }

                // CENTER SECTION
                RowLayout {
                    id: centerBox
                    anchors.centerIn: parent
                    visible: centerBox.implicitWidth > 0
                    spacing: 5

                    Repeater {
                        model: Config.centerWidgets
                        delegate: Loader {
                            required property string modelData
                            Layout.alignment: Qt.AlignVCenter
                            source: modelData
                            onLoaded: {
                                if ("barRoot" in item) item.barRoot = root;
                                if ("barWindow" in item) item.barWindow = barWin;
                            }
                        }
                    }
                }

                // END SECTION
                RowLayout {
                    id: endBox
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    Repeater {
                        model: Config.endWidgets
                        delegate: Loader {
                            required property string modelData
                            Layout.alignment: Qt.AlignVCenter
                            source: modelData
                            onLoaded: {
                                if ("barRoot" in item) item.barRoot = root;
                                if ("barWindow" in item) item.barWindow = barWin;
                            }
                        }
                    }
                }
            }
        }
    }
}
