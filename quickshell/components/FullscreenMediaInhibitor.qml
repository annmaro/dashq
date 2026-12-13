import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

Scope {
    id: root

    // Dedicated video players: fullscreen implies video playback unless explicitly paused via MPRIS or PipeWire.
    readonly property var videoPlayerKeys: [
        "mpv",
        "vlc",
        "celluloid",
        "haruna",
        "smplayer",
        "totem",
        "clapper",
        "showtime"
    ]

    // Browser families: fullscreen inhibits only when actively playing media (MPRIS or active PipeWire stream).
    readonly property var browserFamilies: [
        { appKeys: ["thorium"], mediaKeys: ["thorium", "chromium", "chrome"] },
        { appKeys: ["firefox", "librewolf", "zen", "floorp", "waterfox"], mediaKeys: ["firefox", "mozilla", "librewolf", "zen", "floorp", "waterfox"] },
        { appKeys: ["qutebrowser"], mediaKeys: ["qutebrowser", "qtwebengine", "chromium"] },
        { appKeys: ["chromium", "google-chrome", "brave", "vivaldi", "opera", "microsoft-edge"], mediaKeys: ["chromium", "chrome", "brave", "vivaldi", "opera", "edge"] }
    ]

    function matchesAnyKey(text, keys) {
        if (!text) return false;
        var lower = String(text).toLowerCase();
        for (var i = 0; i < keys.length; i++) {
            if (lower.indexOf(keys[i]) !== -1) return true;
        }
        return false;
    }

    function mprisMatches(player, keys) {
        if (!player) return false;
        return matchesAnyKey(player.identity, keys)
            || matchesAnyKey(player.desktopEntry, keys)
            || matchesAnyKey(player.dbusName, keys);
    }

    function pipewireNodeMatches(node, keys) {
        if (!node) return false;
        if (matchesAnyKey(node.name, keys) || matchesAnyKey(node.description, keys)) {
            return true;
        }
        var props = node.properties;
        if (!props) return false;
        return matchesAnyKey(props["application.name"], keys)
            || matchesAnyKey(props["application.process.binary"], keys)
            || matchesAnyKey(props["node.name"], keys);
    }

    function hasActiveMpris(keys) {
        var players = Mpris.players.values;
        if (!players) return false;
        for (var i = 0; i < players.length; i++) {
            var p = players[i];
            if (mprisMatches(p, keys) && p.playbackState === MprisPlaybackState.Playing) {
                return true;
            }
        }
        return false;
    }

    function hasAnyMpris(keys) {
        var players = Mpris.players.values;
        if (!players) return false;
        for (var i = 0; i < players.length; i++) {
            if (mprisMatches(players[i], keys)) return true;
        }
        return false;
    }

    // Returns: 1 = active stream, 0 = only paused/inactive streams, -1 = no matching stream found
    function pipewireStreamState(keys) {
        var groups = Pipewire.linkGroups.values;
        if (!groups) return -1;
        var foundAny = false;
        for (var i = 0; i < groups.length; i++) {
            var lg = groups[i];
            if (!lg || !lg.source) continue;
            var src = lg.source;
            if (!src.isStream || src.isSink) continue;
            if (!pipewireNodeMatches(src, keys)) continue;
            foundAny = true;
            if (lg.state === PwLinkState.Active) {
                return 1;
            }
        }
        return foundAny ? 0 : -1;
    }

    function isVideoPlayerActive(appId) {
        var matchedKey = "";
        for (var i = 0; i < videoPlayerKeys.length; i++) {
            if (appId.indexOf(videoPlayerKeys[i]) !== -1) {
                matchedKey = videoPlayerKeys[i];
                break;
            }
        }
        if (matchedKey === "") return false;

        var keys = [matchedKey];
        if (hasAnyMpris(keys)) {
            return hasActiveMpris(keys);
        }
        var pwState = pipewireStreamState(keys);
        if (pwState !== -1) {
            return pwState === 1;
        }
        // Dedicated video player in fullscreen with no MPRIS/PipeWire stream (e.g. muted/silent video)
        return true;
    }

    function isBrowserVideoActive(appId) {
        for (var i = 0; i < browserFamilies.length; i++) {
            var fam = browserFamilies[i];
            if (matchesAnyKey(appId, fam.appKeys)) {
                return hasActiveMpris(fam.mediaKeys) || pipewireStreamState(fam.mediaKeys) === 1;
            }
        }
        return false;
    }

    readonly property bool inhibited: {
        var toplevels = ToplevelManager.toplevels.values;
        if (!toplevels) return false;
        for (var i = 0; i < toplevels.length; i++) {
            var tl = toplevels[i];
            if (!tl || !tl.fullscreen || tl.minimized) continue;
            var appId = (tl.appId || "").toLowerCase();
            if (appId === "") continue;
            if (isVideoPlayerActive(appId) || isBrowserVideoActive(appId)) {
                return true;
            }
        }
        return false;
    }
}
