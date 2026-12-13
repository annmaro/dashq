import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.Mpris
import "../Common"
import "../components"

Item {
    id: widget
    property var barRoot: null

    readonly property var playingPlayer: {
        var players = Mpris.players.values;
        for (var i = 0; i < players.length; i++) {
            if (players[i].playbackState === MprisPlaybackState.Playing) {
                return players[i];
            }
        }
        return null;
    }

    property var lastPlayer: null
    onPlayingPlayerChanged: {
        if (playingPlayer !== null) {
            lastPlayer = playingPlayer;
        }
    }

    readonly property bool isPopupPinned: barRoot ? (barRoot.activePopup === "music") : false
    readonly property var activePlayer: {
        if (playingPlayer !== null) return playingPlayer;
        if (isPopupPinned && lastPlayer !== null) {
            var players = Mpris.players.values;
            for (var i = 0; i < players.length; i++) {
                if (players[i] === lastPlayer) return lastPlayer;
            }
        }
        return null;
    }

    readonly property bool active: activePlayer !== null
    visible: active
    implicitWidth: active ? musicBtn.implicitWidth : 0
    implicitHeight: active ? musicBtn.implicitHeight : 0

    property string fallbackArtUrl: ""
    property int _artVersion: 0
    readonly property string artKey: activePlayer
        ? ((activePlayer.trackTitle || "") + "|" + (activePlayer.trackArtist || "") + "|" + (activePlayer.trackAlbum || "") + "|" + (activePlayer.trackArtUrl || ""))
        : ""

    onArtKeyChanged: {
        if (activePlayer && !activePlayer.trackArtUrl) {
            mpdArtProc.running = false;
            mpdArtProc.running = true;
        } else {
            fallbackArtUrl = "";
        }
    }

    Process {
        id: mpdArtProc
        command: ["sh", "-c", "out=\"${XDG_RUNTIME_DIR:-/tmp}/dashq-mpd-art.img\"; if command -v rmpc >/dev/null 2>&1 && rmpc albumart -o \"$out\" >/dev/null 2>&1; then echo \"$out\"; else echo \"\"; fi"]
        stdout: SplitParser {
            onRead: line => {
                var p = line.trim();
                if (p !== "") {
                    widget._artVersion += 1;
                    widget.fallbackArtUrl = "file://" + p + "?v=" + widget._artVersion;
                } else {
                    widget.fallbackArtUrl = "";
                }
            }
        }
    }

    function formatTime(secs) {
        if (!secs || secs < 0 || isNaN(secs)) return "0:00";
        var total = Math.floor(secs);
        var h = Math.floor(total / 3600);
        var m = Math.floor((total % 3600) / 60);
        var s = total % 60;
        var sStr = s < 10 ? ("0" + s) : ("" + s);
        if (h > 0) {
            var mStr = m < 10 ? ("0" + m) : ("" + m);
            return h + ":" + mStr + ":" + sStr;
        }
        return m + ":" + sStr;
    }

    PillButton {
        id: musicBtn
        barRoot: widget.barRoot
        hoverPopupName: "music"
        bg: "transparent"
        hoverBg: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.18)
        fg: Theme.cOnSurface
        text: {
            var p = widget.activePlayer;
            if (!p) return "";
            var icon = p.playbackState === MprisPlaybackState.Playing ? "󰐊 " : "󰏤 ";
            var title = p.trackTitle || "";
            var artist = p.trackArtist || "";
            var out = artist !== "" ? (icon + title + " - " + artist) : (icon + title);
            return out.length > 40 ? out.substring(0, 40) : out;
        }
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (widget.activePlayer) widget.activePlayer.togglePlaying();
            } else if (widget.barRoot) {
                widget.barRoot.togglePopup("music");
            }
        }
        onWheeled: wheel => {
            if (!widget.activePlayer) return;
            if (wheel.angleDelta.y > 0) widget.activePlayer.next();
            else if (wheel.angleDelta.y < 0) widget.activePlayer.previous();
        }
    }

    BarPopup {
        id: musicPopup
        barRoot: widget.barRoot
        anchorItem: musicBtn
        popupName: "music"

        readonly property bool isPlaying: widget.activePlayer !== null && widget.activePlayer.playbackState === MprisPlaybackState.Playing
        readonly property real trackLength: widget.activePlayer && widget.activePlayer.length > 0 ? widget.activePlayer.length : 0
        property real displayPos: widget.activePlayer ? widget.activePlayer.position : 0

        Timer {
            interval: 250
            running: musicPopup.visible && musicPopup.isPlaying
            repeat: true
            onTriggered: {
                if (widget.activePlayer) {
                    widget.activePlayer.positionChanged();
                    if (!seekMouse.dragging) {
                        musicPopup.displayPos = widget.activePlayer.position;
                    }
                }
            }
        }

        Connections {
            target: widget.activePlayer
            function onPositionChanged() {
                if (!seekMouse.dragging && widget.activePlayer) {
                    musicPopup.displayPos = widget.activePlayer.position;
                }
            }
            function onTrackTitleChanged() {
                if (widget.activePlayer) {
                    musicPopup.displayPos = widget.activePlayer.position;
                }
            }
        }

        onVisibleChanged: {
            if (visible && widget.activePlayer) {
                widget.activePlayer.positionChanged();
                displayPos = widget.activePlayer.position;
            }
        }

        ColumnLayout {
            spacing: 12
            Layout.preferredWidth: 340

            Rectangle {
                Layout.preferredWidth: 210
                Layout.preferredHeight: 210
                Layout.alignment: Qt.AlignHCenter
                radius: 16
                color: Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.18)
                clip: true

                Image {
                    id: albumArt
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    source: (widget.activePlayer && widget.activePlayer.trackArtUrl)
                        ? widget.activePlayer.trackArtUrl
                        : widget.fallbackArtUrl
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: albumArt.status !== Image.Ready
                    text: "󰎈"
                    color: Theme.cPrimary
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 72
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: widget.activePlayer ? (widget.activePlayer.trackTitle || "Unknown Track") : "No Media"
                    color: Theme.cOnSurface
                    font.family: "DejaVu Sans"
                    font.pixelSize: 18
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: widget.activePlayer ? (widget.activePlayer.trackArtist || "Unknown Artist") : ""
                    color: Theme.cOutline
                    font.family: "DejaVu Sans"
                    font.pixelSize: 14
                    elide: Text.ElideRight
                    visible: text !== ""
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: widget.activePlayer ? (widget.activePlayer.trackAlbum || "") : ""
                    color: Theme.cOutline
                    font.family: "DejaVu Sans"
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    visible: text !== ""
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Item {
                    id: squiggleContainer
                    Layout.fillWidth: true
                    implicitHeight: 22

                    readonly property real progress: musicPopup.trackLength > 0
                        ? Math.max(0, Math.min(1, musicPopup.displayPos / musicPopup.trackLength))
                        : 0
                    property real wavePhase: 0
                    property real waveAmp: musicPopup.isPlaying ? 3.5 : 0.0

                    Behavior on waveAmp {
                        NumberAnimation {
                            duration: 240
                            easing.type: Easing.OutCubic
                        }
                    }

                    onProgressChanged: waveCanvas.requestPaint()
                    onWaveAmpChanged: waveCanvas.requestPaint()
                    onWidthChanged: waveCanvas.requestPaint()

                    Timer {
                        interval: 33
                        running: musicPopup.visible && (musicPopup.isPlaying || squiggleContainer.waveAmp > 0.05)
                        repeat: true
                        onTriggered: {
                            squiggleContainer.wavePhase = (squiggleContainer.wavePhase + 0.14) % (Math.PI * 2);
                            waveCanvas.requestPaint();
                        }
                    }

                    Canvas {
                        id: waveCanvas
                        anchors.fill: parent

                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);

                            var pad = 6;
                            var trackW = Math.max(1, width - pad * 2);
                            var midY = height / 2;
                            var fillX = pad + trackW * squiggleContainer.progress;

                            var primaryCol = Theme.cPrimary;
                            var outlineCol = Theme.cOutline;
                            var trackCol = Qt.rgba(outlineCol.r, outlineCol.g, outlineCol.b, 0.4);

                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";

                            if (fillX < pad + trackW) {
                                ctx.beginPath();
                                ctx.strokeStyle = trackCol;
                                ctx.lineWidth = 3;
                                ctx.moveTo(fillX, midY);
                                ctx.lineTo(pad + trackW, midY);
                                ctx.stroke();
                            }

                            if (fillX > pad) {
                                ctx.beginPath();
                                ctx.strokeStyle = primaryCol;
                                ctx.lineWidth = 3;
                                var freq = 0.28;
                                var amp = squiggleContainer.waveAmp;
                                var step = 2;
                                for (var x = pad; x <= fillX; x += step) {
                                    var y = midY + amp * Math.sin((x - pad) * freq - squiggleContainer.wavePhase);
                                    if (x === pad) ctx.moveTo(x, y);
                                    else ctx.lineTo(x, y);
                                }
                                var endY = midY + amp * Math.sin((fillX - pad) * freq - squiggleContainer.wavePhase);
                                ctx.lineTo(fillX, endY);
                                ctx.stroke();
                            }

                            var thumbR = (seekMouse.containsMouse || seekMouse.dragging) ? 5.5 : 4.5;
                            ctx.beginPath();
                            ctx.fillStyle = primaryCol;
                            ctx.arc(fillX, midY, thumbR, 0, Math.PI * 2);
                            ctx.fill();
                        }
                    }

                    MouseArea {
                        id: seekMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: (widget.activePlayer && widget.activePlayer.canSeek && musicPopup.trackLength > 0)
                            ? Qt.PointingHandCursor
                            : Qt.ArrowCursor
                        property bool dragging: false

                        function updateSeek(mouseX) {
                            if (!widget.activePlayer || !widget.activePlayer.canSeek || musicPopup.trackLength <= 0) return;
                            var pad = 6;
                            var trackW = Math.max(1, width - pad * 2);
                            var ratio = Math.max(0, Math.min(1, (mouseX - pad) / trackW));
                            musicPopup.displayPos = ratio * musicPopup.trackLength;
                        }

                        onPressed: mouse => {
                            if (!widget.activePlayer || !widget.activePlayer.canSeek || musicPopup.trackLength <= 0) return;
                            dragging = true;
                            updateSeek(mouse.x);
                        }
                        onPositionChanged: mouse => {
                            if (dragging) updateSeek(mouse.x);
                        }
                        onReleased: mouse => {
                            if (dragging) {
                                updateSeek(mouse.x);
                                if (widget.activePlayer) {
                                    widget.activePlayer.position = musicPopup.displayPos;
                                }
                                dragging = false;
                            }
                            waveCanvas.requestPaint();
                        }
                        onEntered: waveCanvas.requestPaint()
                        onExited: waveCanvas.requestPaint()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: musicPopup.trackLength > 0

                    Text {
                        text: widget.formatTime(musicPopup.displayPos)
                        color: Theme.cOutline
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: widget.formatTime(musicPopup.trackLength)
                        color: Theme.cOutline
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 16
                PillButton {
                    barRoot: widget.barRoot
                    text: "󰒮"
                    fontFamily: "JetBrainsMono Nerd Font"
                    fontSize: 19
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    implicitWidth: 40
                    implicitHeight: 36
                    onClicked: if (widget.activePlayer) widget.activePlayer.previous()
                }
                PillButton {
                    barRoot: widget.barRoot
                    text: widget.activePlayer && widget.activePlayer.playbackState === MprisPlaybackState.Playing ? "󰏤" : "󰐊"
                    fontFamily: "JetBrainsMono Nerd Font"
                    fontSize: 20
                    implicitWidth: 56
                    implicitHeight: 38
                    onClicked: if (widget.activePlayer) widget.activePlayer.togglePlaying()
                }
                PillButton {
                    barRoot: widget.barRoot
                    text: "󰒭"
                    fontFamily: "JetBrainsMono Nerd Font"
                    fontSize: 19
                    bg: "transparent"
                    fg: Theme.cOnSurface
                    implicitWidth: 40
                    implicitHeight: 36
                    onClicked: if (widget.activePlayer) widget.activePlayer.next()
                }
            }
        }
    }
}
