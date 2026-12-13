pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: icons

    readonly property var weatherIcons: ({
        "0": "clear_day",
        "1": "clear_day",
        "2": "partly_cloudy_day",
        "3": "cloud",
        "45": "foggy",
        "48": "foggy",
        "51": "rainy",
        "53": "rainy",
        "55": "rainy",
        "56": "rainy",
        "57": "rainy",
        "61": "rainy",
        "63": "rainy",
        "65": "rainy",
        "66": "rainy",
        "67": "rainy",
        "71": "cloudy_snowing",
        "73": "cloudy_snowing",
        "75": "snowing_heavy",
        "77": "cloudy_snowing",
        "80": "rainy",
        "81": "rainy",
        "82": "rainy",
        "85": "cloudy_snowing",
        "86": "snowing_heavy",
        "95": "thunderstorm",
        "96": "thunderstorm",
        "99": "thunderstorm"
    })

    readonly property var networkIcons: [
        "signal_wifi_0_bar",
        "network_wifi_1_bar",
        "network_wifi_2_bar",
        "network_wifi_3_bar",
        "network_wifi"
    ]

    function getVolumeIcon(volume, muted) {
        if (muted || volume <= 0) return "volume_off";
        if (volume >= 0.5) return "volume_up";
        return "volume_down";
    }

    function getMicIcon(volume, muted) {
        if (muted || volume <= 0) return "mic_off";
        return "mic";
    }

    function getNetworkIcon(strength) {
        if (strength === undefined || strength === null || strength < 0) return "wifi_off";
        const idx = Math.max(0, Math.min(4, Math.floor(strength / 25)));
        return networkIcons[idx];
    }

    function getBatteryIcon(pct, charging, plugged) {
        if (charging) return "battery_charging_full";
        if (plugged) return "power";
        if (pct >= 95) return "battery_full";
        if (pct >= 80) return "battery_6_bar";
        if (pct >= 65) return "battery_5_bar";
        if (pct >= 50) return "battery_4_bar";
        if (pct >= 35) return "battery_3_bar";
        if (pct >= 20) return "battery_2_bar";
        if (pct >= 10) return "battery_1_bar";
        return "battery_alert";
    }

    function getWeatherIcon(code) {
        const key = String(code);
        return weatherIcons[key] || "partly_cloudy_day";
    }

    function getBrightnessIcon(pct) {
        if (pct >= 75) return "brightness_7";
        if (pct >= 45) return "brightness_6";
        if (pct >= 20) return "brightness_5";
        return "brightness_4";
    }
}
