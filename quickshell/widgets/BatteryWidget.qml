import Quickshell.Services.UPower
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

    visible: batteryDevice !== null
    text: {
        var b = batteryDevice;
        if (!b) return "";
        var pct = Math.round(b.percentage * 100);
        return "󰁹 " + pct + "%";
    }
}
