import qs.common.utils

JsonAdapter {
    property JO desktop: JO {
        property bool firstRun: true

        property JO blobs: JO {
            property var mobileData: ({})
        }

        property JO shell: JO {
            property bool deload: false
        }

        property JO icons: JO {
            property int iconSize: 48
            property int sortMode: 1
            property bool snapToGrid: true
            property var positions: []
        }
        property JO clock: JO {
            property real x: 0
            property real y: 0
            property real scale: 1
            property real stretchX: 1
            property real stretchY: 1
            property bool docked: false
            property bool placed: false
            property bool horizontal: false
            property real fitX: 0
            property real fitY: 0
            property real fitW: 0
            property real fitH: 0
            property string fitDone: ""
        }
    }

    property JO services: JO {
        property JO kdeconnect: JO {
            property int selectedDeviceIndex: 0
            property var connectedDevices: []
        }

        property JO tasks: JO {
            property list<var> events: []
            property int nextTimerId: 0
            property list<var> presets: [
                { duration: 1500, icon: "timer", name: "Pomodoro" },
                { duration: 300, icon: "coffee", name: "Short Break" },
                { duration: 900, icon: "bed", name: "Long Break" },
                { duration: 5400, icon: "mindfulness", name: "Deep Work" },
                { duration: 1800, icon: "fitness_center", name: "Exercise" },
                { duration: 600, icon: "self_improvement", name: "Meditation" },
                { duration: 900, icon: "flash_on", name: "Quick Task" },
                { duration: 3600, icon: "groups", name: "Meeting" }
            ]
            property list<var> tasks: []
            property list<var> timers: []
        }

        property JO harness: JO {
            property string backend: "opencode"
            property var backendState: ({})
            property var backendIcons: ({
                opencode: "opencode.svg",
                pi: "pi.svg",
                antigravity: "antigravity.svg",
                codex: "codex.svg",
                hermes: "hermes.svg",
                ollama: "ollama-symbolic.svg"
            })
        }

        property JO bookmarks: JO {
            property list<var> firefoxBookmarks: []
            /*
            {
                "id": "",
                "title": "",
                "url": ""
            },
            */
        }

        property JO notes: JO {
            property string currentFile: "note.md"
        }

        property JO notifications: JO {
            property bool silent: false
            property var list: []
        }

        property JO record: JO {
            property bool fullscreen: true
            property bool audio: true
            property int duration: 200
        }

        property JO emojis: JO {
            property list<var> frequentEmojies: []
        }

        property JO nightLight: JO {
            property bool ringLightMode: false
            property bool enabled: false
            property int temperature: 3200
            property real gamma: 1
        }

        property JO beam: JO {
            property string revealReason: ""
        }

        property JO beats: JO {
            property int pageIndex: 0
            property bool shuffleTracks: false
        }
    }

    property JO fonts: JO {
        property JO variableAxes: JO {
            property JO display: JO {
                property int wdth: 118
                property int wght: 100
                property int ital: 100
                property int slnt: 100
                property int opsz: 100
            }
        }
    }

    property JO bar: JO {
        property string currentLayout: "vertical"
        property JO vertical: JO {
            property string position: "left"
            property string layout: "VDynamic"
        }
        property JO horizontal: JO {
            property string position: "top"
            property string layout: "Dynamic"
        }
    }
    property JO sidebar: JO {
        property list<string> _expanded: []
        property list<string> _pinned: []
        property var _sizes: ({})

        property JO appearance: JO {
            property int height: 800
        }

        property var tabIndexCache: ({})
        property JO shelf: JO {
            property list<string> filePaths: []
        }

        property JO widgets: JO {
            property var items: [
                {
                    id: "cal",
                    enabled: true,
                    desktop: true,
                    pin: true,
                    pill: false,
                    size: "large"
                },
                {
                    id: "resources",
                    enabled: true,
                    desktop: true,
                    pin: false,
                    pill: true,
                    size: "large"
                },
                {
                    id: "battery",
                    enabled: false,
                    desktop: false,
                    pin: false,
                    pill: false,
                    size: "normal"
                },
                {
                    id: "bluetooth",
                    enabled: true,
                    desktop: false,
                    pin: true,
                    pill: true,
                    size: "normal"
                },
                {
                    id: "dino",
                    enabled: true,
                    desktop: true,
                    pin: true,
                    pill: true,
                    size: "normal"
                },
                {
                    id: "combo",
                    enabled: true,
                    desktop: false,
                    pin: false,
                    pill: false,
                    size: "normal"
                },
                {
                    id: "media",
                    enabled: false,
                    desktop: false,
                    pin: false,
                    pill: false,
                    size: "normal"
                },
                {
                    id: "net",
                    enabled: false,
                    desktop: false,
                    pin: false,
                    pill: false,
                    size: "normal"
                },
                {
                    id: "simple_clock",
                    enabled: true,
                    desktop: false,
                    pin: false,
                    pill: true,
                    size: "normal"
                },
                {
                    id: "weather",
                    enabled: false,
                    desktop: false,
                    pin: false,
                    pill: false,
                    size: "normal"
                },
                {
                    id: "screentime",
                    enabled: true,
                    desktop: false,
                    pin: false,
                    pill: false,
                    size: "normal"
                }
            ]
        }

        property JO apis: JO {
            property int selectedTab: 0
            property real fontScale: 1
        }
    }

    property JO favorites: JO {
        property var apps: []
        property list<string> recentApps: ["vesktop", "kitty", "spotify", "heroic", "foot", "firefox"]
        property list<string> fastLaunchApps: ["heroic", "codium", "steam"]
        property list<string> desktopApps: ["org.kde.dolphin", "foot"]
    }
}
