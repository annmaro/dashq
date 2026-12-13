import QtQuick
import QtQuick.Layouts
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null

    implicitWidth: clockBtn.implicitWidth
    implicitHeight: clockBtn.implicitHeight

    PillButton {
        id: clockBtn
        barRoot: widget.barRoot
        iconName: "calendar_month"
        iconFill: 0
        iconSize: 19
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cTertiary.r, Theme.cTertiary.g, Theme.cTertiary.b, 0.18)
        fg: Theme.cTertiary
        fontWeight: Font.DemiBold
        hoverPopupName: "clock"
        text: Qt.formatDateTime(clockTimer.now, "ddd d HH:mm")
        onClicked: if (widget.barRoot) widget.barRoot.togglePopup("clock")

        Timer {
            id: clockTimer
            property date now: new Date()
            interval: 1000
            running: true
            repeat: true
            onTriggered: now = new Date()
        }
    }

    BarPopup {
        id: clockIsland
        barRoot: widget.barRoot
        anchorItem: clockBtn
        popupName: "clock"
        property int viewYear: 2026
        property int viewMonth: 0

        Component.onCompleted: resetToToday()

        function shiftMonth(delta) {
            var d = new Date(viewYear, viewMonth + delta, 1);
            viewYear = d.getFullYear();
            viewMonth = d.getMonth();
        }

        function resetToToday() {
            viewYear = clockTimer.now.getFullYear();
            viewMonth = clockTimer.now.getMonth();
        }

        onVisibleChanged: {
            if (visible) {
                resetToToday();
            }
        }

        ColumnLayout {
            spacing: 12
            Layout.preferredWidth: 340

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clockTimer.now, "HH:mm:ss")
                color: Theme.cPrimary
                font.family: "DejaVu Sans"
                font.pixelSize: 34
                font.weight: Font.Bold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clockTimer.now, "dddd, MMMM d, yyyy")
                color: Theme.cOnSurface
                font.family: "DejaVu Sans"
                font.pixelSize: 15
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                PillButton {
                    barRoot: widget.barRoot
                    text: "«"
                    fontSize: 16
                    bg: "transparent"
                    fg: Theme.cOutline
                    implicitWidth: 28
                    implicitHeight: 30
                    onClicked: clockIsland.shiftMonth(-12)
                }
                PillButton {
                    barRoot: widget.barRoot
                    text: "‹"
                    fontSize: 18
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    implicitWidth: 32
                    implicitHeight: 30
                    onClicked: clockIsland.shiftMonth(-1)
                }
                PillButton {
                    Layout.fillWidth: true
                    barRoot: widget.barRoot
                    text: Qt.formatDate(new Date(clockIsland.viewYear, clockIsland.viewMonth, 1), "MMMM yyyy")
                    fontSize: 15
                    fontWeight: Font.Bold
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    implicitHeight: 30
                    onClicked: clockIsland.resetToToday()
                }
                PillButton {
                    barRoot: widget.barRoot
                    text: "›"
                    fontSize: 18
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    implicitWidth: 32
                    implicitHeight: 30
                    onClicked: clockIsland.shiftMonth(1)
                }
                PillButton {
                    barRoot: widget.barRoot
                    text: "»"
                    fontSize: 16
                    bg: "transparent"
                    fg: Theme.cOutline
                    implicitWidth: 28
                    implicitHeight: 30
                    onClicked: clockIsland.shiftMonth(12)
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: calGrid.implicitHeight

                WheelHandler {
                    onWheel: event => {
                        if (event.angleDelta.y > 0) clockIsland.shiftMonth(-1);
                        else if (event.angleDelta.y < 0) clockIsland.shiftMonth(1);
                    }
                }

                GridLayout {
                    id: calGrid
                    width: parent.width
                    columns: 7
                    columnSpacing: 4
                    rowSpacing: 4

                    Repeater {
                        model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                        delegate: Text {
                            required property string modelData
                            Layout.preferredWidth: 44
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            color: Theme.cOutline
                            font.family: "DejaVu Sans"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }
                    }

                    Repeater {
                        model: {
                            var y = clockIsland.viewYear;
                            var m = clockIsland.viewMonth;
                            var firstDay = new Date(y, m, 1).getDay();
                            var daysInMonth = new Date(y, m + 1, 0).getDate();
                            var cells = [];
                            for (var i = 0; i < firstDay; i++) cells.push(0);
                            for (var d = 1; d <= daysInMonth; d++) cells.push(d);
                            while (cells.length < 42) cells.push(0);
                            return cells;
                        }
                        delegate: Rectangle {
                            required property int modelData
                            readonly property bool isToday: modelData > 0
                                && clockIsland.viewYear === clockTimer.now.getFullYear()
                                && clockIsland.viewMonth === clockTimer.now.getMonth()
                                && modelData === clockTimer.now.getDate()

                            Layout.preferredWidth: 44
                            Layout.preferredHeight: 36
                            radius: 8
                            color: isToday ? Theme.cPrimary : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: modelData > 0 ? String(modelData) : ""
                                color: isToday ? Theme.cOnPrimary : Theme.cOnSurface
                                font.family: "DejaVu Sans"
                                font.pixelSize: 14
                                font.weight: isToday ? Font.Bold : Font.Normal
                            }
                        }
                    }
                }
            }
        }
    }
}
