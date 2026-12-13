import QtQuick
import QtQuick.Layouts
import "../Common"

Rectangle {
    id: island
    property var barRoot: null
    property var barWindow: null
    property var widgets: []
    property string shape: Config.barGroupShape
    property string borderStyle: Config.barBorderStyle
    property bool isTransparent: Config.barTransparent

    readonly property int r: Config.barRadius
    readonly property bool isBottom: Config.barPosition === "bottom"
    readonly property bool noChrome: shape === "transparent" || isTransparent
    readonly property string effBorder: noChrome ? "none" : (borderStyle !== "" ? borderStyle : Config.barBorderStyle)

    topLeftRadius: {
        if (shape === "square" || shape === "transparent") return 0;
        if (shape === "pill" || shape === "pill-left" || shape === "pill-up" || shape === "leaf") return r;
        if (shape === "pill-in") return isBottom ? r : 0;
        if (shape === "pill-out") return isBottom ? 0 : r;
        return 0;
    }
    topRightRadius: {
        if (shape === "square" || shape === "transparent") return 0;
        if (shape === "pill" || shape === "pill-right" || shape === "pill-up" || shape === "leaf-inverse") return r;
        if (shape === "pill-in") return isBottom ? r : 0;
        if (shape === "pill-out") return isBottom ? 0 : r;
        return 0;
    }
    bottomLeftRadius: {
        if (shape === "square" || shape === "transparent") return 0;
        if (shape === "pill" || shape === "pill-left" || shape === "pill-down" || shape === "leaf-inverse") return r;
        if (shape === "pill-in") return isBottom ? 0 : r;
        if (shape === "pill-out") return isBottom ? r : 0;
        return 0;
    }
    bottomRightRadius: {
        if (shape === "square" || shape === "transparent") return 0;
        if (shape === "pill" || shape === "pill-right" || shape === "pill-down" || shape === "leaf") return r;
        if (shape === "pill-in") return isBottom ? 0 : r;
        if (shape === "pill-out") return isBottom ? r : 0;
        return 0;
    }

    color: (noChrome || !hasVisibleWidget) ? "transparent" : Theme.cSurfaceContainer
    border.width: (hasVisibleWidget && (effBorder === "solid" || effBorder === "dotted")) ? 1 : 0
    border.color: {
        if (effBorder === "dotted") return Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.55);
        if (effBorder === "solid") return Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.55);
        if (noChrome) return "transparent";
        return Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.28);
    }

    property bool hasVisibleWidget: false
    property int _visVersion: 0
    function recomputeVisible() {
        var any = false;
        for (var i = 0; i < widgetRepeater.count; i++) {
            var ldr = widgetRepeater.itemAt(i);
            if (ldr && ldr.widgetVisible) {
                any = true;
                break;
            }
        }
        hasVisibleWidget = any;
        _visVersion += 1;
    }

    function hasVisibleBefore(idx) {
        var _v = _visVersion;
        for (var i = 0; i < idx && i < widgetRepeater.count; i++) {
            var ldr = widgetRepeater.itemAt(i);
            if (ldr && ldr.widgetVisible) return true;
        }
        return false;
    }

    onWidgetsChanged: Qt.callLater(recomputeVisible)
    opacity: hasVisibleWidget ? 1 : 0
    enabled: hasVisibleWidget
    clip: true
    implicitHeight: hasVisibleWidget ? Math.max(32, Config.barHeight - 4) : 0
    implicitWidth: hasVisibleWidget ? (row.implicitWidth + 14) : 0

    Behavior on color {
        CAnim {}
    }

    // Top / bottom hairline border variants (from HyDE styles/borders/*.css)
    Rectangle {
        visible: island.hasVisibleWidget && (island.effBorder === "solid-top" || island.effBorder === "dotted-top")
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        height: island.effBorder === "dotted-top" ? 2 : 1
        color: island.effBorder === "dotted-top"
            ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.70)
            : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.65)
    }

    Rectangle {
        visible: island.hasVisibleWidget && (island.effBorder === "solid-bottom" || island.effBorder === "dotted-bottom")
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        height: island.effBorder === "dotted-bottom" ? 2 : 1
        color: island.effBorder === "dotted-bottom"
            ? Qt.rgba(Theme.cPrimary.r, Theme.cPrimary.g, Theme.cPrimary.b, 0.70)
            : Qt.rgba(Theme.cOutline.r, Theme.cOutline.g, Theme.cOutline.b, 0.65)
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 0

        Repeater {
            id: widgetRepeater
            model: island.widgets
            delegate: Loader {
                required property int index
                required property string modelData
                readonly property bool widgetVisible: item !== null && item.visible
                onWidgetVisibleChanged: island.recomputeVisible()
                Layout.preferredWidth: widgetVisible ? item.implicitWidth : 0
                Layout.preferredHeight: widgetVisible ? item.implicitHeight : 0
                Layout.minimumWidth: widgetVisible ? item.implicitWidth : 0
                Layout.maximumWidth: widgetVisible ? item.implicitWidth : 0
                Layout.leftMargin: (widgetVisible && island.hasVisibleBefore(index)) ? 2 : 0
                Layout.alignment: Qt.AlignVCenter
                source: "../" + modelData
                onLoaded: {
                    if ("barRoot" in item) item.barRoot = island.barRoot;
                    if ("barWindow" in item) item.barWindow = island.barWindow;
                    island.recomputeVisible();
                }
            }
        }
    }
}
