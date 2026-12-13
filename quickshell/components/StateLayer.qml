import QtQuick
import QtQuick.Shapes
import "../Common"

MouseArea {
    id: root

    property bool disabled: false
    property bool showHoverBackground: true
    property real stateOpacity: (showHoverBackground && containsMouse) ? 0.08 : 0

    property real pressX: width / 2
    property real pressY: height / 2
    property real circleRadius: 0
    property real endRadiusAtPress: 0

    property alias color: base.color
    property alias radius: base.radius
    property alias topLeftRadius: base.topLeftRadius
    property alias topRightRadius: base.topRightRadius
    property alias bottomLeftRadius: base.bottomLeftRadius
    property alias bottomRightRadius: base.bottomRightRadius

    readonly property real endRadius: {
        const d1 = distSq(0, 0);
        const d2 = distSq(width, 0);
        const d3 = distSq(0, height);
        const d4 = distSq(width, height);
        return Math.sqrt(Math.max(d1, d2, d3, d4)) * 1.3;
    }

    function distSq(x, y) {
        return (pressX - x) * (pressX - x) + (pressY - y) * (pressY - y);
    }

    function clampR(r) {
        return Math.max(0, Math.min(r, width / 2, height / 2));
    }

    function clamp01(v, lo, hi) {
        return Math.max(lo, Math.min(hi, v));
    }

    function press(x, y) {
        pressX = x;
        pressY = y;
        fadeAnim.complete();
        circleRadius = 0;
        circle.opacity = 0.12;
        endRadiusAtPress = endRadius;
        rippleAnim.restart();
    }

    anchors.fill: parent
    enabled: !disabled
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
    hoverEnabled: true

    onPressed: e => press(e.x, e.y)

    onPressedChanged: {
        if (!pressed && !rippleAnim.running && circle.opacity > 0)
            fadeAnim.start();
    }

    onCircleRadiusChanged: {
        if (!pressed && circleRadius > endRadiusAtPress * 0.99 && !fadeAnim.running)
            fadeAnim.start();
    }

    Anim {
        id: rippleAnim
        alwaysRunToEnd: true
        target: root
        property: "circleRadius"
        to: root.endRadius
        type: Anim.Standard
        duration: AnimTokens.durExpressiveSlowEffects * 2
    }

    Anim {
        id: fadeAnim
        target: circle
        property: "opacity"
        to: 0
        type: Anim.SlowEffects
    }

    Rectangle {
        id: base
        anchors.fill: parent
        opacity: root.stateOpacity
        color: Theme.cOnSurface
        radius: root.parent ? (root.parent.radius || 0) : 0
        topLeftRadius: root.parent && root.parent.topLeftRadius !== undefined ? root.parent.topLeftRadius : radius
        topRightRadius: root.parent && root.parent.topRightRadius !== undefined ? root.parent.topRightRadius : radius
        bottomLeftRadius: root.parent && root.parent.bottomLeftRadius !== undefined ? root.parent.bottomLeftRadius : radius
        bottomRightRadius: root.parent && root.parent.bottomRightRadius !== undefined ? root.parent.bottomRightRadius : radius

        Behavior on color { CAnim {} }
    }

    Shape {
        id: circle
        anchors.fill: parent
        opacity: 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: base.color
            fillGradient: RadialGradient {
                centerX: root.pressX
                centerY: root.pressY
                centerRadius: root.circleRadius
                focalX: centerX
                focalY: centerY

                GradientStop {
                    position: 0
                    color: Qt.alpha(base.color, 1)
                }
                GradientStop {
                    position: root.clamp01(1 - 0.2 * root.endRadius / Math.max(1, root.circleRadius), 0.01, 0.99)
                    color: Qt.alpha(base.color, 1)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(base.color, root.clamp01((root.circleRadius / Math.max(1, root.endRadius) - 0.9) / 0.1, 0, 1))
                }
            }

            startX: root.clampR(base.topLeftRadius)
            startY: 0

            PathLine { x: root.width - root.clampR(base.topRightRadius); y: 0 }
            PathArc {
                relativeX: root.clampR(base.topRightRadius)
                relativeY: root.clampR(base.topRightRadius)
                radiusX: root.clampR(base.topRightRadius)
                radiusY: root.clampR(base.topRightRadius)
            }
            PathLine { x: root.width; y: root.height - root.clampR(base.bottomRightRadius) }
            PathArc {
                relativeX: -root.clampR(base.bottomRightRadius)
                relativeY: root.clampR(base.bottomRightRadius)
                radiusX: root.clampR(base.bottomRightRadius)
                radiusY: root.clampR(base.bottomRightRadius)
            }
            PathLine { x: root.clampR(base.bottomLeftRadius); y: root.height }
            PathArc {
                relativeX: -root.clampR(base.bottomLeftRadius)
                relativeY: -root.clampR(base.bottomLeftRadius)
                radiusX: root.clampR(base.bottomLeftRadius)
                radiusY: root.clampR(base.bottomLeftRadius)
            }
            PathLine { x: 0; y: root.clampR(base.topLeftRadius) }
            PathArc {
                x: root.clampR(base.topLeftRadius)
                y: 0
                radiusX: root.clampR(base.topLeftRadius)
                radiusY: root.clampR(base.topLeftRadius)
            }
        }
    }

    Behavior on stateOpacity {
        Anim { type: Anim.DefaultEffects }
    }
}
