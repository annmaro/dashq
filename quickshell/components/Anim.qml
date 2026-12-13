import QtQuick
import "../Common"

NumberAnimation {
    enum Type {
        StandardSmall = 0,
        Standard,
        StandardLarge,
        StandardExtraLarge,
        EmphasizedSmall,
        Emphasized,
        EmphasizedLarge,
        EmphasizedExtraLarge,
        FastSpatial,
        DefaultSpatial,
        SlowSpatial,
        FastEffects,
        DefaultEffects,
        SlowEffects
    }

    property int type: Anim.DefaultSpatial

    duration: {
        if (type === Anim.FastSpatial) return AnimTokens.durExpressiveFastSpatial;
        if (type === Anim.DefaultSpatial) return AnimTokens.durExpressiveDefaultSpatial;
        if (type === Anim.SlowSpatial) return AnimTokens.durExpressiveSlowSpatial;
        if (type === Anim.FastEffects) return AnimTokens.durExpressiveFastEffects;
        if (type === Anim.DefaultEffects) return AnimTokens.durExpressiveDefaultEffects;
        if (type === Anim.SlowEffects) return AnimTokens.durExpressiveSlowEffects;
        if (type < Anim.StandardSmall || type > Anim.SlowEffects) return AnimTokens.durNormal;

        const durs = [AnimTokens.durSmall, AnimTokens.durNormal, AnimTokens.durLarge, AnimTokens.durExtraLarge];
        return durs[type % 4];
    }

    easing.type: Easing.BezierSpline
    easing.bezierCurve: {
        if (type === Anim.FastSpatial) return AnimTokens.curveExpressiveFastSpatial;
        if (type === Anim.DefaultSpatial) return AnimTokens.curveExpressiveDefaultSpatial;
        if (type === Anim.SlowSpatial) return AnimTokens.curveExpressiveSlowSpatial;
        if (type === Anim.FastEffects) return AnimTokens.curveExpressiveFastEffects;
        if (type === Anim.DefaultEffects) return AnimTokens.curveExpressiveDefaultEffects;
        if (type === Anim.SlowEffects) return AnimTokens.curveExpressiveSlowEffects;
        if (type >= Anim.EmphasizedSmall && type <= Anim.EmphasizedExtraLarge) return AnimTokens.curveEmphasized;
        return AnimTokens.curveStandard;
    }
}
