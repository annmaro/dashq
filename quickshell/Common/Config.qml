pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: config

    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/dashq"
    readonly property string configPath: configDir + "/config.json"
    readonly property string userLayoutsDir: configDir + "/layouts"
    readonly property string builtinLayoutsDir: Qt.resolvedUrl("../layouts/").toString().replace("file://", "")

    readonly property var availablePresets: [
        "default",
        "hyde-classic",
        "hyde-02-sysinfo",
        "hyde-03-split",
        "hyde-07-media",
        "hyde-dock",
        "hyde-12-mpris",
        "hyde-15-cava",
        "hyde-minimal",
        "hyde-bottom",
        "khing-leaf",
        "macos-menu"
    ]

    // Base & preset bar properties
    property string barPreset: "default"
    property string barStyle: "islands"       // full | islands | dock | macos
    property string barPosition: "top"        // top | bottom
    property int barHeight: 40
    property real barOpacity: 0.78
    property int barRadius: 16
    property int barButtonRadius: 10
    property string barGroupShape: "pill"     // pill | pill-left | pill-right | pill-up | pill-down | pill-in | pill-out | leaf | leaf-inverse | square | transparent
    property string barBorderStyle: "none"    // none | solid | solid-bottom | solid-top | dotted | dotted-bottom | dotted-top
    property bool barTransparent: false
    property var barMargin: ({ top: 2, bottom: 0, horizontal: 6 })
    property var barThemeOverride: null

    // Runtime overrides (from BarPresetWidget / IPC) that layer atop the active preset
    property string overridePosition: ""
    property string overrideGroupShape: ""
    property string overrideBorderStyle: ""
    property int overrideTransparent: -1      // -1 = unset, 0 = false, 1 = true

    property var startWidgets: [
        "widgets/LauncherWidget.qml",
        "widgets/TagsWidget.qml",
        "widgets/FocusedWidget.qml"
    ]
    property var centerWidgets: [
        "widgets/ClockWidget.qml",
        "widgets/MusicWidget.qml"
    ]
    property var endWidgets: [
        "widgets/BatteryWidget.qml",
        "widgets/WeatherWidget.qml",
        "widgets/SysinfoWidget.qml",
        "widgets/ClipboardWidget.qml",
        "widgets/BrightnessWidget.qml",
        "widgets/NetworkWidget.qml",
        "widgets/VolumeWidget.qml",
        "widgets/TrayWidget.qml",
        "widgets/NotificationsWidget.qml",
        "widgets/ControlCenterWidget.qml"
    ]
    property var barGroups: ({ start: [], center: [], end: [] })

    property bool weatherHideCity: true
    property string matugenPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/MatugenColors.qml"
    property var controlCenterLayout: [
        { id: "wifi", spanW: 2, spanH: 1 },
        { id: "audio_out", spanW: 2, spanH: 1 },
        { id: "bluetooth", spanW: 2, spanH: 1 },
        { id: "audio_in", spanW: 2, spanH: 1 },
        { id: "dnd", spanW: 2, spanH: 1 },
        { id: "nightmode", spanW: 2, spanH: 1 },
        { id: "vpn", spanW: 2, spanH: 1 },
        { id: "disk", spanW: 2, spanH: 1 }
    ]
    property string lockPamConfig: "login"
    property string lockBackgroundMode: "screenshot"
    property string lockBackgroundPath: ""
    property real lockBlurStrength: 0.85
    property bool lockShowSeconds: false
    property bool lockInhibitOnFullscreenMedia: true

    property var _baseConfig: null
    property var _presetConfig: null
    property bool _usingBuiltinFallback: false

    function expandHome(path) {
        if (typeof path !== "string") return "";
        if (path === "~") return Quickshell.env("HOME") || "";
        if (path.indexOf("~/") === 0) {
            return (Quickshell.env("HOME") || "") + path.slice(1);
        }
        return path;
    }

    function normalizeWidgets(list) {
        if (!Array.isArray(list)) return null;
        var hasObjects = list.some(function(item) {
            return item && typeof item === "object" && typeof item.source === "string";
        });
        if (!hasObjects) {
            return list.filter(function(item) { return typeof item === "string" && item !== ""; });
        }
        return list
            .filter(function(item) { return item && typeof item.source === "string" && item.source !== ""; })
            .slice()
            .sort(function(a, b) {
                var oa = typeof a.order === "number" ? a.order : 50;
                var ob = typeof b.order === "number" ? b.order : 50;
                return oa - ob;
            })
            .map(function(item) { return item.source; });
    }

    function normalizeGroups(rawGroups, fallbackWidgets, defaultShape) {
        if (Array.isArray(rawGroups) && rawGroups.length > 0) {
            return rawGroups.map(function(g) {
                if (typeof g === "string") {
                    return { shape: defaultShape, borderStyle: "", transparent: -1, widgets: [g] };
                }
                var ws = normalizeWidgets(g.widgets || []);
                return {
                    shape: (typeof g.shape === "string" && g.shape !== "") ? g.shape : defaultShape,
                    borderStyle: (typeof g.borderStyle === "string") ? g.borderStyle : "",
                    transparent: (typeof g.transparent === "boolean") ? (g.transparent ? 1 : 0) : -1,
                    widgets: ws || []
                };
            }).filter(function(g) { return g.widgets.length > 0; });
        }
        if (Array.isArray(fallbackWidgets) && fallbackWidgets.length > 0) {
            return [{ shape: defaultShape, borderStyle: "", transparent: -1, widgets: fallbackWidgets }];
        }
        return [];
    }

    function applyMerged() {
        var base = _baseConfig || {};
        var preset = _presetConfig || {};
        var baseBar = base.bar || {};
        var pBar = preset.bar || {};

        var style = (typeof pBar.style === "string") ? pBar.style : (typeof baseBar.style === "string" ? baseBar.style : "full");
        var pos = overridePosition !== "" ? overridePosition : ((typeof pBar.position === "string") ? pBar.position : (typeof baseBar.position === "string" ? baseBar.position : "top"));
        var h = (typeof pBar.height === "number") ? pBar.height : (typeof baseBar.height === "number" ? baseBar.height : 44);
        var op = (typeof pBar.opacity === "number") ? pBar.opacity : (typeof baseBar.opacity === "number" ? baseBar.opacity : 0.78);
        var rad = (typeof pBar.radius === "number") ? pBar.radius : (typeof baseBar.radius === "number" ? baseBar.radius : 16);
        var brad = (typeof pBar.buttonRadius === "number") ? pBar.buttonRadius : (typeof baseBar.buttonRadius === "number" ? baseBar.buttonRadius : (style === "full" ? 0 : 8));
        var gShape = overrideGroupShape !== "" ? overrideGroupShape : ((typeof pBar.groupShape === "string") ? pBar.groupShape : (typeof baseBar.groupShape === "string" ? baseBar.groupShape : "pill"));
        var bStyle = overrideBorderStyle !== "" ? overrideBorderStyle : ((typeof pBar.borderStyle === "string") ? pBar.borderStyle : (typeof baseBar.borderStyle === "string" ? baseBar.borderStyle : "none"));
        var transp = overrideTransparent !== -1 ? (overrideTransparent === 1) : ((typeof pBar.transparent === "boolean") ? pBar.transparent : (typeof baseBar.transparent === "boolean" ? baseBar.transparent : false));
        var mSrc = pBar.margin || baseBar.margin || {};
        var marginObj = {
            top: typeof mSrc.top === "number" ? mSrc.top : ((style === "islands" || style === "dock") && pos === "top" ? 2 : 0),
            bottom: typeof mSrc.bottom === "number" ? mSrc.bottom : ((style === "islands" || style === "dock") && pos === "bottom" ? 2 : 0),
            horizontal: typeof mSrc.horizontal === "number" ? mSrc.horizontal : ((style === "islands" || style === "dock") ? 6 : 0)
        };

        barStyle = style;
        barPosition = pos;
        barHeight = h;
        barOpacity = op;
        barRadius = rad;
        barButtonRadius = brad;
        barGroupShape = gShape;
        barBorderStyle = bStyle;
        barTransparent = transp;
        barMargin = marginObj;
        barThemeOverride = pBar.theme || baseBar.theme || preset.theme || base.theme || null;

        var wSrc = pBar.widgets || baseBar.widgets || {};
        var s = normalizeWidgets(wSrc.start);
        var c = normalizeWidgets(wSrc.center);
        var e = normalizeWidgets(wSrc.end);

        if (s !== null) startWidgets = s;
        else if (pBar.groups) startWidgets = [];
        if (c !== null) centerWidgets = c;
        else if (pBar.groups) centerWidgets = [];
        if (e !== null) endWidgets = e;
        else if (pBar.groups) endWidgets = [];

        var gSrc = pBar.groups || baseBar.groups || {};
        var mergedGroups = {
            start: normalizeGroups(gSrc.start, startWidgets, gShape),
            center: normalizeGroups(gSrc.center, centerWidgets, gShape),
            end: normalizeGroups(gSrc.end, endWidgets, gShape)
        };

        var musicSrc = "widgets/MusicWidget.qml";
        var hasFlatMusic = startWidgets.indexOf(musicSrc) !== -1
            || centerWidgets.indexOf(musicSrc) !== -1
            || endWidgets.indexOf(musicSrc) !== -1;
        if (!hasFlatMusic) {
            centerWidgets = centerWidgets.concat([musicSrc]);
        }

        var hasGroupMusic = ["start", "center", "end"].some(function(sec) {
            return mergedGroups[sec].some(function(g) {
                return g.widgets && g.widgets.indexOf(musicSrc) !== -1;
            });
        });
        if (!hasGroupMusic) {
            mergedGroups.center = mergedGroups.center.concat([{
                shape: gShape,
                borderStyle: "",
                transparent: -1,
                widgets: [musicSrc]
            }]);
        }
        barGroups = mergedGroups;

        if (base.weather && typeof base.weather.hideCity === "boolean") {
            weatherHideCity = base.weather.hideCity;
        }
        if (typeof base.matugenPath === "string" && base.matugenPath !== "") {
            matugenPath = expandHome(base.matugenPath);
        }
        if (base.controlCenter && Array.isArray(base.controlCenter.layout) && base.controlCenter.layout.length > 0) {
            controlCenterLayout = base.controlCenter.layout;
        }
        if (base.lock) {
            if (typeof base.lock.pamConfig === "string" && base.lock.pamConfig !== "") {
                lockPamConfig = base.lock.pamConfig;
            }
            if (typeof base.lock.backgroundMode === "string" && base.lock.backgroundMode !== "") {
                lockBackgroundMode = base.lock.backgroundMode;
            }
            if (typeof base.lock.backgroundPath === "string") {
                lockBackgroundPath = expandHome(base.lock.backgroundPath);
            }
            if (typeof base.lock.blurStrength === "number") {
                lockBlurStrength = Math.max(0.0, Math.min(1.0, base.lock.blurStrength));
            }
            if (typeof base.lock.showSeconds === "boolean") {
                lockShowSeconds = base.lock.showSeconds;
            }
            if (typeof base.lock.inhibitOnFullscreenMedia === "boolean") {
                lockInhibitOnFullscreenMedia = base.lock.inhibitOnFullscreenMedia;
            }
        }
    }

    function applyText(rawText) {
        if (!rawText || rawText.trim() === "") return;
        try {
            var data = JSON.parse(rawText);
            _baseConfig = data;
            if (data.bar) {
                if (typeof data.bar.preset === "string" && data.bar.preset !== "" && data.bar.preset !== barPreset) {
                    barPreset = data.bar.preset;
                    _usingBuiltinFallback = false;
                }
                if (typeof data.bar.position === "string" && data.bar.position !== "") {
                    overridePosition = data.bar.position;
                }
                if (typeof data.bar.groupShape === "string" && data.bar.groupShape !== "") {
                    overrideGroupShape = data.bar.groupShape;
                }
                if (typeof data.bar.borderStyle === "string" && data.bar.borderStyle !== "") {
                    overrideBorderStyle = data.bar.borderStyle;
                }
                if (typeof data.bar.transparent === "boolean") {
                    overrideTransparent = data.bar.transparent ? 1 : 0;
                }
            }
            applyMerged();
        } catch (e) {}
    }

    function applyPresetText(rawText) {
        if (!rawText || rawText.trim() === "") {
            _presetConfig = null;
            applyMerged();
            return;
        }
        try {
            _presetConfig = JSON.parse(rawText);
            applyMerged();
        } catch (e) {}
    }

    function persistConfigPatch(patchFn) {
        var data = _baseConfig ? JSON.parse(JSON.stringify(_baseConfig)) : {};
        if (!data.bar) data.bar = {};
        patchFn(data);
        _baseConfig = data;
        var out = JSON.stringify(data, null, 2);
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$1\" && printf '%s\\n' \"$3\" > \"$2\"",
            "dashq-save-cfg", configDir, configPath, out
        ]);
    }

    function setPreset(name) {
        if (!name || name === "") return;
        overridePosition = "";
        overrideGroupShape = "";
        overrideBorderStyle = "";
        overrideTransparent = -1;
        _usingBuiltinFallback = false;
        _presetConfig = null;
        barPreset = name;
        persistConfigPatch(function(data) {
            data.bar.preset = name;
            delete data.bar.position;
            delete data.bar.groupShape;
            delete data.bar.borderStyle;
            delete data.bar.transparent;
        });
        presetView.reload();
        applyMerged();
    }

    function nextPreset() {
        var idx = availablePresets.indexOf(barPreset);
        var nextIdx = (idx + 1) % availablePresets.length;
        setPreset(availablePresets[nextIdx]);
    }

    function prevPreset() {
        var idx = availablePresets.indexOf(barPreset);
        var prevIdx = idx <= 0 ? (availablePresets.length - 1) : (idx - 1);
        setPreset(availablePresets[prevIdx]);
    }

    function setPosition(pos) {
        if (pos !== "top" && pos !== "bottom") return;
        overridePosition = pos;
        persistConfigPatch(function(data) { data.bar.position = pos; });
        applyMerged();
    }

    function setGroupShape(shape) {
        overrideGroupShape = shape;
        persistConfigPatch(function(data) { data.bar.groupShape = shape; });
        applyMerged();
    }

    function setBorderStyle(border) {
        overrideBorderStyle = border;
        persistConfigPatch(function(data) { data.bar.borderStyle = border; });
        applyMerged();
    }

    function setTransparent(flag) {
        overrideTransparent = flag ? 1 : 0;
        persistConfigPatch(function(data) { data.bar.transparent = !!flag; });
        applyMerged();
    }

    function setStyle(style) {
        if (!style) return;
        if (!_baseConfig) _baseConfig = {};
        if (!_baseConfig.bar) _baseConfig.bar = {};
        _baseConfig.bar.style = style;
        if (_presetConfig && _presetConfig.bar) _presetConfig.bar.style = style;
        persistConfigPatch(function(data) { data.bar.style = style; });
        applyMerged();
    }

    FileView {
        id: configView
        path: config.configPath
        watchChanges: true
        onLoaded: config.applyText(configView.text())
        onFileChanged: reload()
    }

    FileView {
        id: presetView
        path: config.barPreset !== ""
            ? (config._usingBuiltinFallback
                ? (config.builtinLayoutsDir + config.barPreset + ".json")
                : (config.userLayoutsDir + "/" + config.barPreset + ".json"))
            : ""
        watchChanges: true
        onLoaded: config.applyPresetText(presetView.text())
        onLoadFailed: {
            if (!config._usingBuiltinFallback) {
                config._usingBuiltinFallback = true;
            } else {
                config._presetConfig = null;
                config.applyMerged();
            }
        }
        onFileChanged: reload()
    }
}
