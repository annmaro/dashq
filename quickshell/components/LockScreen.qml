import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../Common"

Scope {
    id: lockRoot

    property alias locked: sessionLock.locked
    property alias secure: sessionLock.secure

    property string passwordBuffer: ""
    property string pendingPassword: ""
    property bool hasPendingPassword: false
    property bool verifying: false
    property bool showPassword: false
    property string errorMessage: ""
    property int shakeCounter: 0
    property date now: new Date()

    readonly property string userName: Quickshell.env("USER") || "user"
    property string hostName: Quickshell.env("HOSTNAME") || "localhost"
    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string facePath: homeDir ? (homeDir + "/.face") : ""

    readonly property var playingPlayer: {
        var players = Mpris.players.values;
        for (var i = 0; i < players.length; i++) {
            if (players[i].playbackState === MprisPlaybackState.Playing) {
                return players[i];
            }
        }
        return null;
    }

    readonly property var batteryDevice: {
        var devs = UPower.devices.values;
        for (var i = 0; i < devs.length; i++) {
            if (devs[i].isLaptopBattery && devs[i].isPresent) {
                return devs[i];
            }
        }
        return null;
    }

    function lock() {
        if (sessionLock.locked) return;
        passwordBuffer = "";
        pendingPassword = "";
        hasPendingPassword = false;
        verifying = false;
        showPassword = false;
        errorMessage = "";
        now = new Date();
        sessionLock.locked = true;
    }

    function unlock() {
        passwordBuffer = "";
        pendingPassword = "";
        hasPendingPassword = false;
        verifying = false;
        errorMessage = "";
        if (pam.active) {
            pam.abort();
        }
        sessionLock.unlock();
    }

    function submitPassword() {
        if (verifying) return;
        errorMessage = "";
        pendingPassword = passwordBuffer;
        hasPendingPassword = true;
        verifying = true;

        if (pam.active) {
            if (pam.responseRequired) {
                var resp = pendingPassword;
                pendingPassword = "";
                hasPendingPassword = false;
                pam.respond(resp);
            }
        } else {
            if (!pam.start()) {
                verifying = false;
                pendingPassword = "";
                hasPendingPassword = false;
                errorMessage = "Failed to start PAM (" + Config.lockPamConfig + ")";
                shakeCounter += 1;
            }
        }
    }

    FileView {
        path: "/etc/hostname"
        onLoaded: {
            var h = text().trim();
            if (h !== "") lockRoot.hostName = h;
        }
    }

    Timer {
        interval: 1000
        running: sessionLock.locked
        repeat: true
        onTriggered: lockRoot.now = new Date()
    }

    PamContext {
        id: pam
        config: Config.lockPamConfig
        user: lockRoot.userName

        onPamMessage: {
            if (pam.responseRequired && lockRoot.hasPendingPassword) {
                var resp = lockRoot.pendingPassword;
                lockRoot.pendingPassword = "";
                lockRoot.hasPendingPassword = false;
                pam.respond(resp);
            } else if (pam.messageIsError && pam.message !== "") {
                lockRoot.errorMessage = pam.message;
            }
        }

        onCompleted: result => {
            lockRoot.verifying = false;
            lockRoot.pendingPassword = "";
            lockRoot.hasPendingPassword = false;

            if (result === PamResult.Success) {
                lockRoot.unlock();
                return;
            }

            lockRoot.passwordBuffer = "";
            lockRoot.shakeCounter += 1;
            if (result === PamResult.MaxTries) {
                lockRoot.errorMessage = "Too many failed attempts";
            } else if (pam.message && pam.message !== "") {
                lockRoot.errorMessage = pam.message;
            } else {
                lockRoot.errorMessage = "Incorrect password";
            }
        }

        onError: err => {
            lockRoot.verifying = false;
            lockRoot.pendingPassword = "";
            lockRoot.hasPendingPassword = false;
            lockRoot.passwordBuffer = "";
            lockRoot.shakeCounter += 1;
            lockRoot.errorMessage = "PAM error: " + PamError.toString(err);
        }
    }

    WlSessionLock {
        id: sessionLock

        WlSessionLockSurface {
            id: surface
            color: "#000000"

            Item {
                id: rootItem
                anchors.fill: parent
                opacity: 0.0

                Component.onCompleted: {
                    opacity = 1.0;
                    passInput.forceActiveFocus();
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }

                // Base Matugen surface fallback
                Rectangle {
                    anchors.fill: parent
                    color: Theme.cSurfaceSolid
                }

                // Subtle radial accent glow on fallback
                Rectangle {
                    anchors.fill: parent
                    visible: Config.lockBackgroundMode === "solid"
                        || (!screenCapture.hasContent && bgImage.status !== Image.Ready)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.14) }
                        GradientStop { position: 0.55; color: Qt.rgba(Theme.cSurfaceSolid.r, Theme.cSurfaceSolid.g, Theme.cSurfaceSolid.b, 0.0) }
                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
                    }
                }

                // Background source (Screencopy or custom wallpaper image)
                Item {
                    id: bgSource
                    anchors.fill: parent
                    visible: false

                    ScreencopyView {
                        id: screenCapture
                        anchors.fill: parent
                        captureSource: Config.lockBackgroundMode === "screenshot" ? surface.screen : null
                        live: false
                        visible: Config.lockBackgroundMode === "screenshot" && hasContent
                    }

                    Image {
                        id: bgImage
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        source: Config.lockBackgroundPath !== "" ? ("file://" + Config.lockBackgroundPath) : ""
                        visible: (Config.lockBackgroundMode === "image" || (Config.lockBackgroundMode === "screenshot" && !screenCapture.hasContent))
                            && status === Image.Ready
                    }
                }

                // Blurred background output
                MultiEffect {
                    anchors.fill: parent
                    source: bgSource
                    visible: (Config.lockBackgroundMode === "screenshot" && screenCapture.hasContent)
                        || (Config.lockBackgroundMode !== "solid" && bgImage.status === Image.Ready)
                    blurEnabled: Config.lockBlurStrength > 0
                    blur: Config.lockBlurStrength
                    blurMax: 64
                    autoPaddingEnabled: false
                }

                // Dark scrim for legibility
                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.42)
                }

                // Click anywhere to keep focus on the password input
                MouseArea {
                    anchors.fill: parent
                    onPressed: passInput.forceActiveFocus()
                }

                // Top-right status pills (Battery + MPRIS)
                RowLayout {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 24
                    spacing: 10

                    Rectangle {
                        visible: lockRoot.playingPlayer !== null
                        height: 32
                        radius: 16
                        implicitWidth: mediaRow.implicitWidth + 24
                        color: Theme.cSurfaceContainer
                        border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.30)
                        border.width: 1

                        RowLayout {
                            id: mediaRow
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                text: "󰎈"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                                color: Theme.cPrimary
                            }
                            Text {
                                text: lockRoot.playingPlayer
                                    ? (lockRoot.playingPlayer.trackTitle || "Playing")
                                    : ""
                                color: Theme.cOnSurface
                                font.family: "DejaVu Sans"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                Layout.maximumWidth: 220
                            }
                        }
                    }

                    Rectangle {
                        visible: lockRoot.batteryDevice !== null
                        height: 32
                        radius: 16
                        implicitWidth: batRow.implicitWidth + 24
                        color: Theme.cSurfaceContainer
                        border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.30)
                        border.width: 1

                        RowLayout {
                            id: batRow
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: "󰁹"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                                color: Theme.cSecondary
                            }
                            Text {
                                text: lockRoot.batteryDevice
                                    ? (Math.round(lockRoot.batteryDevice.percentage * 100) + "%")
                                    : ""
                                color: Theme.cOnSurface
                                font.family: "DejaVu Sans"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // Main centered Hyprlock-style layout
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 20
                    width: Math.min(parent.width - 48, 420)

                    // Clock & Date
                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(lockRoot.now, Config.lockShowSeconds ? "HH:mm:ss" : "HH:mm")
                            color: Theme.cOnSurface
                            font.family: "DejaVu Sans"
                            font.pixelSize: 76
                            font.weight: Font.Bold
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(lockRoot.now, "dddd, MMMM d")
                            color: Theme.cPrimary
                            font.family: "DejaVu Sans"
                            font.pixelSize: 17
                            font.weight: Font.DemiBold
                        }
                    }

                    Item { Layout.preferredHeight: 10 }

                    // User avatar + name
                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 10

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 84
                            height: 84
                            radius: 42
                            color: Theme.cSurfaceHigh
                            border.color: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.65)
                            border.width: 2
                            clip: true

                            Image {
                                id: avatarImg
                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                source: lockRoot.facePath !== "" ? ("file://" + lockRoot.facePath) : ""
                                visible: status === Image.Ready
                                asynchronous: true
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: avatarImg.status !== Image.Ready
                                text: "󰀄"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 38
                                color: Theme.cOnSurfaceVar
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: lockRoot.userName + " @ " + lockRoot.hostName
                            color: Theme.cOnSurface
                            font.family: "DejaVu Sans"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                    }

                    // Password input pill with shake animation on failure
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 320
                        Layout.preferredHeight: 48

                        property real shakeOffset: 0

                        Connections {
                            target: lockRoot
                            function onShakeCounterChanged() {
                                shakeAnim.restart();
                            }
                        }

                        SequentialAnimation {
                            id: shakeAnim
                            NumberAnimation { target: passBox; property: "x"; to: -12; duration: 45; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: passBox; property: "x"; to: 12; duration: 55; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: passBox; property: "x"; to: -8; duration: 45; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: passBox; property: "x"; to: 8; duration: 45; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: passBox; property: "x"; to: 0; duration: 40; easing.type: Easing.OutQuad }
                        }

                        Rectangle {
                            id: passBox
                            width: parent.width
                            height: parent.height
                            radius: 24
                            color: Theme.cSurfaceContainer
                            border.width: 2
                            border.color: {
                                if (lockRoot.errorMessage !== "") return Theme.cError;
                                if (lockRoot.verifying) return Theme.cSecondary;
                                if (lockRoot.passwordBuffer.length > 0 || passInput.activeFocus) return Theme.cPrimary;
                                return Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.55);
                            }

                            Behavior on border.color {
                                ColorAnimation { duration: 150 }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 8
                                spacing: 8

                                Text {
                                    text: lockRoot.verifying ? "󰦖" : "󰌾"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 15
                                    color: lockRoot.errorMessage !== ""
                                        ? Theme.cError
                                        : (lockRoot.verifying ? Theme.cSecondary : Theme.cPrimary)
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        visible: passInput.text.length === 0
                                        text: lockRoot.verifying ? "Verifying..." : "Enter password..."
                                        color: Theme.cOnSurfaceVar
                                        font.family: "DejaVu Sans"
                                        font.pixelSize: 14
                                        elide: Text.ElideRight
                                    }

                                    TextInput {
                                        id: passInput
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        color: Theme.cOnSurface
                                        font.family: "DejaVu Sans"
                                        font.pixelSize: 14
                                        echoMode: lockRoot.showPassword ? TextInput.Normal : TextInput.Password
                                        passwordCharacter: "•"
                                        enabled: !lockRoot.verifying
                                        focus: true
                                        selectByMouse: true
                                        clip: true

                                        onTextEdited: {
                                            lockRoot.passwordBuffer = text;
                                            if (lockRoot.errorMessage !== "") {
                                                lockRoot.errorMessage = "";
                                            }
                                        }

                                        Connections {
                                            target: lockRoot
                                            function onPasswordBufferChanged() {
                                                if (passInput.text !== lockRoot.passwordBuffer) {
                                                    passInput.text = lockRoot.passwordBuffer;
                                                }
                                            }
                                            function onVerifyingChanged() {
                                                if (!lockRoot.verifying && sessionLock.locked) {
                                                    passInput.forceActiveFocus();
                                                }
                                            }
                                        }

                                        Keys.onReturnPressed: lockRoot.submitPassword()
                                        Keys.onEnterPressed: lockRoot.submitPassword()
                                        Keys.onEscapePressed: {
                                            lockRoot.passwordBuffer = "";
                                            lockRoot.errorMessage = "";
                                        }
                                    }
                                }

                                // Toggle password visibility
                                Rectangle {
                                    width: 30
                                    height: 30
                                    radius: 15
                                    color: eyeMa.containsMouse ? Theme.cSurfaceHighest : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: lockRoot.showPassword ? "󰈉" : "󰈈"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 14
                                        color: Theme.cOnSurfaceVar
                                    }

                                    MouseArea {
                                        id: eyeMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            lockRoot.showPassword = !lockRoot.showPassword;
                                            passInput.forceActiveFocus();
                                        }
                                    }
                                }

                                // Submit button
                                Rectangle {
                                    width: 34
                                    height: 34
                                    radius: 17
                                    color: submitMa.containsMouse
                                        ? Theme.cPrimary
                                        : Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.22)

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰁔"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 15
                                        color: submitMa.containsMouse ? Theme.cOnPrimary : Theme.cPrimary
                                    }

                                    MouseArea {
                                        id: submitMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: lockRoot.submitPassword()
                                    }
                                }
                            }
                        }
                    }

                    // Status / error message
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredHeight: 20
                        text: lockRoot.errorMessage !== ""
                            ? lockRoot.errorMessage
                            : (lockRoot.verifying ? "Authenticating..." : "")
                        color: lockRoot.errorMessage !== "" ? Theme.cError : Theme.cOnSurfaceVar
                        font.family: "DejaVu Sans"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
