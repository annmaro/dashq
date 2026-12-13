import QtQuick
import Quickshell.Services.UPower
import "../Common"
import "../components"

PillButton {
    id: widget

    readonly property var batteryDevice: {
        var devs = UPower.devices.values;
        for (var i = 0; i < devs.length; i++) {
            if (devs[i].isLaptopBattery && devs[i].isPresent) {
                return devs[i];
            }
        }
        return null;
    }
    readonly property int pct: batteryDevice ? Math.round(batteryDevice.percentage * 100) : 0
    readonly property bool charging: batteryDevice ? (batteryDevice.state === UPowerDeviceState.Charging) : false

    visible: batteryDevice !== null
    iconName: Icons.getBatteryIcon(pct, charging, false)
    text: pct + "%"
    bg: "transparent"
    hoverBg: Qt.rgba(Theme.cSecondary.r, Theme.cSecondary.g, Theme.cSecondary.b, 0.18)
    fg: pct <= 15 && !charging ? Theme.cError : Theme.cSecondary
}
