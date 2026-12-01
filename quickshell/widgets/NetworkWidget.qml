import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null

    property bool wifiEnabled: false
    property bool ethernetConnected: false
    property string ethernetName: ""
    property string activeSsid: ""
    property int activeSignal: 0
    property string ipAddress: ""
    property var networks: []

    property bool scanning: false
    property bool connecting: false
    property string authSsid: ""
    property string errorMsg: ""

    implicitWidth: netBtn.implicitWidth
    implicitHeight: netBtn.implicitHeight

    function signalIcon(sig, enabled, connected) {
        if (!enabled) return "󰤭";
        if (!connected && sig <= 0) return "󰤯";
        if (sig >= 75) return "󰤨";
        if (sig >= 50) return "󰤥";
        if (sig >= 25) return "󰤢";
        return "󰤟";
    }

    function applyStatus(data) {
        try {
            var s = JSON.parse(data);
            widget.wifiEnabled = !!s.wifiEnabled;
            widget.ethernetConnected = !!s.ethernetConnected;
            widget.ethernetName = s.ethernetName || "";
            widget.activeSsid = s.ssid || "";
            widget.activeSignal = s.signal || 0;
            widget.ipAddress = s.ip || "";
            if (Array.isArray(s.networks)) widget.networks = s.networks;
        } catch (e) {}
    }

    function refresh() {
        if (!statusProc.running) statusProc.running = true;
    }

    function scan() {
        if (scanning) return;
        scanning = true;
        errorMsg = "";
        scanProc.running = true;
    }

    function connectTo(ssid, password) {
        if (connecting) return;
        connecting = true;
        errorMsg = "";
        connectProc.command = password !== ""
            ? ["dashq-network", "connect", ssid, password]
            : ["dashq-network", "connect", ssid];
        connectProc.running = true;
    }

    Component.onCompleted: refresh()

    Connections {
        target: widget.barRoot
        function onPopupOpened(name) {
            if (name === "network") {
                widget.errorMsg = "";
                widget.refresh();
            }
        }
    }

    Timer {
        interval: netPopup.isOpen ? 4000 : 10000
        running: true
        repeat: true
        onTriggered: widget.refresh()
    }

    Process {
        id: statusProc
        command: ["dashq-network", "status"]
        running: false
        stdout: SplitParser {
            onRead: data => widget.applyStatus(data)
        }
    }

    Process {
        id: scanProc
        command: ["dashq-network", "scan"]
        running: false
        stdout: SplitParser {
            onRead: data => widget.applyStatus(data)
        }
        onExited: widget.scanning = false
    }

    Process {
        id: toggleProc
        command: ["dashq-network", "toggle-wifi"]
        running: false
        stdout: SplitParser {
            onRead: data => widget.applyStatus(data)
        }
    }

    Process {
        id: disconnectProc
        command: ["dashq-network", "disconnect"]
        running: false
        stdout: SplitParser {
            onRead: data => widget.applyStatus(data)
        }
    }

    Process {
        id: forgetProc
        running: false
        stdout: SplitParser {
            onRead: data => widget.applyStatus(data)
        }
    }

    Process {
        id: connectProc
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    var res = JSON.parse(data);
                    if (res.ok) {
                        widget.authSsid = "";
                        widget.errorMsg = "";
                        passwordInput.text = "";
                    } else {
                        widget.errorMsg = res.error || "Connection failed";
                    }
                } catch (e) {}
            }
        }
        onExited: {
            widget.connecting = false;
            widget.refresh();
        }
    }

    PillButton {
        id: netBtn
        barRoot: widget.barRoot
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.25)
        fg: Theme.cOnSurface
        fontWeight: Font.Normal
        fontFamily: "JetBrainsMono Nerd Font"
        text: widget.ethernetConnected
            ? "󰈀"
            : widget.signalIcon(widget.activeSignal, widget.wifiEnabled, widget.activeSsid !== "")
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                Quickshell.execDetached(["footclient", "-e", "nmtui"]);
                if (widget.barRoot) widget.barRoot.activePopup = "";
            } else if (widget.barRoot) {
                widget.barRoot.togglePopup("network");
            }
        }
    }

    BarPopup {
        id: netPopup
        barRoot: widget.barRoot
        anchorItem: netBtn
        popupName: "network"
        islandRadius: 20

        ColumnLayout {
            Layout.preferredWidth: 340
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Network"
                    color: Theme.cOnSurface
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    Layout.fillWidth: true
                }

                PillButton {
                    barRoot: widget.barRoot
                    text: widget.wifiEnabled ? "Wi-Fi On" : "Wi-Fi Off"
                    fontSize: 11
                    fontWeight: Font.DemiBold
                    bg: widget.wifiEnabled ? Theme.cPrimary : Theme.cSurfaceHigh
                    fg: widget.wifiEnabled ? Theme.cOnPrimary : Theme.cOnSurfaceVar
                    radius: 10
                    implicitHeight: 26
                    onClicked: {
                        if (!toggleProc.running) toggleProc.running = true;
                    }
                }

                PillButton {
                    visible: widget.wifiEnabled
                    barRoot: widget.barRoot
                    text: widget.scanning ? "󰔟" : "󰑐"
                    fontFamily: "JetBrainsMono Nerd Font"
                    fontSize: 14
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)
                    border.width: 1
                    radius: 8
                    implicitWidth: 30
                    implicitHeight: 26
                    onClicked: widget.scan()
                }

                PillButton {
                    barRoot: widget.barRoot
                    text: "󰒓"
                    fontFamily: "JetBrainsMono Nerd Font"
                    fontSize: 14
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)
                    border.width: 1
                    radius: 8
                    implicitWidth: 30
                    implicitHeight: 26
                    onClicked: {
                        Quickshell.execDetached(["footclient", "-e", "nmtui"]);
                        if (widget.barRoot) widget.barRoot.activePopup = "";
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.25)
            }

            // Ethernet status
            Rectangle {
                visible: widget.ethernetConnected
                Layout.fillWidth: true
                implicitHeight: 42
                radius: 12
                color: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.16)
                border.color: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.35)
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    Text {
                        text: "󰈀"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        color: Theme.cPrimary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: widget.ethernetName || "Ethernet"
                            color: Theme.cOnSurface
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: widget.ipAddress !== ""
                            text: "Connected • " + widget.ipAddress
                            color: Theme.cOnSurfaceVar
                            font.pixelSize: 11
                        }
                    }
                }
            }

            // Error banner
            Text {
                visible: widget.errorMsg !== ""
                Layout.fillWidth: true
                text: widget.errorMsg
                color: Theme.cError
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            // Password prompt for secured network
            Rectangle {
                visible: widget.authSsid !== ""
                Layout.fillWidth: true
                implicitHeight: authCol.implicitHeight + 16
                radius: 12
                color: Theme.cSurfaceHigh
                border.color: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.4)
                border.width: 1

                ColumnLayout {
                    id: authCol
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    Text {
                        text: "Password for " + widget.authSsid
                        color: Theme.cOnSurface
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    TextField {
                        id: passwordInput
                        Layout.fillWidth: true
                        echoMode: TextInput.Password
                        placeholderText: "Enter Wi-Fi password"
                        color: Theme.cOnSurface
                        font.pixelSize: 12
                        onAccepted: {
                            if (text !== "") widget.connectTo(widget.authSsid, text);
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Item { Layout.fillWidth: true }

                        PillButton {
                            barRoot: widget.barRoot
                            text: "Cancel"
                            fontSize: 11
                            bg: "transparent"
                            fg: Theme.cOnSurfaceVar
                            implicitHeight: 24
                            onClicked: {
                                widget.authSsid = "";
                                passwordInput.text = "";
                            }
                        }

                        PillButton {
                            barRoot: widget.barRoot
                            text: widget.connecting ? "Connecting..." : "Connect"
                            fontSize: 11
                            implicitHeight: 24
                            onClicked: {
                                if (passwordInput.text !== "") {
                                    widget.connectTo(widget.authSsid, passwordInput.text);
                                }
                            }
                        }
                    }
                }
            }

            // Wi-Fi disabled message
            Text {
                visible: !widget.wifiEnabled
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                text: "Wi-Fi is disabled"
                color: Theme.cOnSurfaceVar
                font.pixelSize: 13
            }

            // Nearby Wi-Fi list
            Flickable {
                visible: widget.wifiEnabled
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(netCol.implicitHeight, 320)
                contentWidth: width
                contentHeight: netCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: netCol
                    width: parent.width
                    spacing: 6

                    Text {
                        visible: widget.networks.length === 0
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 10
                        Layout.bottomMargin: 10
                        text: widget.scanning ? "Scanning for networks..." : "No networks found"
                        color: Theme.cOnSurfaceVar
                        font.pixelSize: 12
                    }

                    Repeater {
                        model: widget.networks
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isActive: !!modelData.active
                            readonly property bool isSaved: !!modelData.saved
                            readonly property bool isSecured: (modelData.security || "") !== "" && modelData.security !== "--"

                            Layout.fillWidth: true
                            implicitHeight: 46
                            radius: 12
                            color: isActive
                                ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.2)
                                : (rowMa.containsMouse ? Theme.cSurfaceHigh : Theme.cSurfaceLow)
                            border.color: isActive
                                ? Theme.cPrimary
                                : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.2)
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Text {
                                    text: widget.signalIcon(modelData.signal || 0, true, true)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 16
                                    color: isActive ? Theme.cPrimary : Theme.cOnSurfaceVar
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: modelData.ssid || ""
                                        color: Theme.cOnSurface
                                        font.pixelSize: 13
                                        font.weight: isActive ? Font.Bold : Font.Medium
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: {
                                            var parts = [];
                                            if (isActive) parts.push(widget.ipAddress !== "" ? ("Connected • " + widget.ipAddress) : "Connected");
                                            else if (isSaved) parts.push("Saved");
                                            if (isSecured) parts.push(modelData.security);
                                            parts.push((modelData.signal || 0) + "%");
                                            return parts.join(" • ");
                                        }
                                        color: Theme.cOnSurfaceVar
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                Text {
                                    visible: isSecured && !isActive
                                    text: "󰌾"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    color: Theme.cOnSurfaceVar
                                }

                                Text {
                                    visible: isSaved && !isActive
                                    text: "󰆴"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 14
                                    color: forgetMa.containsMouse ? Theme.cError : Theme.cOnSurfaceVar

                                    MouseArea {
                                        id: forgetMa
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!forgetProc.running) {
                                                forgetProc.command = ["dashq-network", "forget", modelData.ssid];
                                                forgetProc.running = true;
                                            }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: rowMa
                                anchors.fill: parent
                                anchors.rightMargin: (isSaved && !isActive) ? 24 : 0
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (isActive) {
                                        if (!disconnectProc.running) disconnectProc.running = true;
                                    } else if (isSaved || !isSecured) {
                                        widget.connectTo(modelData.ssid, "");
                                    } else {
                                        widget.authSsid = modelData.ssid;
                                        widget.errorMsg = "";
                                        passwordInput.text = "";
                                        passwordInput.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
