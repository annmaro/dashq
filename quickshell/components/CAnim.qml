import QtQuick
import "../Common"

ColorAnimation {
    duration: AnimTokens.durExpressiveSlowEffects
    easing.type: Easing.BezierSpline
    easing.bezierCurve: AnimTokens.curveExpressiveSlowEffects
}
