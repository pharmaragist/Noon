import QtQuick
import Quickshell

import qs.common
import qs.services
import qs.common.utils

JsonAdapter {
    property JO appearance: JO {
        property JO animations: JO {
            property bool bouncyPanels: true
            property string curve: "emphasized"
            property real scale: 1
            property list<real> userCurve: [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1]
            property var userPresets: ({})
        }

        property JO colors: JO {
            property string palettePath: "auto"
        }

        property JO font: JO {
            property bool ignoreSpecs: false
            property real scale: 1
        }

        property JO icons: JO {
            property bool tint: false
        }

        property JO rounding: JO {
            property string preset: "normal"
        }

        property JO scale: JO {
            property real frame: 0.5
            property real padding: 1
        }

        property JO transparency: JO {
            property bool enabled: false
            property real scale: 0.075
        }

        property string preset: "Hugged"

        property list<var> presets: [
            {
                name: "Zen",
                description: "Sharp corners, opaque surfaces, minimal gaps, snappy motion",
                values: {
                    "Mem.options.desktop.appearance.screenCorners": "Disabled",
                    "Mem.options.appearance.rounding.preset": "sharp",
                    "Mem.options.sidebar.appearance.style": "sharp",
                    "Mem.options.beam.appearance.style": "sharp",
                    "Mem.options.appearance.transparency.enabled": false,
                    "Mem.options.desktop.widgets.enabled": false,
                    "Mem.wm.rounding": 0,
                    "Mem.wm.borders": 0,
                    "Mem.wm.gaps_out": 2,
                    "Mem.wm.gaps_in": 2,
                    "Mem.wm.blur": false,
                    "Mem.wm.shadows": false,
                    "Mem.wm.animation_style": "snappy",
                    "Mem.wm.allow_tearing": false
                }
            },
            {
                name: "Hugged",
                description: "Framed screen, bulge bar, large rounding, generous gaps, bouncy motion",
                values: {
                    "Mem.options.desktop.appearance.screenCorners": "Overlay",
                    "Mem.options.appearance.rounding.preset": "large",
                    "Mem.options.sidebar.appearance.style": "float",
                    "Mem.options.beam.appearance.style": "bulge",
                    "Mem.wm.borders": 1,
                    "Mem.wm.gaps_out": 12,
                    "Mem.wm.gaps_in": 6,
                    "Mem.wm.blur": false,
                    "Mem.wm.shadows": false,
                    "Mem.wm.animation_style": "bouncy",
                    "Mem.wm.allow_tearing": false
                }
            },
            {
                name: "Float",
                description: "Floating bar and rail, balanced rounding, medium gaps, bouncy motion",
                values: {
                    "Mem.options.desktop.appearance.screenCorners": "Overlay",
                    "Mem.options.appearance.rounding.preset": "normal",
                    "Mem.options.sidebar.appearance.style": "float",
                    "Mem.options.beam.appearance.style": "float",
                    "Mem.wm.borders": 1,
                    "Mem.wm.gaps_out": 10,
                    "Mem.wm.gaps_in": 5,
                    "Mem.wm.blur": false,
                    "Mem.wm.shadows": false,
                    "Mem.wm.allow_tearing": false,
                    "Mem.wm.animation_style": "bouncy"
                }
            },
            {
                name: "Gaming",
                extend: "Zen",
                description: "Zero borders and gaps with tearing enabled for lowest latency",
                values: {
                    "Mem.wm.allow_tearing": true,
                    "Mem.wm.borders": 0,
                    "Mem.wm.gaps_out": 0,
                    "Mem.wm.gaps_in": 0,
                    "Mem.wm.blur": false,
                    "Mem.wm.shadows": false,
                    "Mem.wm.animation_style": "snappy"
                }
            }
        ]
    }

    property JO apps: JO {
        property JO defaults: JO {
            property string bluetooth: "kcmshell6 kcm_bluetooth"
            property string network: "plasmawindowed org.kde.plasma.networkmanagement"
            property string networkEthernet: "kcmshell6 kcm_networkmanagement"
        }
    }

    property JO audio: JO {
        property JO protection: JO {
            property bool enabled: false
            property real maxAllowed: 150
            property real maxAllowedIncrease: 100
        }
    }

    property JO bar: JO {
        property JO behavior: JO {
            property bool showOnAll: true
        }

        property JO layout: JO {
            property JO horizontal: JO {
                property JO appearance: JO {
                    property bool barGroup: false
                    property string maxModuleSize: "normal"
                    property string separatorsMode: "thin"
                    property int size: 50
                }

                property JO map: JO {
                    property list<string> centerArea: ["media", "separator", "clock"]
                    property list<string> leftArea: ["workspaces"]
                    property list<string> rightArea: ["inlineTray", "materialStatusIcons"]
                    property int spacing: 5
                }

                property list<var> presets: [
                    {
                        "name": "default",
                        "spacing": 5,
                        "leftArea": ["workspaces"],
                        "centerArea": ["media", "separator", "clock"],
                        "rightArea": ["inlineTray", "materialStatusIcons"]
                    }
                ]
            }

            property JO vertical: JO {
                property JO appearance: JO {
                    property bool barGroup: false
                    property string maxModuleSize: "normal"
                    property string separatorsMode: "thin"
                    property int size: 50
                }

                property JO map: JO {
                    property list<string> bottomArea: ["workspaces", "separator", "clock", "separator", "keyboard"]
                    property list<string> centerArea: []
                    property list<string> topArea: ["materialStatusIcons", "inlineTray"]
                    property int spacing: 5
                }

                property list<var> presets: [
                    {
                        "name": "default",
                        "bottomArea": [
                            "workspaces",
                            "separator",
                            "clock",
                            "separator",
                            "keyboard"
                        ],
                        "centerArea": [],
                        "spacing": 5,
                        "topArea": [
                            "materialStatusIcons",
                            "inlineTray"
                        ]
                    },
                    {
                        "name": "centered",
                        "spacing": 6,
                        "bottomArea": ["keyboard", "separator", "materialStatusIcons"],
                        "centerArea": ["media", "separator", "workspaces", "separator", "clock"],
                        "topArea": ["logo", "inlineTray"]
                    }
                ]
            }
        }

        property JO resources: JO {
            property bool alwaysShow: false
            property list<string> enabledMetrics: ["memory", "cpu_temp", "cpu_usage", "swap"]
        }

        property JO statusIcons: JO {
            property string batteryMode: "symbol"
            property list<string> enabledStatusIcons: ["network", "bluetooth", "overheat", "polkit", "silent", "battery", "record", "mute"]
            property bool showTextWhenAvailable: false
            property bool useLegacyBatteryIcons: false
        }

        property JO workspaces: JO {
            property string customFallback: "●"
            property list<string> customMapping: []
            property string displayMode: "normal"
            property bool genericSymbols: false
            property int number: 6
            property bool showBigAppOnly: false
            property string unicodeChar: "●"
            property string unicodeMode: "unicode"
        }
    }

    property JO battery: JO {
        property bool automaticSuspend: true
        property int critical: 5
        property int low: 20
        property int suspend: 2
    }

    property JO beam: JO {
        property JO appearance: JO {
            property string style: "float"
            property string theme: "default"
        }

        property JO behavior: JO {
            property string defaultState: "launch"
            property bool enableApplets: true
            property list<string> enabledApplets: ["music", "weather"]
        }

        property JO content: JO {
            property list<string> quickActionsBookmarks: ["https://www.google.com", "https://www.youtube.com", "https://www.reddit.com", "https://claude.ai/new", "https://gemini.google.com"]
            property list<var> quickActionsTools: []
        }

        property JO music: JO {
            property string style: "Bitchy"
        }
    }

    property JO beats: JO {
        property bool adaptiveTheme: true
        property string directory: Paths.methods.trim(Paths.standard.music)
        property list<string> excludedPlayers: ["playerctld", "kdeconnectd"]
        property list<string> folders: []
        property string homePageStyle: "Seamless"
        property bool persistentMode: true
        property bool showLyrics: true
        property string visualizerMode: "Filled"
    }

    property JO buddy: JO {
        property int bubbleMs: 3400
        property bool enabled: true
        property int idleActMs: 14000
        property string mode: "bulge"
        property string personality: "roasty"
        property int size: 55
        property string style: "cat"
    }

    property JO desktop: JO {
        property JO appearance: JO {
            property string screenCorners: "Overlay"
        }

        property JO bg: JO {
            property JO live: JO {
                property int framerate: 24
            }

            property JO parallax: JO {
                property bool allWorkspaces: true
                property bool enabled: true
                property bool mouseEnabled: true
                property int parallaxLevel: 1
            }

            property JO shader: JO {
                property string colorA: "primary"
                property string colorB: "tertiary"
                property string colorC: "background"
                property bool enabled: false
                property int framerate: 30
                property string name: "aurora"
                property real quality: 0.5
                property real speed: 1
            }

            property bool autoProcessFg: false
            property bool depthMode: false
        }

        property JO branding: JO {
            property JO distroInfo: JO {
                property string icon: "arch-symbolic"
                property string id: "unknown"
                property string name: "Unknown"
            }

            property string logo: "distro"
            property string materialSymbol: "auto_awesome"
        }

        property JO clock: JO {
            property bool enabled: false
            property string font: "Climate Crisis"
        }

        property JO icons: JO {
            property string currentIconTheme: "Breeze"
            property bool enabled: false
            property var regexSubstitutions: [
                {
                    "regex": /^steam_app_(\d+)$/,
                    "replace": "steam_icon_$1"
                },
                {
                    "regex": /Minecraft.*/,
                    "replace": "minecraft"
                },
                {
                    "regex": /.*polkit.*/,
                    "replace": "system-lock-screen"
                },
                {
                    "regex": /gcr.prompter/,
                    "replace": "system-lock-screen"
                }
            ]
            property var substitutions: ({
                    "dev.zed.zed": "zed",
                    "code-url-handler": "visual-studio-code",
                    "Code": "visual-studio-code",
                    "gnome-tweaks": "org.gnome.tweaks",
                    "pavucontrol-qt": "pavucontrol",
                    "wps": "wps-office2019-kprometheus",
                    "wpsoffice": "wps-office2019-kprometheus",
                    "footclient": "foot",
                    "zen": "zen-browser",
                    "brave-browser": "brave-desktop"
                })
        }

        property JO shell: JO {
            property bool deloadOnFullscreen: false
            property string mode: "main"
        }

        property JO sounds: JO {
            property bool enabled: true
            property real level: 0.85
            property string soundPack: "freedesktop"
        }

        property JO special: JO {
            property string currentNiriOverviewMode: "blur" // ["none","shader","blur"]
        }

        property JO toasts: JO {
            property bool enabled: true
        }

        property JO widgets: JO {
            property bool enabled: false
        }
    }

    property JO hacks: JO {
        property int arbitraryRaceConditionDelay: 200
    }

    property JO interactions: JO {
        property JO scrolling: JO {
            property bool fasterTouchpadScroll: true
            property int mouseScrollDeltaThreshold: 120
            property int mouseScrollFactor: 120
            property int touchpadScrollFactor: 600
        }
    }

    property JO looks: JO {
        property bool autoSchemeSelection: false
        property bool autoShellMode: false
        property bool autoTransparencySelection: true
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
        property string currentBg: ""
        property string currentFolder: "file://" + Paths.standard.home + "/Pictures/Wallpapers"
        property string extractedColor: "808080"
        property bool isBright: false
        property bool isLive: true
        property string mode: "dark"
        property string scheme: "scheme-tonal-spot"
    }

    property JO networking: JO {
        property string searchEngine: "google"
        property string userAgent: "hyprnoon/3.0 (contact: github.com/pharmaracist"
    }

    property JO osd: JO {
        property bool bottomMode: false
        property bool enabled: true
        property int timeout: 2000
    }

    property JO pie: JO {
        property bool enabled: true
        property JO appearance: JO {
            property int radius: 108
            property int innerRadius: 54
            property int childInnerRadius: 116
            property int childOuterRadius: 168
            property int flarePx: 7
            property bool animationsEnabled: true
        }
        property JO behavior: JO {
            property string positionMode: "cursor" // "cursor" | "center" | "fixed"
            property int fixedX: 0
            property int fixedY: 0
            property int postCloseDelayMs: 55
            property int postFocusDelayMs: 80
        }
    }

    property JO services: JO {
        property JO harness: JO {
            property real fontScale: 1.0
            property int recallLimit: 10
            property bool preloadMessages: false
            property string sessionDir: Paths.services.harnessDir
        }

        property JO autoExec: JO {
            property list<string> apps: ["vesktop", "telegram-desktop"]
        }

        property JO backlight: JO {
            property string device: "dell::kbd_backlight"
        }

        property JO idle: JO {
            property bool inhibit: false
            property int timeOut: 120
        }

        property JO liveVoice: JO {
            property bool freshSession: true
            property string language: "en"
            property string policy: "external"
            property string provider: "edge_tts"
            property int restartDelayMs: 250
            property real speed: 1.0
            property string voice: "en-US-AriaNeural"
        }

        property JO nightLight: JO {
            property int autoDayTemp: 6400
            property string autoEnd: "06:00"
            property int autoNightTemp: 3500
            property bool autoNightLightCycle: false
            property string autoStart: "20:00"
        }

        property JO search: JO {
            property bool sloppy: false
        }

        property JO stt: JO {
            property bool autoStartServer: true
            property bool copyToClipboard: true
            property string language: "en"
            property string modelName: "ggml-small.en-q5_1.bin"
            property string policy: "external"
            property string provider: ""
            property string vulkanDevice: "0"
        }

        property JO time: JO {
            property bool use12HourFormat: true
        }

        property JO translator: JO {
            property string sourceLanguage: "auto"
            property string targetLanguage: "العربية"
        }

        property JO tts: JO {
            property string language: "en"
            property string mode: "off"
            property string policy: "external"
            property string provider: "edge_tts"
            property real speed: 1.0
            property string voice: "en-US-AriaNeural"
        }

        property JO wakeWord: JO {
            property real boost: 2.4
            property bool chime: true
            property int cooldownMs: 2500
            property bool enabled: false
            property list<string> phrases: ["hey noon", "ok noon", "okay noon"]
            property real threshold: 0.12
        }

        property JO wallpapers: JO {
            property string order: "Name"
        }

        property JO weather: JO {
            property string location: "Cairo"
            property bool useFehrenheit: false
        }
    }

    property JO sidebar: JO {
        property JO appearance: JO {
            property bool alternateListStripes: true
            property real itemListScale: 1
            property bool showSliders: true
            property bool showVolumeInputSlider: false
            property string style: "float"
            property string toolbarStyle: "tertiary"
        }

        property JO behavior: JO {
            property bool enableResizeOverlay: true
            property bool rememberExpanded: true
            property bool rememberPinned: false
        }

        property JO content: JO {
            property bool apis: true
            property bool apps: true
            property bool beats: true
            property bool notifs: true
            property bool notes: true
            property bool overview: false
            property bool screenTime: true
            property bool session: true
            property bool shelf: true
            property bool timers: true
            property bool tweaks: true
            property bool wallpapers: true
        }

        property JO navRail: JO {
            property string indicatorStyle: "button"
        }

        property JO notifs: JO {
            property string style: "Default"
        }
    }
}
