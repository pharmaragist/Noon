import qs.common
import qs.common.utils

JsonAdapter {
    property bool autoTransparencySelection: true
    property bool autoSchemeSelection: false
    property bool autoShellMode: false
    property string mode: "dark"
    property string scheme: "scheme-tonal-spot"
    property string extractedColor: "808080"
    property bool isLive: true
    property bool isBright: false
    property string currentBg: ""
    property string currentFolder: Paths.standard.home + "/Pictures/Wallpapers"
    property string combination: "default"
    property var combinations: [
        {
            "name": "default",
            "contrast": 0,
            "darkness": 0,
            "lightness": 0
        },
        {
            "name": "amoled",
            "contrast": 0,
            "darkness": -0.2,
            "lightness": -0.05
        },
        {
            "name": "pastel",
            "contrast": 0,
            "darkness": 0.1,
            "lightness": -0.1
        }
    ]
}
