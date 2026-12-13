import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null
    property var notifications: []
    property string pendingRemoveId: ""

    implicitWidth: notifBtn.implicitWidth
    implicitHeight: notifBtn.implicitHeight

    function refresh() {
        if (!notifProc.running) notifProc.running = true;
    }

    Component.onCompleted: refresh()

    Connections {
        target: widget.barRoot
        function onPopupOpened(name) {
            if (name === "notifications") widget.refresh();
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: widget.refresh()
    }

    Process {
        id: notifProc
        command: ["dashq-notifications", "list"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    widget.notifications = JSON.parse(data);
                } catch (e) {}
            }
        }
    }

    Process {
        id: clearProc
        command: ["dashq-notifications", "clear"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    widget.notifications = JSON.parse(data);
                } catch (e) {
                    widget.notifications = [];
                }
            }
        }
    }

    Process {
        id: removeProc
        command: ["dashq-notifications", "remove", widget.pendingRemoveId]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    widget.notifications = JSON.parse(data);
                } catch (e) {}
            }
        }
    }

    PillButton {
        id: notifBtn
        barRoot: widget.barRoot
        iconName: widget.notifications.length > 0 ? "notifications_active" : "notifications"
        iconFill: widget.notifications.length > 0 ? 1 : 0
        text: widget.notifications.length > 0 ? String(widget.notifications.length) : ""
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.18)
        fg: widget.notifications.length > 0 ? Theme.cPrimary : Theme.cOnSurface
        onClicked: if (widget.barRoot) widget.barRoot.togglePopup("notifications")
    }

    BarPopup {
        barRoot: widget.barRoot
        anchorItem: notifBtn
        popupName: "notifications"

        RowLayout {
            Layout.preferredWidth: 340
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: widget.notifications.length > 0
                    ? ("Notifications (" + widget.notifications.length + ")")
                    : "Notifications"
                color: Theme.cOnSurface
                font.weight: Font.Bold
                font.pixelSize: 16
                Layout.fillWidth: true
            }

            PillButton {
                visible: widget.notifications.length > 0
                barRoot: widget.barRoot
                text: "Clear"
                fontSize: 12
                fontWeight: Font.DemiBold
                bg: "transparent"
                fg: Theme.cError
                border.color: Qt.rgba(Theme.cError.r, Theme.cError.g, Theme.cError.b, 0.45)
                border.width: 1
                radius: 10
                implicitHeight: 26
                onClicked: {
                    widget.notifications = [];
                    if (!clearProc.running) clearProc.running = true;
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
        }

        Text {
            visible: widget.notifications.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            text: "No notifications today"
            color: Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.65)
            font.pixelSize: 13
        }

        Flickable {
            visible: widget.notifications.length > 0
            Layout.preferredWidth: 340
            Layout.preferredHeight: Math.min(notifCol.implicitHeight, 400)
            contentWidth: width
            contentHeight: notifCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: notifCol
                width: parent.width
                spacing: 8

                Repeater {
                    model: widget.notifications
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: cardCol.implicitHeight + 18
                        radius: 12
                        color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.14)
                        border.color: modelData.urgency === 2
                            ? Qt.rgba(Theme.cError.r, Theme.cError.g, Theme.cError.b, 0.6)
                            : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
                        border.width: 1

                        ColumnLayout {
                            id: cardCol
                            anchors.fill: parent
                            anchors.margins: 9
                            spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: modelData.app || "System"
                                    textFormat: Text.PlainText
                                    color: Theme.cPrimary
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: modelData.time || ""
                                    color: Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.55)
                                    font.pixelSize: 11
                                }

                                Text {
                                    text: "✕"
                                    color: closeMa.containsMouse
                                        ? Theme.cError
                                        : Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.55)
                                    font.pixelSize: 12
                                    MouseArea {
                                        id: closeMa
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!removeProc.running) {
                                                widget.pendingRemoveId = modelData.id || "";
                                                removeProc.running = true;
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: text !== ""
                                text: modelData.summary || ""
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                                color: Theme.cOnSurface
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }

                            Text {
                                visible: text !== ""
                                text: modelData.body || ""
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                maximumLineCount: 4
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                color: Qt.rgba(Theme.cOnSurface.r, Theme.cOnSurface.g, Theme.cOnSurface.b, 0.85)
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }
}
