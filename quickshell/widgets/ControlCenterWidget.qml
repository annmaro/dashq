import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null

    // Live system state
    property string userName: "user"
    property string userIcon: ""
    property string hostName: "linux"
    property string desktopName: "mango"
    property string uptimeStr: "up 0m"
    property int brightnessPct: 50
    property bool wifiEnabled: false
    property string wifiSsid: ""
    property string wifiSignal: ""
    property bool btEnabled: false
    property string btDevice: ""
    property bool dndActive: false
    property bool nightModeActive: false
    property string vpnName: ""
    property string diskText: "N/A"
    property bool jsonExported: false

    // Audio via Pipewire
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }
    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property bool sinkMuted: audioSink && audioSink.audio ? audioSink.audio.muted : false
    readonly property int sinkVolPct: audioSink && audioSink.audio ? Math.round(audioSink.audio.volume * 100) : 0
    readonly property string sinkName: {
        if (!audioSink) return "Audio Output";
        return audioSink.description || audioSink.nickname || audioSink.name || "Speakers";
    }

    readonly property var audioSource: Pipewire.defaultAudioSource
    readonly property bool sourceMuted: audioSource && audioSource.audio ? audioSource.audio.muted : false
    readonly property int sourceVolPct: audioSource && audioSource.audio ? Math.round(audioSource.audio.volume * 100) : 0
    readonly property string sourceName: {
        if (!audioSource) return "Microphone";
        return audioSource.description || audioSource.nickname || audioSource.name || "Microphone";
    }

    readonly property var defaultCards: Config.controlCenterLayout

    property var cardLayout: []
    property var placedRects: []
    property int gridRows: 4
    property string draggingCardId: ""
    property string resizingCardId: ""

    readonly property var cardIds: {
        var ids = [];
        for (var i = 0; i < defaultCards.length; i++) ids.push(defaultCards[i].id);
        return ids;
    }

    function findCardIndex(cid) {
        for (var i = 0; i < cardLayout.length; i++) {
            if (cardLayout[i].id === cid) return i;
        }
        return -1;
    }

    implicitWidth: ccBtn.implicitWidth
    implicitHeight: ccBtn.implicitHeight

    function refreshStatus() {
        if (!statusProc.running) statusProc.running = true;
    }

    function cloneLayout(arr) {
        var out = [];
        for (var i = 0; i < arr.length; i++) {
            out.push({ id: arr[i].id, spanW: arr[i].spanW, spanH: arr[i].spanH });
        }
        return out;
    }

    function sanitizeLayout(loaded) {
        var validIds = {};
        for (var i = 0; i < defaultCards.length; i++) {
            validIds[defaultCards[i].id] = defaultCards[i];
        }
        var seen = {};
        var result = [];
        if (Array.isArray(loaded)) {
            for (var j = 0; j < loaded.length; j++) {
                var item = loaded[j];
                if (item && validIds[item.id] && !seen[item.id]) {
                    seen[item.id] = true;
                    var sw = Math.max(1, Math.min(4, parseInt(item.spanW) || 2));
                    var sh = Math.max(1, Math.min(2, parseInt(item.spanH) || 1));
                    result.push({ id: item.id, spanW: sw, spanH: sh });
                }
            }
        }
        for (var k = 0; k < defaultCards.length; k++) {
            if (!seen[defaultCards[k].id]) {
                result.push({
                    id: defaultCards[k].id,
                    spanW: defaultCards[k].spanW,
                    spanH: defaultCards[k].spanH
                });
            }
        }
        return result;
    }

    function recomputeGrid() {
        var cols = 4;
        var occupied = [];
        var rects = [];
        var maxRow = 0;

        function isFree(r, c, sw, sh) {
            if (c + sw > cols) return false;
            for (var dr = 0; dr < sh; dr++) {
                while (occupied.length <= r + dr) {
                    occupied.push([false, false, false, false]);
                }
                for (var dc = 0; dc < sw; dc++) {
                    if (occupied[r + dr][c + dc]) return false;
                }
            }
            return true;
        }

        function occupy(r, c, sw, sh) {
            for (var dr = 0; dr < sh; dr++) {
                while (occupied.length <= r + dr) {
                    occupied.push([false, false, false, false]);
                }
                for (var dc = 0; dc < sw; dc++) {
                    occupied[r + dr][c + dc] = true;
                }
            }
            if (r + sh > maxRow) maxRow = r + sh;
        }

        for (var i = 0; i < cardLayout.length; i++) {
            var card = cardLayout[i];
            var sw = Math.max(1, Math.min(cols, card.spanW));
            var sh = Math.max(1, Math.min(2, card.spanH));
            var placed = false;
            for (var r = 0; !placed; r++) {
                for (var c = 0; c <= cols - sw; c++) {
                    if (isFree(r, c, sw, sh)) {
                        occupy(r, c, sw, sh);
                        rects.push({ row: r, col: c, spanW: sw, spanH: sh });
                        placed = true;
                        break;
                    }
                }
            }
        }

        placedRects = rects;
        gridRows = Math.max(1, maxRow);
    }

    function saveLayout() {
        saveLayoutProc.command = ["dashq-controlcenter", "layout-save", JSON.stringify(cardLayout)];
        saveLayoutProc.running = true;
    }

    function exportLayoutJson() {
        exportLayoutProc.command = ["dashq-controlcenter", "layout-export", JSON.stringify(cardLayout)];
        exportLayoutProc.running = true;
    }

    function resetLayout() {
        cardLayout = cloneLayout(defaultCards);
        recomputeGrid();
        saveLayout();
    }

    function moveCard(fromIdx, toIdx) {
        if (fromIdx === toIdx || fromIdx < 0 || toIdx < 0 || fromIdx >= cardLayout.length || toIdx >= cardLayout.length) return;
        var next = cloneLayout(cardLayout);
        var item = next.splice(fromIdx, 1)[0];
        next.splice(toIdx, 0, item);
        cardLayout = next;
        recomputeGrid();
    }

    function resizeCard(idx, sw, sh) {
        if (idx < 0 || idx >= cardLayout.length) return;
        if (cardLayout[idx].spanW === sw && cardLayout[idx].spanH === sh) return;
        var next = cloneLayout(cardLayout);
        next[idx].spanW = sw;
        next[idx].spanH = sh;
        cardLayout = next;
        recomputeGrid();
    }

    function cardMeta(cardId) {
        switch (cardId) {
            case "wifi":
                var sig = parseInt(wifiSignal);
                var wIcon = "󰤭";
                if (wifiEnabled) {
                    if (wifiSsid === "") wIcon = "󰤯";
                    else if (!isNaN(sig)) wIcon = sig >= 75 ? "󰤨" : (sig >= 50 ? "󰤥" : (sig >= 25 ? "󰤢" : "󰤟"));
                    else wIcon = "󰤨";
                }
                return {
                    icon: wIcon,
                    title: wifiSsid !== "" ? wifiSsid : (wifiEnabled ? "Not connected" : "Wi-Fi Off"),
                    subtitle: wifiSsid !== "" ? (wifiSignal !== "" ? ("Signal " + wifiSignal + "%") : "Connected") : (wifiEnabled ? "Select network" : "Disabled"),
                    active: wifiEnabled
                };
            case "audio_out":
                return {
                    icon: sinkMuted ? "󰝟" : (sinkVolPct >= 50 ? "󰕾" : (sinkVolPct > 0 ? "󰖀" : "󰕿")),
                    title: sinkName,
                    subtitle: sinkMuted ? "Muted" : (sinkVolPct + "%"),
                    active: !sinkMuted
                };
            case "bluetooth":
                return {
                    icon: btEnabled ? (btDevice !== "" ? "󰂱" : "󰂯") : "󰂲",
                    title: btEnabled ? "Enabled" : "Disabled",
                    subtitle: btEnabled ? (btDevice !== "" ? btDevice : "No devices") : "Bluetooth Off",
                    active: btEnabled
                };
            case "audio_in":
                return {
                    icon: sourceMuted ? "󰍭" : "󰍬",
                    title: sourceName,
                    subtitle: sourceMuted ? "Muted" : (sourceVolPct + "%"),
                    active: !sourceMuted
                };
            case "dnd":
                return {
                    icon: dndActive ? "󰍷" : "󰂛",
                    title: "Do Not Disturb",
                    subtitle: dndActive ? "Silenced" : "Off",
                    active: dndActive
                };
            case "nightmode":
                return {
                    icon: "󰔎",
                    title: "Dark Mode",
                    subtitle: nightModeActive ? "On (3800K)" : "Off (6500K)",
                    active: nightModeActive
                };
            case "vpn":
                return {
                    icon: "󰌆",
                    title: "VPN",
                    subtitle: vpnName !== "" ? vpnName : "Disconnected",
                    active: vpnName !== ""
                };
            case "disk":
                return {
                    icon: "󰋊",
                    title: "/",
                    subtitle: diskText,
                    active: false
                };
            default:
                return { icon: "󰒓", title: cardId, subtitle: "", active: false };
        }
    }

    function triggerCardAction(cardId) {
        switch (cardId) {
            case "wifi":
                runAction(["dashq-controlcenter", "toggle-wifi"]);
                break;
            case "audio_out":
                if (audioSink && audioSink.audio) audioSink.audio.muted = !audioSink.audio.muted;
                break;
            case "bluetooth":
                runAction(["dashq-controlcenter", "toggle-bt"]);
                break;
            case "audio_in":
                if (audioSource && audioSource.audio) audioSource.audio.muted = !audioSource.audio.muted;
                break;
            case "dnd":
                dndActive = !dndActive;
                runAction(["dashq-controlcenter", "toggle-dnd"]);
                break;
            case "nightmode":
                nightModeActive = !nightModeActive;
                runAction(["dashq-controlcenter", "toggle-night"]);
                break;
            case "vpn":
                runVpnToggle();
                break;
            case "disk":
                Quickshell.execDetached(["thunar", "/"]);
                if (barRoot) barRoot.activePopup = "";
                break;
        }
    }

    function triggerCardSecondaryAction(cardId) {
        if (cardId === "wifi" || cardId === "vpn") {
            Quickshell.execDetached(["footclient", "-e", "wlctl"]);
            if (barRoot) barRoot.activePopup = "";
        } else if (cardId === "disk") {
            Quickshell.execDetached(["footclient", "-e", "btop"]);
            if (barRoot) barRoot.activePopup = "";
        }
    }

    function runAction(cmd) {
        actionProc.command = cmd;
        actionProc.running = true;
    }

    function runVpnToggle() {
        vpnProc.running = true;
    }

    Component.onCompleted: {
        cardLayout = cloneLayout(defaultCards);
        recomputeGrid();
        loadLayoutProc.running = true;
        refreshStatus();
    }

    Connections {
        target: widget.barRoot
        function onPopupOpened(name) {
            if (name === "controlcenter") widget.refreshStatus();
        }
    }

    Timer {
        interval: 2500
        running: ccPopup.isOpen
        repeat: true
        onTriggered: widget.refreshStatus()
    }

    Process {
        id: statusProc
        command: ["dashq-controlcenter", "status"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    var s = JSON.parse(data);
                    widget.userName = s.user || "user";
                    widget.userIcon = s.userIcon || "";
                    widget.hostName = s.host || "linux";
                    widget.desktopName = s.desktop || "mango";
                    widget.uptimeStr = s.uptime || "up 0m";
                    if (typeof s.brightness === "number") {
                        widget.brightnessPct = s.brightness;
                        AppState.saveBrightness(s.brightness);
                    }
                    widget.wifiEnabled = !!s.wifiEnabled;
                    widget.wifiSsid = s.wifiSsid || "";
                    widget.wifiSignal = s.wifiSignal || "";
                    widget.btEnabled = !!s.btEnabled;
                    widget.btDevice = s.btDevice || "";
                    widget.dndActive = !!s.dnd;
                    widget.nightModeActive = !!s.nightMode;
                    widget.vpnName = s.vpnName || "";
                    widget.diskText = s.diskText || "N/A";
                } catch (e) {}
            }
        }
    }

    Process {
        id: actionProc
        running: false
        onExited: refreshDelayTimer.restart()
    }

    Process {
        id: vpnProc
        command: ["dashq-controlcenter", "toggle-vpn"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                if (data.trim() === "NO_VPN") {
                    Quickshell.execDetached(["footclient", "-e", "wlctl"]);
                    if (widget.barRoot) widget.barRoot.activePopup = "";
                }
            }
        }
        onExited: refreshDelayTimer.restart()
    }

    Timer {
        id: refreshDelayTimer
        interval: 250
        repeat: false
        onTriggered: widget.refreshStatus()
    }

    Process {
        id: loadLayoutProc
        command: ["dashq-controlcenter", "layout-get"]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    var parsed = JSON.parse(data);
                    if (Array.isArray(parsed) && parsed.length > 0) {
                        widget.cardLayout = widget.sanitizeLayout(parsed);
                        widget.recomputeGrid();
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: saveLayoutProc
        running: false
    }

    Process {
        id: exportLayoutProc
        running: false
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                widget.jsonExported = true;
                jsonToastTimer.restart();
            }
        }
    }

    Timer {
        id: jsonToastTimer
        interval: 2000
        repeat: false
        onTriggered: widget.jsonExported = false
    }

    property real lastZeditorLaunchMs: 0
    function openZeditor() {
        var now = Date.now();
        if (now - lastZeditorLaunchMs < 1000) return;
        lastZeditorLaunchMs = now;
        Quickshell.execDetached(["zeditor"]);
        if (barRoot) barRoot.activePopup = "";
    }

    PillButton {
        id: ccBtn
        barRoot: widget.barRoot
        iconName: "tune"
        iconSize: 19
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.18)
        fg: Theme.cPrimary
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                widget.openZeditor();
            } else if (widget.barRoot) {
                widget.barRoot.togglePopup("controlcenter");
            }
        }
    }

    BarPopup {
        id: ccPopup
        barRoot: widget.barRoot
        anchorItem: ccBtn
        popupName: "controlcenter"
        islandRadius: 22

        ColumnLayout {
            Layout.preferredWidth: 440
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Item {
                    width: 48
                    height: 48

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: 24
                        color: Theme.cSurfaceHigh
                        border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.3)
                        border.width: 1

                        Image {
                            id: userAvatarImg
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            source: widget.userIcon ? ("file://" + widget.userIcon) : ""
                            visible: status === Image.Ready
                            asynchronous: true
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: userAvatarImg.status !== Image.Ready
                            text: "󰀄"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 22
                            color: Theme.cOnSurfaceVar
                        }
                    }

                    Rectangle {
                        width: 18
                        height: 18
                        radius: 9
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        color: Theme.cSurfaceHighest
                        border.color: Theme.cSurfaceLow
                        border.width: 2

                        Text {
                            anchors.centerIn: parent
                            text: ""
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            color: Theme.cPrimary
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: widget.userName + " @ " + widget.hostName
                        color: Theme.cOnSurface
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        spacing: 8
                        Text {
                            text: "󱂬 " + widget.desktopName
                            color: Theme.cOnSurfaceVar
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                        Text {
                            text: "󰥔 " + widget.uptimeStr
                            color: Theme.cOnSurfaceVar
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                    }
                }

                RowLayout {
                    spacing: 8

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 19
                        color: gearMa.containsMouse ? Theme.cSurfaceHighest : Theme.cSurfaceHigh
                        scale: gearMa.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            color: Theme.cPrimary
                        }

                        MouseArea {
                            id: gearMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: widget.openZeditor()
                        }
                    }

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 19
                        color: lockMa.containsMouse ? Theme.cSurfaceHighest : Theme.cSurfaceHigh
                        scale: lockMa.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰌾"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                            color: Theme.cPrimary
                        }

                        MouseArea {
                            id: lockMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (widget.barRoot && typeof widget.barRoot.lockScreen === "function") {
                                    widget.barRoot.lockScreen();
                                } else {
                                    Quickshell.execDetached(["dashq-lock", "--force"]);
                                    if (widget.barRoot) widget.barRoot.activePopup = "";
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 19
                        color: powerMa.containsMouse ? Theme.cSurfaceHighest : Theme.cSurfaceHigh
                        scale: powerMa.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰐥"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            color: Theme.cError
                        }

                        MouseArea {
                            id: powerMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["fuzzel-logout"]);
                                if (widget.barRoot) widget.barRoot.activePopup = "";
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 17
                        color: brightIconMa.containsMouse ? Theme.cSurfaceHighest : Theme.cSurfaceHigh

                        Text {
                            anchors.centerIn: parent
                            text: widget.brightnessPct > 66 ? "󰃠" : (widget.brightnessPct > 33 ? "󰃟" : "󰃞")
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                            color: Theme.cOnSurface
                        }

                        MouseArea {
                            id: brightIconMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var target = widget.brightnessPct < 50 ? 100 : 30;
                                widget.brightnessPct = target;
                                Quickshell.execDetached(["brightnessctl", "set", target + "%"]);
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        height: 26

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 18
                            radius: 9
                            color: Theme.cSurfaceHighest

                            Rectangle {
                                width: Math.max(12, Math.min(parent.width, parent.width * (widget.brightnessPct / 100.0)))
                                height: parent.height
                                radius: 9
                                color: Theme.cPrimary
                            }
                        }

                        Rectangle {
                            width: 4
                            height: 24
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width, parent.width * (widget.brightnessPct / 100.0) - width / 2))
                            color: Theme.cOnSurface
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            function applyBright(mx) {
                                var pct = Math.round(Math.max(5, Math.min(100, (mx / width) * 100)));
                                widget.brightnessPct = pct;
                                Quickshell.execDetached(["brightnessctl", "set", pct + "%"]);
                            }
                            onPressed: mouse => applyBright(mouse.x)
                            onPositionChanged: mouse => { if (pressed) applyBright(mouse.x); }
                            onWheel: wheel => {
                                var delta = wheel.angleDelta.y > 0 ? 5 : -5;
                                var pct = Math.max(5, Math.min(100, widget.brightnessPct + delta));
                                widget.brightnessPct = pct;
                                Quickshell.execDetached(["brightnessctl", "set", pct + "%"]);
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 17
                        color: volIconMa.containsMouse ? Theme.cSurfaceHighest : Theme.cSurfaceHigh

                        Text {
                            anchors.centerIn: parent
                            text: widget.sinkMuted ? "󰝟" : (widget.sinkVolPct >= 50 ? "󰕾" : (widget.sinkVolPct > 0 ? "󰖀" : "󰕿"))
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                            color: widget.sinkMuted ? Theme.cOnSurfaceVar : Theme.cOnSurface
                        }

                        MouseArea {
                            id: volIconMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (widget.audioSink && widget.audioSink.audio) {
                                    widget.audioSink.audio.muted = !widget.audioSink.audio.muted;
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        height: 26

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 18
                            radius: 9
                            color: Theme.cSurfaceHighest

                            Rectangle {
                                width: Math.max(12, Math.min(parent.width, parent.width * Math.min(1.0, widget.sinkVolPct / 100.0)))
                                height: parent.height
                                radius: 9
                                color: widget.sinkMuted ? Theme.cOutline : Theme.cPrimary
                            }
                        }

                        Rectangle {
                            width: 4
                            height: 24
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width, parent.width * Math.min(1.0, widget.sinkVolPct / 100.0) - width / 2))
                            color: Theme.cOnSurface
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            function applyVol(mx) {
                                if (!widget.audioSink || !widget.audioSink.audio) return;
                                var ratio = Math.max(0.0, Math.min(1.0, mx / width));
                                widget.audioSink.audio.volume = ratio;
                            }
                            onPressed: mouse => applyVol(mouse.x)
                            onPositionChanged: mouse => { if (pressed) applyVol(mouse.x); }
                            onWheel: wheel => {
                                if (!widget.audioSink || !widget.audioSink.audio) return;
                                var delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                                widget.audioSink.audio.volume = Math.max(0.0, Math.min(1.0, widget.audioSink.audio.volume + delta));
                            }
                        }
                    }
                }
            }

            Item {
                id: dashGrid
                Layout.fillWidth: true
                readonly property int cols: 4
                readonly property int gap: 8
                readonly property real unitW: (width - gap * (cols - 1)) / cols
                readonly property int rowH: 62
                implicitHeight: widget.gridRows * rowH + Math.max(0, widget.gridRows - 1) * gap

                Repeater {
                    model: widget.cardIds

                    delegate: Rectangle {
                        id: card
                        required property string modelData
                        readonly property string cardId: modelData
                        readonly property int layoutIdx: {
                            var _dep = widget.cardLayout;
                            return widget.findCardIndex(cardId);
                        }
                        readonly property var layoutItem: (layoutIdx >= 0 && layoutIdx < widget.cardLayout.length)
                            ? widget.cardLayout[layoutIdx] : { id: cardId, spanW: 2, spanH: 1 }
                        readonly property var rectInfo: (layoutIdx >= 0 && layoutIdx < widget.placedRects.length)
                            ? widget.placedRects[layoutIdx] : { row: 0, col: 0, spanW: 2, spanH: 1 }
                        readonly property var meta: widget.cardMeta(cardId)
                        readonly property bool isDragging: widget.draggingCardId === cardId
                        readonly property bool isResizing: widget.resizingCardId === cardId
                        readonly property bool isCompact: layoutItem.spanW === 1 && layoutItem.spanH === 1
                        readonly property bool fillActive: isCompact && meta.active

                        readonly property real targetX: rectInfo.col * (dashGrid.unitW + dashGrid.gap)
                        readonly property real targetY: rectInfo.row * (dashGrid.rowH + dashGrid.gap)
                        readonly property real targetW: rectInfo.spanW * dashGrid.unitW + (rectInfo.spanW - 1) * dashGrid.gap
                        readonly property real targetH: rectInfo.spanH * dashGrid.rowH + (rectInfo.spanH - 1) * dashGrid.gap

                        x: isDragging ? dragX : targetX
                        y: isDragging ? dragY : targetY
                        width: targetW
                        height: targetH
                        z: isDragging || isResizing ? 50 : 1
                        radius: Math.min(width, height) / 2

                        property real dragX: 0
                        property real dragY: 0

                        color: fillActive
                            ? (cardMa.containsMouse ? Qt.lighter(Theme.cPrimary, 1.08) : Theme.cPrimary)
                            : (cardMa.containsMouse ? Theme.cSurfaceHigh : Theme.cSurfaceLow)
                        border.color: (isDragging || isResizing)
                            ? Theme.cPrimary
                            : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.22)
                        border.width: (isDragging || isResizing) ? 2 : 1
                        scale: isDragging ? 1.03 : 1.0

                        Behavior on x {
                            enabled: !card.isDragging
                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                        }
                        Behavior on y {
                            enabled: !card.isDragging
                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                        }
                        Behavior on width {
                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                        }
                        Behavior on height {
                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                        }
                        Behavior on scale {
                            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                        }

                        Text {
                            visible: card.isCompact
                            anchors.centerIn: parent
                            text: card.meta.icon
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 22
                            color: card.fillActive
                                ? Theme.cOnPrimary
                                : (card.meta.active ? Theme.cPrimary : Theme.cOnSurfaceVar)
                        }

                        RowLayout {
                            visible: !card.isCompact
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 14
                            spacing: 10

                            Rectangle {
                                width: 38
                                height: 38
                                radius: width / 2
                                color: card.meta.active ? Theme.cPrimary : Theme.cSurfaceHigh

                                Text {
                                    anchors.centerIn: parent
                                    text: card.meta.icon
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 18
                                    color: card.meta.active ? Theme.cOnPrimary : Theme.cOnSurfaceVar
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: card.meta.title
                                    color: Theme.cOnSurface
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: card.meta.subtitle
                                    color: Theme.cOnSurfaceVar
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        MouseArea {
                            id: cardMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: card.isDragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                            property real pressX: 0
                            property real pressY: 0
                            property real origCardX: 0
                            property real origCardY: 0
                            property bool didDrag: false

                            onPressed: mouse => {
                                var pt = mapToItem(dashGrid, mouse.x, mouse.y);
                                pressX = pt.x;
                                pressY = pt.y;
                                origCardX = card.x;
                                origCardY = card.y;
                                didDrag = false;
                            }

                            onPositionChanged: mouse => {
                                if (!pressed) return;
                                var pt = mapToItem(dashGrid, mouse.x, mouse.y);
                                var dx = pt.x - pressX;
                                var dy = pt.y - pressY;
                                if (!didDrag && (Math.abs(dx) > 8 || Math.abs(dy) > 8)) {
                                    didDrag = true;
                                    widget.draggingCardId = card.cardId;
                                }
                                if (didDrag) {
                                    card.dragX = origCardX + dx;
                                    card.dragY = origCardY + dy;
                                    var cx = card.dragX + card.width / 2;
                                    var cy = card.dragY + card.height / 2;
                                    var myIdx = card.layoutIdx;
                                    for (var j = 0; j < widget.placedRects.length; j++) {
                                        if (j === myIdx) continue;
                                        var r = widget.placedRects[j];
                                        var rx = r.col * (dashGrid.unitW + dashGrid.gap);
                                        var ry = r.row * (dashGrid.rowH + dashGrid.gap);
                                        var rw = r.spanW * dashGrid.unitW + (r.spanW - 1) * dashGrid.gap;
                                        var rh = r.spanH * dashGrid.rowH + (r.spanH - 1) * dashGrid.gap;
                                        if (cx >= rx && cx <= rx + rw && cy >= ry && cy <= ry + rh) {
                                            widget.moveCard(myIdx, j);
                                            break;
                                        }
                                    }
                                }
                            }

                            onReleased: mouse => {
                                if (didDrag) {
                                    widget.draggingCardId = "";
                                    widget.saveLayout();
                                } else if (mouse.button === Qt.LeftButton) {
                                    widget.triggerCardAction(card.cardId);
                                } else if (mouse.button === Qt.RightButton) {
                                    widget.triggerCardSecondaryAction(card.cardId);
                                }
                                didDrag = false;
                            }

                            onWheel: wheel => {
                                var delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                                if (card.cardId === "audio_out" && widget.audioSink && widget.audioSink.audio) {
                                    widget.audioSink.audio.volume = Math.max(0.0, Math.min(1.0, widget.audioSink.audio.volume + delta));
                                } else if (card.cardId === "audio_in" && widget.audioSource && widget.audioSource.audio) {
                                    widget.audioSource.audio.volume = Math.max(0.0, Math.min(1.0, widget.audioSource.audio.volume + delta));
                                }
                            }
                        }

                        Item {
                            id: resizeHandle
                            width: 18
                            height: 18
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 6
                            z: 10
                            opacity: (resizeMa.containsMouse || cardMa.containsMouse || card.isResizing) ? 0.85 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: "󰩨"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                color: card.fillActive ? Theme.cOnPrimary : Theme.cOnSurfaceVar
                            }

                            MouseArea {
                                id: resizeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.SizeFDiagCursor

                                property real startGx: 0
                                property real startGy: 0
                                property real startW: 0
                                property real startH: 0

                                onPressed: mouse => {
                                    var pt = mapToItem(dashGrid, mouse.x, mouse.y);
                                    startGx = pt.x;
                                    startGy = pt.y;
                                    startW = card.width;
                                    startH = card.height;
                                    widget.resizingCardId = card.cardId;
                                }

                                onPositionChanged: mouse => {
                                    if (!pressed) return;
                                    var pt = mapToItem(dashGrid, mouse.x, mouse.y);
                                    var nw = startW + (pt.x - startGx);
                                    var nh = startH + (pt.y - startGy);
                                    var sw = Math.max(1, Math.min(4, Math.round((nw + dashGrid.gap) / (dashGrid.unitW + dashGrid.gap))));
                                    var sh = Math.max(1, Math.min(2, Math.round((nh + dashGrid.gap) / (dashGrid.rowH + dashGrid.gap))));
                                    widget.resizeCard(card.layoutIdx, sw, sh);
                                }

                                onReleased: {
                                    widget.resizingCardId = "";
                                    widget.saveLayout();
                                }
                            }
                        }
                    }
                }
            }

            // Footer: hint + JSON export button + Reset
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "Drag cards to reorder • Drag corner to resize"
                    color: Theme.cOnSurfaceVar
                    font.pixelSize: 10
                    opacity: 0.7
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitWidth: jsonBtnText.implicitWidth + 14
                    implicitHeight: 22
                    radius: height / 2
                    color: jsonMa.containsMouse ? Theme.cSurfaceHighest : Theme.cSurfaceHigh
                    border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)
                    border.width: 1

                    Text {
                        id: jsonBtnText
                        anchors.centerIn: parent
                        text: widget.jsonExported ? "Copied JSON!" : "JSON"
                        color: widget.jsonExported ? Theme.cSecondary : Theme.cPrimary
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: jsonMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: widget.exportLayoutJson()
                    }
                }

                Text {
                    text: "Reset"
                    color: resetMa.containsMouse ? Theme.cPrimary : Theme.cOnSurfaceVar
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    opacity: resetMa.containsMouse ? 1.0 : 0.7

                    MouseArea {
                        id: resetMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: widget.resetLayout()
                    }
                }
            }
        }
    }
}
