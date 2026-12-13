import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "../Common"

Scope {
    id: root

    property bool authFailed: false
    property bool switchingIdentity: false
    property bool submitting: false

    function currentUserIdentity(flow) {
        const identities = flow?.identities;
        if (!identities || identities.length < 2)
            return null;
        const username = Quickshell.env("USER") || "annmaro";
        for (let i = 0; i < identities.length; i++) {
            const identity = identities[i];
            if (!identity.isGroup && identity.string === username)
                return identity;
        }
        return null;
    }

    function selectCurrentUserIdentity() {
        const flow = agent.flow;
        const identity = currentUserIdentity(flow);
        if (!identity || identity === flow.selectedIdentity)
            return;
        // Assigning selectedIdentity restarts the PAM session and emits authenticationFailed synchronously
        switchingIdentity = true;
        flow.selectedIdentity = identity;
        switchingIdentity = false;
    }

    function selectIdentity(identity) {
        const flow = agent.flow;
        if (!flow || !identity || identity === flow.selectedIdentity)
            return;
        // Assigning selectedIdentity restarts the PAM session and emits authenticationFailed synchronously
        switchingIdentity = true;
        flow.selectedIdentity = identity;
        switchingIdentity = false;
        authFailed = false;
        submitting = false;
    }

    PolkitAgent {
        id: agent

        onAuthenticationRequestStarted: {
            root.authFailed = false;
            root.submitting = false;
            root.selectCurrentUserIdentity();
        }
    }

    Connections {
        target: agent.flow ?? null

        function onAuthenticationFailed() {
            if (root.switchingIdentity)
                return;
            root.authFailed = true;
            root.submitting = false;
        }

        function onIsResponseRequiredChanged() {
            if (agent.flow && agent.flow.isResponseRequired) {
                root.submitting = false;
            }
        }
    }

    // Transparent, unblurred click-outside-to-cancel backdrop (uses dashq-backdrop no_blur rule)
    Loader {
        active: agent.isActive

        sourceComponent: PanelWindow {
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "dashq-backdrop"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (agent.flow)
                        agent.flow.cancelAuthenticationRequest();
                }
            }
        }
    }

    // Centered polkit window sized to the card so compositor blur & opacity apply only here
    Loader {
        active: agent.isActive

        sourceComponent: PanelWindow {
            id: overlay

            readonly property var flow: agent.flow
            readonly property bool responseReady: flow ? flow.isResponseRequired : false
            property bool showTabHints: false
            property bool passwordVisible: false
            property bool dropdownOpen: false

            readonly property var identitiesList: {
                const raw = flow?.identities ?? [];
                const mainUser = Quickshell.env("USER") || "annmaro";
                const list = [];
                for (let i = 0; i < raw.length; i++)
                    list.push(raw[i]);
                list.sort((a, b) => {
                    if (a.string === mainUser && b.string !== mainUser) return -1;
                    if (b.string === mainUser && a.string !== mainUser) return 1;
                    if (a.string === "root" && b.string !== "root") return -1;
                    if (b.string === "root" && a.string !== "root") return 1;
                    return a.string.localeCompare(b.string);
                });
                return list;
            }

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "dashq-polkit"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.exclusionMode: ExclusionMode.Ignore

            color: "transparent"
            implicitWidth: card.implicitWidth
            implicitHeight: card.implicitHeight

            BackgroundEffect.blurRegion: Region {
                x: 0
                y: 0
                width: card.width
                height: card.height
                radius: card.radius
            }

            function submitPassword() {
                if (!flow || !responseReady || root.submitting)
                    return;
                dropdownOpen = false;
                root.authFailed = false;
                root.submitting = true;
                flow.submit(passwordInput.text);
                passwordInput.text = "";
            }

            function cancelAuth() {
                dropdownOpen = false;
                if (flow)
                    flow.cancelAuthenticationRequest();
            }

            function cycleFocus(forward) {
                showTabHints = true;
                const authEnabled = overlay.responseReady && !root.submitting;
                const order = authEnabled
                    ? [userSelector, passwordInput, cancelBtn, authBtn]
                    : [userSelector, passwordInput, cancelBtn];
                let idx = order.findIndex(item => item.activeFocus);
                if (idx === -1)
                    idx = 1;
                const next = (idx + (forward ? 1 : order.length - 1)) % order.length;
                order[next].forceActiveFocus();
            }

            FocusScope {
                id: focusRoot
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        if (overlay.dropdownOpen) {
                            overlay.dropdownOpen = false;
                            passwordInput.forceActiveFocus();
                        } else {
                            overlay.cancelAuth();
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab) {
                        overlay.dropdownOpen = false;
                        overlay.cycleFocus(true);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        overlay.dropdownOpen = false;
                        overlay.cycleFocus(false);
                        event.accepted = true;
                    }
                }

                Rectangle {
                    id: card
                    width: 520
                    implicitWidth: 520
                    implicitHeight: contentCol.implicitHeight + 56
                    radius: 16
                    // Matches foot terminal opacity (~0.92 alpha * 0.70 window opacity = ~0.65)
                    color: Qt.rgba(Theme.cSurfaceSolid.r, Theme.cSurfaceSolid.g, Theme.cSurfaceSolid.b, 0.65)
                    border.width: 1
                    border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)

                    MouseArea {
                        anchors.fill: parent
                        z: 50
                        visible: overlay.dropdownOpen
                        onClicked: overlay.dropdownOpen = false
                    }

                    ColumnLayout {
                        id: contentCol
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            margins: 28
                        }
                        spacing: 16

                        Text {
                            Layout.fillWidth: true
                            text: "Authentication Required"
                            color: Theme.cOnSurface
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 20
                            font.bold: true
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: overlay.flow ? overlay.flow.message : ""
                            color: Theme.cOnSurfaceVar
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                            wrapMode: Text.WordWrap
                        }

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: userSelector.height
                            z: 100

                            Rectangle {
                                id: userSelector
                                width: parent.width
                                height: 48
                                radius: 11
                                focus: false
                                color: (userMouse.containsMouse || overlay.dropdownOpen)
                                       ? Qt.rgba(Theme.cSurfaceHigh.r, Theme.cSurfaceHigh.g, Theme.cSurfaceHigh.b, 0.80)
                                       : Qt.rgba(Theme.cSurfaceLow.r, Theme.cSurfaceLow.g, Theme.cSurfaceLow.b, 0.75)
                                border.width: (userSelector.activeFocus || overlay.dropdownOpen) ? 2 : 1
                                border.color: (userSelector.activeFocus || overlay.dropdownOpen)
                                              ? Theme.cPrimary
                                              : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.45)

                                Keys.onReturnPressed: {
                                    if (overlay.identitiesList.length > 0)
                                        overlay.dropdownOpen = !overlay.dropdownOpen;
                                }
                                Keys.onEnterPressed: {
                                    if (overlay.identitiesList.length > 0)
                                        overlay.dropdownOpen = !overlay.dropdownOpen;
                                }
                                Keys.onSpacePressed: {
                                    if (overlay.identitiesList.length > 0)
                                        overlay.dropdownOpen = !overlay.dropdownOpen;
                                }
                                Keys.onDownPressed: {
                                    if (overlay.identitiesList.length > 0)
                                        overlay.dropdownOpen = true;
                                }

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 16
                                        rightMargin: 14
                                    }
                                    spacing: 8

                                    Text {
                                        Layout.fillWidth: true
                                        text: (overlay.flow && overlay.flow.selectedIdentity)
                                              ? overlay.flow.selectedIdentity.string
                                              : (Quickshell.env("USER") || "annmaro")
                                        color: Theme.cOnSurface
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 16
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: overlay.dropdownOpen ? "󰅃" : "󰅀"
                                        color: Theme.cOnSurfaceVar
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 18
                                    }
                                }

                                MouseArea {
                                    id: userMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (overlay.identitiesList.length > 0)
                                            overlay.dropdownOpen = !overlay.dropdownOpen;
                                    }
                                }
                            }

                            Rectangle {
                                id: dropdownMenu
                                visible: overlay.dropdownOpen && overlay.identitiesList.length > 0
                                width: parent.width
                                height: dropdownCol.implicitHeight + 8
                                anchors.top: userSelector.bottom
                                anchors.topMargin: 4
                                radius: 10
                                color: Theme.cSurfaceSolid
                                border.width: 1
                                border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.55)

                                Column {
                                    id: dropdownCol
                                    anchors {
                                        top: parent.top
                                        left: parent.left
                                        right: parent.right
                                        margins: 4
                                    }
                                    spacing: 2

                                    Repeater {
                                        model: overlay.identitiesList

                                        Rectangle {
                                            id: identityDelegate
                                            required property var modelData
                                            readonly property bool isSelected: overlay.flow && overlay.flow.selectedIdentity === modelData

                                            width: dropdownCol.width
                                            height: 40
                                            radius: 7
                                            color: itemMouse.containsMouse
                                                   ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.18)
                                                   : (isSelected ? Qt.rgba(Theme.cSurfaceHigh.r, Theme.cSurfaceHigh.g, Theme.cSurfaceHigh.b, 0.65) : "transparent")

                                            RowLayout {
                                                anchors {
                                                    fill: parent
                                                    leftMargin: 12
                                                    rightMargin: 12
                                                }
                                                spacing: 8

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: modelData.string
                                                    color: isSelected ? Theme.cPrimary : Theme.cOnSurface
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 15
                                                    font.bold: isSelected
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    visible: isSelected
                                                    text: "󰄬"
                                                    color: Theme.cPrimary
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 16
                                                }
                                            }

                                            MouseArea {
                                                id: itemMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    root.selectIdentity(identityDelegate.modelData);
                                                    overlay.dropdownOpen = false;
                                                    passwordInput.text = "";
                                                    Qt.callLater(() => passwordInput.forceActiveFocus());
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            radius: 11
                            color: Qt.rgba(Theme.cSurfaceLow.r, Theme.cSurfaceLow.g, Theme.cSurfaceLow.b, 0.75)
                            border.width: passwordInput.activeFocus ? 2 : 1
                            border.color: root.authFailed
                                          ? Theme.cError
                                          : (passwordInput.activeFocus
                                             ? Theme.cPrimary
                                             : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.45))

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: 16
                                    rightMargin: 10
                                }
                                spacing: 6

                                TextInput {
                                    id: passwordInput
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.cOnSurface
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: (echoMode === TextInput.Password && text.length > 0) ? 24 : 16
                                    echoMode: (overlay.passwordVisible || (overlay.flow && overlay.flow.responseVisible))
                                              ? TextInput.Normal
                                              : TextInput.Password
                                    passwordCharacter: "•"
                                    enabled: overlay.responseReady && !root.submitting
                                    focus: true

                                    Component.onCompleted: Qt.callLater(() => passwordInput.forceActiveFocus())

                                    Connections {
                                        target: overlay.flow ?? null

                                        function onIsResponseRequiredChanged() {
                                            if (overlay.flow && overlay.flow.isResponseRequired)
                                                Qt.callLater(() => passwordInput.forceActiveFocus());
                                        }
                                    }

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: TextInput.AlignVCenter
                                        text: {
                                            if (root.submitting)
                                                return "Verifying...";
                                            if (!overlay.responseReady)
                                                return "Waiting for authentication...";
                                            if (overlay.flow && overlay.flow.inputPrompt)
                                                return overlay.flow.inputPrompt.replace(/:\s*$/, "");
                                            return "Password";
                                        }
                                        color: Theme.cOnSurfaceVar
                                        opacity: 0.7
                                        font.family: parent.font.family
                                        font.pixelSize: 16
                                        visible: parent.text.length === 0
                                    }

                                    onAccepted: overlay.submitPassword()
                                }

                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 16
                                    visible: !(overlay.flow && overlay.flow.responseVisible)
                                    color: eyeMouse.containsMouse
                                           ? Qt.rgba(Theme.cSurfaceHighest.r, Theme.cSurfaceHighest.g, Theme.cSurfaceHighest.b, 0.7)
                                           : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: overlay.passwordVisible ? "󰈉" : "󰈈"
                                        color: Theme.cOnSurfaceVar
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 17
                                    }

                                    MouseArea {
                                        id: eyeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            overlay.passwordVisible = !overlay.passwordVisible;
                                            passwordInput.forceActiveFocus();
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            id: statusText
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: {
                                if (overlay.flow && overlay.flow.supplementaryMessage)
                                    return overlay.flow.supplementaryMessage;
                                return root.authFailed ? "Authentication failed — try again." : "";
                            }
                            color: (root.authFailed || (overlay.flow && overlay.flow.supplementaryIsError))
                                   ? Theme.cError
                                   : Theme.cOnSurfaceVar
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14
                            wrapMode: Text.WordWrap
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14

                            Rectangle {
                                id: cancelBtn
                                Layout.fillWidth: true
                                Layout.preferredHeight: 44
                                radius: 10
                                focus: false
                                color: (cancelMouse.containsMouse || cancelBtn.activeFocus)
                                       ? Qt.rgba(Theme.cSurfaceHigh.r, Theme.cSurfaceHigh.g, Theme.cSurfaceHigh.b, 0.85)
                                       : Qt.rgba(Theme.cSurfaceLow.r, Theme.cSurfaceLow.g, Theme.cSurfaceLow.b, 0.75)
                                border.width: cancelBtn.activeFocus ? 2 : 1
                                border.color: cancelBtn.activeFocus
                                              ? Theme.cPrimary
                                              : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)

                                Keys.onReturnPressed: overlay.cancelAuth()
                                Keys.onEnterPressed: overlay.cancelAuth()
                                Keys.onSpacePressed: overlay.cancelAuth()

                                Text {
                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    color: Theme.cOnSurface
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 15
                                }

                                MouseArea {
                                    id: cancelMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: overlay.cancelAuth()
                                }
                            }

                            Rectangle {
                                id: authBtn
                                readonly property bool canSubmit: overlay.responseReady && !root.submitting
                                Layout.fillWidth: true
                                Layout.preferredHeight: 44
                                radius: 10
                                focus: false
                                opacity: canSubmit ? 1.0 : 0.55
                                color: (canSubmit && (authMouse.containsMouse || authBtn.activeFocus))
                                       ? Qt.lighter(Theme.cPrimary, 1.1)
                                       : Theme.cPrimary
                                border.width: authBtn.activeFocus ? 2 : 0
                                border.color: Theme.cOnSurface

                                Keys.onReturnPressed: overlay.submitPassword()
                                Keys.onEnterPressed: overlay.submitPassword()
                                Keys.onSpacePressed: overlay.submitPassword()

                                Text {
                                    anchors.centerIn: parent
                                    text: root.submitting ? "Verifying..." : "Authenticate"
                                    color: Theme.cOnPrimary
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 15
                                    font.bold: true
                                }

                                MouseArea {
                                    id: authMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: parent.canSubmit
                                    onClicked: overlay.submitPassword()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
