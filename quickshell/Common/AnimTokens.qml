pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: animTokens

    // Material 3 durations (ms) from caelestia-shell-mango
    readonly property int durSmall: 200
    readonly property int durNormal: 400
    readonly property int durLarge: 600
    readonly property int durExtraLarge: 1000
    readonly property int durExpressiveFastSpatial: 350
    readonly property int durExpressiveDefaultSpatial: 500
    readonly property int durExpressiveSlowSpatial: 650
    readonly property int durExpressiveFastEffects: 150
    readonly property int durExpressiveDefaultEffects: 200
    readonly property int durExpressiveSlowEffects: 300

    // Material 3 cubic-bezier spline curves (c1x, c1y, c2x, c2y, endX, endY)
    readonly property var curveEmphasized: [0.05, 0, 2.0 / 15.0, 0.06, 1.0 / 6.0, 0.4, 5.0 / 24.0, 0.82, 0.25, 1, 1, 1]
    readonly property var curveEmphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property var curveEmphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var curveStandard: [0.2, 0, 0, 1, 1, 1]
    readonly property var curveStandardAccel: [0.3, 0, 1, 1, 1, 1]
    readonly property var curveStandardDecel: [0, 0, 0, 1, 1, 1]
    readonly property var curveExpressiveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var curveExpressiveDefaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var curveExpressiveSlowSpatial: [0.39, 1.29, 0.35, 0.98, 1, 1]
    readonly property var curveExpressiveFastEffects: [0.31, 0.94, 0.34, 1, 1, 1]
    readonly property var curveExpressiveDefaultEffects: [0.34, 0.8, 0.34, 1, 1, 1]
    readonly property var curveExpressiveSlowEffects: [0.34, 0.88, 0.34, 1, 1, 1]
}
