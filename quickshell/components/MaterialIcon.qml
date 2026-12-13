import QtQuick
import "../Common"

Text {
    id: root

    property real fill: 0
    property int grade: Theme.isDark ? -25 : 0
    property int iconSize: 18
    property int weightNum: 400
    property bool animate: false

    renderType: Text.NativeRendering
    textFormat: Text.PlainText
    color: Theme.cOnSurface
    font.family: "Material Symbols Rounded"
    font.pixelSize: iconSize
    font.weight: Font.Normal
    font.variableAxes: ({
        "FILL": fill,
        "GRAD": grade,
        "opsz": iconSize,
        "wght": weightNum
    })

    Behavior on color {
        CAnim {}
    }

    Behavior on text {
        enabled: root.animate

        SequentialAnimation {
            Anim {
                target: root
                property: "opacity"
                to: 0
                type: Anim.FastEffects
            }
            PropertyAction {}
            Anim {
                target: root
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
        }
    }
}
