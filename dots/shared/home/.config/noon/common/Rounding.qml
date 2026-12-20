pragma Singleton
import QtQuick
import qs.common.utils

Singleton {
    readonly property real scale: presets[(Mem.options.appearance.rounding.preset ?? "normal")]
    readonly property int verytiny: Math.round(2 * scale)
    readonly property int tiny: Math.round(6 * scale)
    readonly property int verysmall: Math.round(8 * scale)
    readonly property int small: Math.round(10 * scale)
    readonly property int normal: Math.round(14 * scale)
    readonly property int large: Math.round(18 * scale)
    readonly property int verylarge: Math.round(22 * scale)
    readonly property int huge: Math.round(24 * scale)
    readonly property int veryhuge: Math.round(26 * scale)
    readonly property int massive: Math.round(30 * scale)
    readonly property int silly: Math.round(34 * scale)
    readonly property int full: Math.round(999 * scale)
    onHugeChanged: Mem.wm.rounding = this.huge

    readonly property var presets: {
        "sharp": 0,
        "tiny": 0.25,
        "small": 0.5,
        "normal": 1.0,
        "large": 1.5,
        "veryLarge": 1.75
    }
}
