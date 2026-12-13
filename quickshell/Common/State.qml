pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: state

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/dashq"
    readonly property string statePath: stateDir + "/media-state.json"

    property bool stateLoaded: false
    property bool brightnessRestored: false
    property bool volumeRestored: false
    property int _brightnessRetries: 0

    property int savedBrightness: -1
    property real savedVolume: -1
    property var savedMuted: null

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property real liveVolume: sinkAudio ? sinkAudio.volume : -1
    readonly property bool liveMuted: sinkAudio ? sinkAudio.muted : false

    function init() {
        // Ensures singleton is instantiated on shell startup/reload.
    }

    function _tryRestoreBrightness() {
        if (!stateLoaded || brightnessRestored) return;
        if (savedBrightness >= 1 && savedBrightness <= 100) {
            restoreBrightProc.command = ["brightnessctl", "set", Math.round(savedBrightness) + "%"];
            restoreBrightProc.running = true;
        } else {
            brightnessRestored = true;
        }
    }

    function _tryRestoreVolume() {
        if (!stateLoaded || volumeRestored) return;
        if (!sink || !sink.audio) return;
        if (savedVolume >= 0 && savedVolume <= 1) {
            sink.audio.volume = savedVolume;
        } else {
            savedVolume = sink.audio.volume;
        }
        if (typeof savedMuted === "boolean") {
            sink.audio.muted = savedMuted;
        } else {
            savedMuted = sink.audio.muted;
        }
        volumeRestored = true;
    }

    function saveBrightness(pct) {
        if (!brightnessRestored) return;
        if (typeof pct !== "number" || isNaN(pct)) return;
        var clamped = Math.max(1, Math.min(100, Math.round(pct)));
        if (clamped === savedBrightness) return;
        savedBrightness = clamped;
        saveTimer.restart();
    }

    onLiveVolumeChanged: {
        if (!volumeRestored || liveVolume < 0) return;
        var clamped = Math.max(0, Math.min(1, liveVolume));
        if (Math.abs(clamped - savedVolume) < 0.005) return;
        savedVolume = clamped;
        saveTimer.restart();
    }

    onLiveMutedChanged: {
        if (!volumeRestored || !sink || !sink.audio) return;
        if (liveMuted === savedMuted) return;
        savedMuted = liveMuted;
        saveTimer.restart();
    }

    onSinkChanged: _tryRestoreVolume()
    onSinkAudioChanged: _tryRestoreVolume()

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Timer {
        id: saveTimer
        interval: 200
        repeat: false
        onTriggered: {
            var payload = {};
            if (state.savedBrightness >= 1 && state.savedBrightness <= 100)
                payload.brightness = state.savedBrightness;
            if (state.savedVolume >= 0 && state.savedVolume <= 1)
                payload.volume = Math.round(state.savedVolume * 1000) / 1000;
            if (typeof state.savedMuted === "boolean")
                payload.muted = state.savedMuted;
            var out = JSON.stringify(payload, null, 2);
            Quickshell.execDetached([
                "sh", "-c",
                "mkdir -p \"$1\" && printf '%s\\n' \"$3\" > \"$2\"",
                "dashq-save-state", state.stateDir, state.statePath, out
            ]);
        }
    }

    Timer {
        id: retryBrightTimer
        interval: 500
        repeat: false
        onTriggered: {
            if (state.savedBrightness >= 1 && state.savedBrightness <= 100) {
                restoreBrightProc.command = ["brightnessctl", "set", Math.round(state.savedBrightness) + "%"];
                restoreBrightProc.running = true;
            }
        }
    }

    Process {
        id: restoreBrightProc
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                state.brightnessRestored = true;
            } else if (state._brightnessRetries < 5) {
                state._brightnessRetries++;
                retryBrightTimer.restart();
            }
        }
    }

    FileView {
        id: stateView
        path: state.statePath
        onLoaded: {
            try {
                var parsed = JSON.parse(stateView.text());
                if (typeof parsed.brightness === "number" && !isNaN(parsed.brightness))
                    state.savedBrightness = Math.max(1, Math.min(100, Math.round(parsed.brightness)));
                if (typeof parsed.volume === "number" && !isNaN(parsed.volume))
                    state.savedVolume = Math.max(0, Math.min(1, parsed.volume));
                if (typeof parsed.muted === "boolean")
                    state.savedMuted = parsed.muted;
            } catch (e) {}
            state.stateLoaded = true;
            state._tryRestoreBrightness();
            state._tryRestoreVolume();
        }
        onLoadFailed: {
            state.stateLoaded = true;
            state._tryRestoreBrightness();
            state._tryRestoreVolume();
        }
    }
}
