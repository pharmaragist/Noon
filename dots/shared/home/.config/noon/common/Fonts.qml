pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.data
import qs.common
import qs.common.utils
import qs.common.functions

Singleton {
    id: root

    readonly property QtObject methods: TextUtils
    readonly property bool ignoreVariableSpecs: Mem.options.appearance.font.ignoreSpecs

    readonly property QtObject family: QtObject {
        property string main: Mem.wm.font_main ?? "Google Sans Flex"
        property string monospace: "Iosevka"
        property string display: "Climate Crisis"
        property string emoji: "Noto Color Emoji"
        property string iconMaterial: "Material Symbols Rounded"
    }
    readonly property QtObject candidates: QtObject {
        property list<string> display: [
            "Eat Boy",
            "Modak",
            "Badeen Display",
            "Bagel Fat One",
            "Climate Crisis",
            "Alfa Slab One",
            "Bebas Neue",
            "Bricolage Grotesque",
            "Dorsa",
            "Holtwood One SC",
            "Monoton",
            "Nagasaki",
            "Norse",
            "Notable",
            "Nothing Font (5x7)",
            "Oswald",
            "Pathway Gothic One",
            "Press Start 2P",
            "Six Caps",
            "Space Grotesk",
            "Titan One",
            "Unbounded",
            "UnifrakturCook",
            "UnifrakturMaguntia"
        ]
    }
    readonly property QtObject sizes: QtObject {
        property real scale: Mem.options.appearance.font?.scale ?? 1
        property int verysmall: 12 * scale
        property int small: 14 * scale
        property int normal: 16 * scale
        property int large: 18 * scale
        property int verylarge: 20 * scale
        property int huge: 24 * scale
        property int veryhuge: 28 * scale
        property int subTitle: 32 * scale
        property int title: 46 * scale
    }
    readonly property var _opszRanges: ({
            "materialIcons": [20, 48],
            "numbers": [8, 144],
            "default": [6, 144]
        })

    readonly property var presets: ({
            "main": {
                "family": root.family.main,
                "variableAxes": {
                    "ROND": 100,
                    "wght": 450,
                    "wdth": 92,
                    "opsz": 16,
                    "GRAD": 15
                }
            },
            "banner": {
                "family": root.family.display
            },
            "title": {
                "family": root.family.main,
                "variableAxes": {
                    "ROND": 50,
                    "wght": 550,
                    "wdth": 95,
                    "opsz": 24,
                    "GRAD": 25
                }
            },
            "reading": {
                "family": root.family.main,
                "variableAxes": {
                    "ROND": 25,
                    "wght": 400,
                    "wdth": 98,
                    "opsz": 16,
                    "GRAD": 0
                }
            },
            "mono": {
                "family": root.family.monospace,
                "weight": 550
            },
            "spacedMono": {
                "letterSpacing": 1.5,
                "weight": 900,
                "family": root.family.monospace
            },
            "longNumbers": {
                "family": "Google Sans Flex",
                "variableAxes": {
                    "ROND": 50,
                    "wght": 400,
                    "wdth": 30,
                    "opsz": 72
                }
            },
            "numbers": {
                "family": "Roboto Flex",
                "variableAxes": {
                    "wght": 600,
                    "YTFI": 788,
                    "opsz": 48,
                    "wdth": 60
                }
            },
            "lyrics": {
                "family": "MilligramArabicVariableTrial",
                "variableAxes": {
                    "wght": 450
                }
            },
            "materialIcons": {
                "family": root.family.iconMaterial,
                "variableAxes": {
                    "FILL": 0,
                    "GRAD": 0,
                    "wght": 400,
                    "opsz": 24
                }
            }
        })

    function request(name, size, props = {}) {
        if (!name || !size)
            return;
        const rawSize = typeof size === "string" ? sizes[size] : size;
        const pixelSize = parseInt(props.pixelSize ?? rawSize);
        const spec = presets[name] ?? presets.main;
        const finalSpec = Object.assign({}, spec, props, {
            "pixelSize": pixelSize
        });

        if (ignoreVariableSpecs) {
            delete finalSpec.variableAxes;
        } else if (spec.variableAxes || props.variableAxes) {
            const axes = Object.assign({}, spec.variableAxes, props.variableAxes);
            if ("opsz" in axes && !(props.variableAxes && "opsz" in props.variableAxes)) {
                const range = _opszRanges[name] ?? _opszRanges.default;
                axes.opsz = Math.max(range[0], Math.min(range[1], pixelSize));
            }
            if ("wght" in axes && props.weight !== undefined && !(props.variableAxes && "wght" in props.variableAxes)) {
                axes.wght = props.weight;
            }
            finalSpec.variableAxes = axes;
        }

        return Qt.font(finalSpec);
    }

    function changeSystemFont(family) {
        Quickshell.execDetached([Paths.scripts.syncFonts, "--family", family, "--size", 10]);
        Mem.wm.font_main = family;
        root.family.main = family;
    }
}
