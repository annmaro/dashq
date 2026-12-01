import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null
    property var weatherData: ({ ok: false, icon: "󰖐", temp: "--", condition: "Loading...", city: "", country: "", feels_like: "--", humidity: "--", wind: "--", hourly: [], daily: [] })

    implicitWidth: weatherBtn.implicitWidth
    implicitHeight: weatherBtn.implicitHeight

    Process {
        id: weatherProc
        property string args: ""
        command: args !== "" ? ["dashq-weather", args] : ["dashq-weather"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    widget.weatherData = JSON.parse(data);
                } catch (e) {}
            }
        }
        onExited: args = ""
    }

    Timer {
        interval: 300000
        running: true
        repeat: true
        onTriggered: {
            weatherProc.args = "";
            weatherProc.running = true;
        }
    }

    PillButton {
        id: weatherBtn
        barRoot: widget.barRoot
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.25)
        fg: Theme.cOnSurface
        fontWeight: Font.Normal
        fontFamily: "JetBrainsMono Nerd Font"
        hoverPopupName: "weather"
        text: (widget.weatherData.icon || "󰖐") + " " + (widget.weatherData.temp !== undefined ? widget.weatherData.temp : "--") + "°C"
        onClicked: if (widget.barRoot) widget.barRoot.togglePopup("weather")
    }

    BarPopup {
        barRoot: widget.barRoot
        anchorItem: weatherBtn
        popupName: "weather"

        ColumnLayout {
            spacing: 14
            Layout.preferredWidth: 380

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: {
                        var c = widget.weatherData.city || "";
                        var co = widget.weatherData.country || "";
                        if (Config.weatherHideCity) {
                            return co !== "" ? ("󰍎 " + co) : "󰍎 dashq-weather";
                        }
                        if (c !== "" && co !== "") return "󰍎 " + c + ", " + co;
                        if (c !== "") return "󰍎 " + c;
                        if (co !== "") return "󰍎 " + co;
                        return "󰍎 dashq-weather";
                    }
                    color: Theme.cPrimary
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                PillButton {
                    barRoot: widget.barRoot
                    text: "󰑐"
                    fontFamily: "JetBrainsMono Nerd Font"
                    fontSize: 15
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)
                    border.width: 1
                    radius: 8
                    implicitWidth: 34
                    implicitHeight: 28
                    onClicked: {
                        weatherProc.args = "--refresh";
                        weatherProc.running = true;
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                Text {
                    text: widget.weatherData.icon || "󰖐"
                    color: Theme.cPrimary
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 52
                }

                ColumnLayout {
                    spacing: 3
                    Text {
                        text: (widget.weatherData.temp !== undefined ? widget.weatherData.temp : "--") + "°C"
                        color: Theme.cOnSurface
                        font.family: "DejaVu Sans"
                        font.pixelSize: 28
                        font.weight: Font.Bold
                    }
                    Text {
                        text: widget.weatherData.condition || "Unavailable"
                        color: Theme.cOutline
                        font.family: "DejaVu Sans"
                        font.pixelSize: 14
                    }
                }

                Item { Layout.fillWidth: true }

                ColumnLayout {
                    spacing: 4
                    Text {
                        text: "Feels " + (widget.weatherData.feels_like !== undefined ? widget.weatherData.feels_like : "--") + "°C"
                        color: Theme.cOnSurface
                        font.family: "DejaVu Sans"
                        font.pixelSize: 13
                    }
                    Text {
                        text: "󰖎 " + (widget.weatherData.humidity !== undefined ? widget.weatherData.humidity : "--") + "%"
                        color: Theme.cOnSurface
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                    }
                    Text {
                        text: "󰖝 " + (widget.weatherData.wind !== undefined ? widget.weatherData.wind : "--") + " km/h"
                        color: Theme.cOnSurface
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                    }
                }
            }

            Rectangle {
                visible: (widget.weatherData.hourly || []).length > 0
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
            }

            RowLayout {
                visible: (widget.weatherData.hourly || []).length > 0
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: widget.weatherData.hourly || []
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.time || ""
                            color: Theme.cOutline
                            font.family: "DejaVu Sans"
                            font.pixelSize: 12
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.icon || "󰖐"
                            color: Theme.cPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 20
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.temp + "°"
                            color: Theme.cOnSurface
                            font.family: "DejaVu Sans"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            Rectangle {
                visible: (widget.weatherData.daily || []).length > 0
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
            }

            ColumnLayout {
                visible: (widget.weatherData.daily || []).length > 0
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: widget.weatherData.daily || []
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            Layout.preferredWidth: 60
                            text: modelData.day || ""
                            color: Theme.cOnSurface
                            font.family: "DejaVu Sans"
                            font.pixelSize: 13
                            font.weight: modelData.day === "Today" ? Font.Bold : Font.Normal
                        }
                        Text {
                            text: modelData.icon || "󰖐"
                            color: Theme.cPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 18
                        }
                        Text {
                            text: modelData.pop + "%"
                            color: Theme.cOutline
                            font.family: "DejaVu Sans"
                            font.pixelSize: 12
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: modelData.min + "° / " + modelData.max + "°"
                            color: Theme.cOnSurface
                            font.family: "DejaVu Sans"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
