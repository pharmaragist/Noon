import QtQuick
import Quickshell
import qs.common
import qs.common.widgets
import qs.services

QtObject {
    id: root

    readonly property var tweaks: [
        {
            "section": "Appearance",
            "icon": "palette",
            "shell": "Global",
            "items": [
                {
                    "icon": "palette",
                    "name": "Preset",
                    "type": "widget",
                    "widget": "PresetSelector"
                },
                {
                    "icon": "animation",
                    "name": "Animation Curve",
                    "type": "combobox",
                    "values": Object.keys(Animations.curves),
                    "key": "appearance.animations.curve"
                },
                {
                    "visible": Mem.options.appearance.animations.curve === "custom",
                    "icon": "animation",
                    "type": "widget",
                    "widget": "UserAnimationCurveEditor"
                },
                {
                    "icon": "rounded_corner",
                    "name": "Radius",
                    "hint": "Global rounding scale for all shell widgets",
                    "key": "appearance.rounding.preset",
                    "type": "combobox",
                    "values": Object.keys(Rounding.presets)
                },
                {
                    "icon": "rounded_corner",
                    "name": "Screen Corners",
                    "hint": "Dark rounded overlays on screen corners",
                    "key": "desktop.appearance.screenCorners",
                    "type": "combobox",
                    "values": ["Disabled", "Top", "Overlay"]
                },
                {
                    "icon": "font_download",
                    "name": "UI Font",
                    "hint": "QT/GTK Global Font Used",
                    "type": "action",
                    "actionIcon": "font_download",
                    "releaseAction": () => {
                        NoonUtils.spawnApp("Fonts");
                    }
                },
                {
                    "icon": "palette",
                    "name": "Shell Mode",
                    "type": "combobox",
                    "hint": "Shell Presets Overhaul by Noon",
                    "values": ["main", "zen", "nobuntu", "waffle"],
                    "key": "desktop.shell.mode"
                },
                {
                    "icon": "crop",
                    "name": "Depth Wallpaper",
                    "hint": "Depth layering effect on wallpaper foreground",
                    "enableTooltip": false,
                    "key": "desktop.bg.depthMode"
                },
                {
                    "icon": "blur_on",
                    "name": "Shader Wallpaper",
                    "hint": "Render an animated shader instead of the wallpaper",
                    "enableTooltip": false,
                    "key": "desktop.bg.shader.enabled"
                },
                {
                    "icon": "palette",
                    "name": "Tint Icons Images",
                    "hint": "Tint icon images with accent color",
                    "key": "appearance.icons.tint"
                },
                {
                    "icon": "auto_awesome",
                    "name": "Branding Logo",
                    "hint": "Logo of the system",
                    "key": "desktop.branding.logo",
                    "type": "combobox",
                    "values": ["distro", "wm", "symbol", "profile"]
                }
            ]
        },
        {
            "section": "Desktop",
            "icon": "wallpaper",
            "shell": "Global",
            "items": [
                {
                    "icon": "apps",
                    "name": "Icon Theme",
                    "type": "widget",
                    "widget": "SystemIconSelector"
                },
                {
                    "icon": "arrow_selector_tool",
                    "name": "Cursor Theme",
                    "type": "widget",
                    "widget": "CursorSelector"
                },
                {
                    "icon": "notifications",
                    "name": "SoundPack",
                    "key": "desktop.sounds.soundPack",
                    "type": "combobox",
                    "values": Mem.store.services.sounds.availableSounds.map(i => i.name) ?? []
                },
                {
                    "icon": "notifications",
                    "name": "Toasts",
                    "hint": "Show toast notifications on actions",
                    "key": "desktop.toasts.enabled"
                },
                {
                    "icon": "timer",
                    "name": "Desktop Clock",
                    "hint": "Show clock on desktop layer",
                    "key": "desktop.clock.enabled"
                },
                {
                    "icon": "extension",
                    "name": "Widgets",
                    "hint": "Show desktop widgets",
                    "key": "desktop.widgets.enabled"
                },
                {
                    "icon": "apps",
                    "name": "Desktop Icons",
                    "hint": "Show icons on desktop",
                    "key": "desktop.icons.enabled"
                },
                {
                    "icon": "width",
                    "name": "Parallax Effect",
                    "hint": "Wallpaper shifts with workspace",
                    "key": "desktop.bg.parallax.enabled"
                },
                {
                    "icon": "image",
                    "name": "Deload On Fullscreen",
                    "hint": "Hide shell elements when app is fullscreen",
                    "key": "desktop.shell.deloadOnFullscreen"
                },
                {
                    "icon": "zoom_in_map",
                    "name": "Parallax Strength",
                    "type": "sliderStops",
                    "stepValue": 1,
                    "minValue": 0,
                    "maxValue": 5,
                    "hint": "Intensity of wallpaper parallax shift",
                    "key": "desktop.bg.parallax.parallaxLevel"
                }
            ]
        },
        {
            "section": "Effects",
            "icon": "palette",
            "visible": Compositor.isNiri || Mem.options.desktop.bg.shader.enabled,
            "items": [
                {
                    "visible": Compositor.isNiri,
                    "icon": "blur_on",
                    "name": "Current OverView Mode",
                    "type": "combobox",
                    "values": ["none", "shader", "blur"],
                    "key": "desktop.special.currentNiriOverviewMode"
                },
                {
                    "icon": "blur_on",
                    "name": "Shader",
                    "hint": "Shader file used as wallpaper",
                    "type": "combobox",
                    "values": WallpaperService.availableShaders,
                    "key": "desktop.bg.shader.name"
                },
                {
                    "icon": "speed",
                    "name": "Shader Speed",
                    "hint": "Animation speed multiplier",
                    "type": "slider",
                    "minValue": 0,
                    "maxValue": 3,
                    "stepValue": 0.1,
                    "key": "desktop.bg.shader.speed"
                },
                {
                    "icon": "photo_size_select_large",
                    "name": "Shader Quality",
                    "hint": "Render scale; lower is faster",
                    "type": "slider",
                    "minValue": 0.25,
                    "maxValue": 1,
                    "stepValue": 0.05,
                    "key": "desktop.bg.shader.quality"
                },
                {
                    "icon": "frame_rate",
                    "name": "Shader Framerate",
                    "hint": "Animation frame rate; lower is faster",
                    "type": "sliderStops",
                    "minValue": 15,
                    "maxValue": 60,
                    "stepValue": 15,
                    "key": "desktop.bg.shader.framerate"
                },
                {
                    "icon": "palette",
                    "name": "Shader Accent",
                    "hint": "Palette color used as shader accent",
                    "type": "combobox",
                    "values": Colors.paletteTokenNames,
                    "key": "desktop.bg.shader.colorA"
                },
                {
                    "icon": "palette",
                    "name": "Shader Secondary",
                    "hint": "Palette color used as shader secondary",
                    "type": "combobox",
                    "values": Colors.paletteTokenNames,
                    "key": "desktop.bg.shader.colorB"
                },
                {
                    "icon": "palette",
                    "name": "Shader Base",
                    "hint": "Palette color used as shader base",
                    "type": "combobox",
                    "values": Colors.paletteTokenNames,
                    "key": "desktop.bg.shader.colorC"
                },
            ]
        },
        {
            "section": "Compositor",
            "icon": "dashboard",
            "shell": "Global",
            // "visible": Compositor.isHyprland,
            "items": [
                {
                    "icon": "rounded_corner",
                    "name": "Window Rounding",
                    "store": "wm",
                    "key": "rounding",
                    "type": "spin"
                },
                {
                    "icon": "shutter_speed",
                    "name": "Rounding Power",
                    "key": "rounding_power",
                    "type": "sliderStops",
                    "stepValue": 1,
                    "minValue": 1,
                    "maxValue": 4,
                    "store": "wm"
                },
                {
                    "icon": "blur_on",
                    "name": "Blur",
                    "store": "wm",
                    "key": "blur"
                },
                {
                    "icon": "blur_on",
                    "name": "Blur Passes",
                    "store": "wm",
                    "key": "blur_passes",
                    "type": "spin"
                },
                {
                    "icon": "blur_on",
                    "name": "Blur Size",
                    "store": "wm",
                    "key": "blur_size",
                    "type": "spin"
                },
                {
                    "icon": "blur_on",
                    "name": "X Ray",
                    "store": "wm",
                    "key": "xray"
                },
                {
                    "icon": "grain",
                    "name": "Noise",
                    "type": "spin",
                    "store": "wm",
                    "key": "noise"
                },
                {
                    "icon": "dark_mode",
                    "name": "Shadows",
                    "store": "wm",
                    "key": "shadows"
                },
                {
                    "icon": "collapse_content",
                    "name": "Shadows Range",
                    "store": "wm",
                    "key": "shadows_range",
                    "type": "spin"
                },
                {
                    "icon": "collapse_content",
                    "name": "Shadows Power",
                    "store": "wm",
                    "key": "shadows_power",
                    "type": "spin"
                },
                {
                    "icon": "expand_content",
                    "name": "Smart Gaps",
                    "store": "wm",
                    "key": "smart_gaps"
                },
                {
                    "icon": "expand_content",
                    "name": "Gaps Out",
                    "store": "wm",
                    "key": "gaps_out",
                    "type": "spin"
                },
                {
                    "icon": "collapse_content",
                    "name": "Gaps In",
                    "store": "wm",
                    "key": "gaps_in",
                    "type": "spin"
                },
                {
                    "icon": "border_all",
                    "name": "Border Width",
                    "store": "wm",
                    "key": "borders",
                    "type": "sliderStops",
                    "stepValue": 1,
                    "minValue": 0,
                    "maxValue": 5
                },
                {
                    "visible": !!Compositor.currentInfo.layouts ?? false,
                    "icon": "dashboard",
                    "name": "Tiling Layout",
                    "type": "combobox",
                    "store": "wm",
                    "values": Compositor.currentInfo?.layouts ?? [],
                    "key": "layout"
                },
                {
                    "icon": "blur_on",
                    "name": "Animation Style",
                    "type": "combobox",
                    "store": "wm",
                    "key": "animation_style",
                    "values": Compositor?.availableAnimations ?? []
                },
                {
                    "icon": "blur_on",
                    "name": "Animation Scale",
                    "type": "text",
                    "store": "wm",
                    "key": "animation_scale"
                }
            ]
        },
        {
            "section": "Bar",
            "icon": "toolbar",
            "shell": "Main",
            "items": [
                {
                    "icon": "height",
                    "name": "Vertical Mode Style",
                    "type": "combobox",
                    "store": "states",
                    "values": BarData.verticalBarModes,
                    "key": "bar.vertical.layout"
                },
                {
                    "icon": "width",
                    "name": "Horizontal Mode Style",
                    "type": "combobox",
                    "store": "states",
                    "values": BarData.horizontalBarModes,
                    "key": "bar.horizontal.layout"
                },
                {
                    "icon": "border_all",
                    "name": "BarGroup",
                    "hint": "Group bar items into a single capsule",
                    "key": root.expandBarKey("appearance.barGroup")
                },
                {
                    "icon": "border_vertical",
                    "name": "Separator Style",
                    "key": root.expandBarKey("appearance.separatorsMode"),
                    "type": "combobox",
                    "values": BarData.separatorStyles
                },
                {
                    "icon": "width_full",
                    "name": "Size",
                    "key": root.expandBarKey("appearance.size"),
                    "type": "spin",
                    "minValue": 40,
                    "maxValue": 65
                },
                {
                    "icon": "tv",
                    "name": "Show On All Monitors",
                    "hint": "Replicate bar on every monitor",
                    "key": "bar.behavior.showOnAll"
                },
                {
                    "icon": "padding",
                    "name": "Spacing",
                    "type": "spin",
                    "key": BarData.isVertical ? "bar.layout.vertical.map.spacing" : "bar.layout.horizontal.map.spacing"
                },
                {
                    "icon": "font_download",
                    "name": "Show Text When Available",
                    "key": "bar.statusIcons.showTextWhenAvailable"
                },
                {
                    "icon": "battery_full",
                    "name": "Battery Style",
                    "key": "bar.statusIcons.batteryMode",
                    "type": "combobox",
                    "values": ["text", "symbol", "both"]
                },
                {
                    "icon": "123",
                    "name": "Workspaces Number",
                    "type": "spin",
                    "key": "bar.workspaces.number"
                },
                {
                    "icon": "graphic_eq",
                    "name": "Ws Mode",
                    "type": "combobox",
                    "values": WsData.availableModes,
                    "key": "bar.workspaces.displayMode"
                }
            ]
        },
        {
            "section": "Beam",
            "icon": "space_bar",
            "shell": "Main",
            "items": [
                {
                    "icon": "palette",
                    "name": "Beam Default State",
                    "type": "combobox",
                    "values": Object.keys(BeamData?.registry ?? {}),
                    "hint": "Change Default state for beam",
                    "key": "beam.behavior.defaultState"
                },
                {
                    "icon": "palette",
                    "name": "Beam Default Theme",
                    "type": "combobox",
                    "values": Object.keys(BeamData?.availableDefaultThemes ?? {}),
                    "hint": "Change Theme/Layout for beam main content",
                    "key": "beam.appearance.theme"
                },
                {
                    "icon": "tune",
                    "name": "Style",
                    "key": "beam.appearance.style",
                    "type": "combobox",
                    "values": ["float", "bulge", "sharp"]
                },
                {
                    "icon": "tune",
                    "name": "Music Style",
                    "key": "beam.music.style",
                    "type": "combobox",
                    "values": ["Ugly", "HugeDick", "Ipod", "Sleek", "Bitchy"]
                }
            ]
        },
        {
            "section": "Notifications",
            "icon": "notifications",
            "shell": "Main",
            "items": [
                {
                    "icon": "style",
                    "name": "Notifs Style",
                    "hint": "Layout style for the sidebar notifications panel",
                    "key": "sidebar.notifs.style",
                    "type": "combobox",
                    "values": ["Default", "Reversed"]
                },
                {
                    "icon": "notifications",
                    "name": "OSD",
                    "hint": "On-screen display for volume/brightness",
                    "key": "osd.enabled"
                },
                {
                    "icon": "dock_to_bottom",
                    "name": "Bottom OSD",
                    "hint": "Show both volume and brightness OSD at the bottom",
                    "key": "osd.bottomMode"
                }
            ]
        },
        {
            "section": "Sidebar",
            "icon": "view_sidebar",
            "shell": "Main",
            "items": [
                {
                    "icon": "tune",
                    "name": "Style",
                    "key": "sidebar.appearance.style",
                    "values": ["float", "bulge", "sharp"],
                    "type": "combobox"
                },
                {
                    "icon": "tune",
                    "name": "ToolBar Style",
                    "key": "sidebar.appearance.toolbarStyle",
                    "values": ["primary", "secondary", "tertiary"],
                    "type": "combobox"
                },
                {
                    "icon": "width",
                    "name": "Remember Expand State",
                    "hint": "Remember Expand State for each category",
                    "key": "sidebar.behavior.rememberExpanded"
                },
                {
                    "icon": "push_pin",
                    "name": "Remember Pinned State",
                    "hint": "Remember Pinned State for each category",
                    "key": "sidebar.behavior.rememberPinned"
                },
                {
                    "icon": "text_fields",
                    "name": "Navigation Rail Indicator Style",
                    "key": "sidebar.navRail.indicatorStyle",
                    "values": ["pill", "button"],
                    "type": "combobox"
                },
                {
                    "icon": "linear_scale",
                    "name": "Show Sliders",
                    "hint": "Show volume/brightness sliders in sidebar",
                    "key": "sidebar.appearance.showSliders"
                },
                {
                    "icon": "api",
                    "name": "APIs",
                    "key": "sidebar.content.apis"
                },
                {
                    "icon": "swap_horiz",
                    "name": "AI Backend",
                    "hint": "Switch the active agent backend seamlessly",
                    "store": "ai",
                    "key": "backend",
                    "type": "list",
                    "values": Harness.availableBackends
                },
                {
                    "icon": "format_list_numbered",
                    "name": "Recall Limit",
                    "hint": "History messages per page (1-50)",
                    "store": "ai",
                    "key": "recallLimit",
                    "type": "spin"
                },
                {
                    "icon": "history",
                    "name": "Preload Messages",
                    "hint": "Recall the current session on shell start",
                    "store": "ai",
                    "key": "preloadMessages"
                },
                {
                    "icon": "folder",
                    "name": "Session Data Dir",
                    "hint": "Isolate agent state/config here. Empty = default. Reload shell after set",
                    "store": "ai",
                    "key": "sessionDir",
                    "type": "text"
                },
                {
                    "icon": "supervisor_account",
                    "name": "Screen Time",
                    "key": "sidebar.content.screenTime"
                },
                {
                    "icon": "view_agenda",
                    "name": "Shelf",
                    "key": "sidebar.content.shelf"
                },
                {
                    "icon": "music_note",
                    "name": "Beats",
                    "key": "sidebar.content.beats"
                },
                {
                    "icon": "tune",
                    "name": "Tweaks",
                    "key": "sidebar.content.tweaks"
                },
                {
                    "icon": "image",
                    "name": "Wallpapers",
                    "key": "sidebar.content.wallpapers"
                },
                {
                    "icon": "dashboard_2",
                    "name": "Overview",
                    "key": "sidebar.content.overview"
                },
                {
                    "icon": "stylus",
                    "name": "Notes",
                    "key": "sidebar.content.notes"
                }
            ]
        },
        {
            "section": "Media",
            "icon": "music_note",
            "shell": "Main",
            "items": [
                {
                    "icon": "home",
                    "name": "Home Page Style",
                    "type": "combobox",
                    "values": ["Seamless", "PixelPlayer", "MaterialNoon"],
                    "key": "beats.homePageStyle"
                },
                {
                    "icon": "palette",
                    "name": "Adaptive Theme",
                    "key": "beats.adaptiveTheme"
                },
                {
                    "icon": "graphic_eq",
                    "name": "Visualizer Mode",
                    "type": "combobox",
                    "values": ["Filled", "Bars", "Waveform", "CapsuleWaves", "LineGlow", "NeuralMist", "BottomGlow", "CloudOrb", "VoicePills", "WarmBars", "AmbientWash"],
                    "key": "beats.visualizerMode"
                }
            ]
        },
        {
            "section": "Terminal",
            "icon": "code",
            "items": [
                {
                    "icon": "pets",
                    "name": "Pokemon in terminal",
                    "store": "env",
                    "hint": "Needs pokemon-colorscripts",
                    "key": "USE_POKEMON"
                }
            ]
        },
        {
            "section": "Misc",
            "icon": "tune",
            "items": [
                {
                    "icon": "smart_toy",
                    "name": "Buddy",
                    "key": "buddy.enabled"
                },
                {
                    "icon": "donut_large",
                    "name": "Pie Menu",
                    "key": "pie.enabled"
                },
                {
                    "icon": "assistant",
                    "name": "Stt Model",
                    "key": "services.stt.modelName",
                    "type": "combobox",
                    "values": VoiceService.availableModels
                }
            ]
        },
        {
            "section": "System",
            "icon": "settings",
            "shell": "Global",
            "items": [
                {
                    "icon": "dashboard",
                    "name": "Compositor",
                    "type": "combobox",
                    "store": "env",
                    "values": Compositor?.allCompositors.map(i => i.command),
                    "key": "COMPOSITOR"
                },
                {
                    "icon": "hearing",
                    "name": "System Sounds",
                    "hint": "Play audio feedback on actions",
                    "key": "desktop.sounds.enabled"
                },
                {
                    "icon": "mouse",
                    "name": "Faster Scrolling",
                    "hint": "Increase touchpad scroll speed",
                    "key": "interactions.scrolling.fasterTouchpadScroll"
                },
                {
                    "icon": "globe",
                    "name": "Search Engine",
                    "type": "combobox",
                    "values": ["google", "duckduckgo", "yandex", "brave", "startpage"],
                    "key": "networking.searchEngine"
                },
                // TODO: USE DBUS GEOLOCATION SERVICE
                {
                    "icon": "location_on",
                    "name": "Location",
                    "hint": "Default location for weather services",
                    "key": "services.weather.location",
                    "type": "text"
                },
                {
                    "icon": "restart_alt",
                    "name": "Reset Default Settings",
                    "hint": "Resets All Shell Tweaks to its initial state",
                    "type": "action",
                    "actionIcon": "restart_alt",
                    "releaseAction": () => {
                        NoonUtils.trash(Mem.optionsView.path);
                        NoonUtils.inlineTimer(() => {
                            NoonUtils.reload();
                        }, 500);
                    }
                }
            ]
        },
        {
            "section": "Default Applications",
            "icon": "apps",
            "shell": "Global",
            "items": [
                {
                    "icon": "apps",
                    "name": "Choose Mime Types",
                    "type": "action",
                    "actionIcon": "add",
                    "releaseAction": () => {
                        Ipc.call(["sidebar", "reveal", "Xdg"]);
                        Ipc.call(["sidebar", "pin"]);
                    }
                },
                {
                    "icon": "folder_open",
                    "store": "wm",
                    "name": "File Manager",
                    "key": "file_manager",
                    "type": "text"
                },
                {
                    "icon": "language",
                    "store": "wm",
                    "name": "Browser",
                    "key": "browser",
                    "type": "text"
                },
                {
                    "icon": "web",
                    "store": "wm",
                    "name": "Browser Alt",
                    "key": "browser_alt",
                    "type": "text"
                },
                {
                    "icon": "terminal",
                    "store": "wm",
                    "name": "Terminal",
                    "key": "terminal",
                    "type": "text"
                },
                {
                    "icon": "code",
                    "store": "wm",
                    "name": "Terminal Alt",
                    "key": "terminal_alt",
                    "type": "text"
                },
                {
                    "icon": "edit_note",
                    "store": "wm",
                    "name": "Editor",
                    "key": "editor",
                    "type": "text"
                }
            ]
        },
    ]
    function expandBarKey(key) {
        return (BarData.isVertical ? "bar.layout.vertical" : "bar.layout.horizontal") + "." + key;
    }
}
