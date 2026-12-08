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
        const username = Quickshell.env("USER");
        if (!username)
            return null;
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
                root.authFailed = false;
                root.submitting = true;
                flow.submit(passwordInput.text);
                passwordInput.text = "";
            }

            function cancelAuth() {
                if (flow)
                    flow.cancelAuthenticationRequest();
            }

            function cycleFocus(forward) {
                showTabHints = true;
                const authEnabled = overlay.responseReady && !root.submitting;
                const order = authEnabled
                    ? [passwordInput, cancelBtn, authBtn]
                    : [passwordInput, cancelBtn];
                let idx = order.findIndex(item => item.activeFocus);
                if (idx === -1)
                    idx = 0;
                const next = (idx + (forward ? 1 : order.length - 1)) % order.length;
                order[next].forceActiveFocus();
            }

            FocusScope {
                id: focusRoot
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        overlay.cancelAuth();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab) {
                        overlay.cycleFocus(true);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        overlay.cycleFocus(false);
                        event.accepted = true;
                    }
                }

                Rectangle {
                    id: card
                    width: 480
                    implicitWidth: 480
                    implicitHeight: contentCol.implicitHeight + 48
                    radius: 16
                    // Matches foot terminal opacity (~0.92 alpha * 0.70 window opacity = ~0.65)
                    color: Qt.rgba(Theme.cSurfaceSolid.r, Theme.cSurfaceSolid.g, Theme.cSurfaceSolid.b, 0.65)
                    border.width: 1
                    border.color: Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.35)

                    ColumnLayout {
                        id: contentCol
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            margins: 24
                        }
                        spacing: 16

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Text {
                                text: root.submitting ? "󰦖" : "󰌾"
                                color: root.authFailed ? Theme.cError : Theme.cPrimary
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 22
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: "Authentication Required"
                                    color: Theme.cOnSurface
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 16
                                    font.bold: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: (overlay.flow && overlay.flow.selectedIdentity)
                                          ? overlay.flow.selectedIdentity.string
                                          : ""
                                    color: Theme.cOnSurfaceVar
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: overlay.flow ? overlay.flow.message : ""
                            color: Theme.cOnSurfaceVar
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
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
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 44
                            radius: 10
                            color: Qt.rgba(Theme.cSurfaceLow.r, Theme.cSurfaceLow.g, Theme.cSurfaceLow.b, 0.75)
                            border.width: passwordInput.activeFocus ? 2 : 1
                            border.color: root.authFailed
                                          ? Theme.cError
                                          : (passwordInput.activeFocus
                                             ? Theme.cPrimary
                                             : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.45))

                            TextInput {
                                id: passwordInput
                                anchors {
                                    fill: parent
                                    leftMargin: 14
                                    rightMargin: 14
                                }
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.cOnSurface
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 14
                                echoMode: (overlay.flow && overlay.flow.responseVisible)
                                          ? TextInput.Normal
                                          : TextInput.Password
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
                                    font: parent.font
                                    visible: parent.text.length === 0
                                }

                                onAccepted: overlay.submitPassword()
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Text {
                                Layout.fillWidth: true
                                visible: overlay.showTabHints
                                text: {
                                    if (passwordInput.activeFocus)
                                        return "Tab: next • Enter: submit • Esc: cancel";
                                    if (cancelBtn.activeFocus)
                                        return "Enter/Space: cancel • Tab: next";
                                    if (authBtn.activeFocus)
                                        return "Enter/Space: authenticate • Tab: next";
                                    return "Tab: navigate • Esc: cancel";
                                }
                                color: Theme.cOnSurfaceVar
                                opacity: 0.85
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }

                            Item {
                                Layout.fillWidth: true
                                visible: !overlay.showTabHints
                            }

                            Rectangle {
                                id: cancelBtn
                                width: 108
                                height: 38
                                radius: 9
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
                                    font.pixelSize: 13
                                }

                                MouseArea {
                                    id: cancelMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: overlay.cancelAuth()
                                }
                            }

                            Rectangle {
                                id: authBtn
                                readonly property bool canSubmit: overlay.responseReady && !root.submitting
                                width: 132
                                height: 38
                                radius: 9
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
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                MouseArea {
                                    id: authMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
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
