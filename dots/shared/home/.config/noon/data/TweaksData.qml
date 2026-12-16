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
                    "type": "combobox",
                    "values": root.appearancePresets.map(i => i.name),
                    "key": "appearance.preset"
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
                    "name": "Screen Borders",
                    "hint": "Adds Frame Arround Desktop",
                    "key": "desktop.enableFrame"
                },
                {
                    "icon": "rounded_corner",
                    "name": "Screen Corners",
                    "hint": "Dark rounded overlays on screen corners",
                    "key": "desktop.screenCorners",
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
                    "values": ["main", "zen", "xp", "nobuntu"],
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
                    "key": "desktop.bg.enableShaderWallpaper"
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
                },
                {
                    "icon": "palette",
                    "name": "Widgets Bg Mode",
                    "hint": "Desktop Widgets Bg Style (Non-Shader)",
                    "key": "desktop.widgets.mode",
                    "type": "combobox",
                    "values": ["col", "grad"]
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
                    "key": "desktop.behavior.sounds.soundPack",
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
                    "icon": "notifications_active",
                    "name": "Notifications Position",
                    "hint": "Where popup notifications appear",
                    "key": "desktop.popups.notifications",
                    "type": "combobox",
                    "values": ["TopCenter", "TopRight", "TopLeft", "BottomCenter", "BottomRight", "bottomLeft", "Disabled"]
                },
                {
                    "store": "states",
                    "icon": "font_download",
                    "name": "Clock Weight",
                    "hint": "Variable font weight axis for clock",
                    "key": "fonts.variableAxes.display.wght",
                    "type": "slider",
                    "minValue": 100,
                    "maxValue": 1000
                },
                {
                    "store": "states",
                    "icon": "font_download",
                    "name": "Clock Width",
                    "hint": "Variable font width axis for clock",
                    "key": "fonts.variableAxes.display.wdth",
                    "type": "slider",
                    "minValue": 0,
                    "maxValue": 800
                },
                {
                    "icon": "height",
                    "name": "Vertical Mode",
                    "hint": "Stack clock numbers vertically",
                    "key": "desktop.clock.verticalMode"
                },
                {
                    "store": "states",
                    "icon": "timer",
                    "name": "Clock Size",
                    "hint": "Scale of the desktop clock",
                    "key": "desktop.clock.scale",
                    "type": "slider",
                    "minValue": 0.25,
                    "maxValue": 4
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
            "visible": Compositor.isNiri || Mem.options.desktop.bg.enableShaderWallpaper,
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
                    "key": "desktop.bg.shaderName"
                },
                {
                    "icon": "speed",
                    "name": "Shader Speed",
                    "hint": "Animation speed multiplier",
                    "type": "slider",
                    "minValue": 0,
                    "maxValue": 3,
                    "stepValue": 0.1,
                    "key": "desktop.bg.shaderSpeed"
                },
                {
                    "icon": "photo_size_select_large",
                    "name": "Shader Quality",
                    "hint": "Render scale; lower is faster",
                    "type": "slider",
                    "minValue": 0.25,
                    "maxValue": 1,
                    "stepValue": 0.05,
                    "key": "desktop.bg.shaderQuality"
                },
                {
                    "icon": "frame_rate",
                    "name": "Shader Framerate",
                    "hint": "Animation frame rate; lower is faster",
                    "type": "sliderStops",
                    "minValue": 15,
                    "maxValue": 60,
                    "stepValue": 15,
                    "key": "desktop.bg.shaderFramerate"
                },
                {
                    "icon": "palette",
                    "name": "Shader Accent",
                    "hint": "Palette color used as shader accent",
                    "type": "combobox",
                    "values": Colors.paletteTokenNames,
                    "key": "desktop.bg.shaderColorA"
                },
                {
                    "icon": "palette",
                    "name": "Shader Secondary",
                    "hint": "Palette color used as shader secondary",
                    "type": "combobox",
                    "values": Colors.paletteTokenNames,
                    "key": "desktop.bg.shaderColorB"
                },
                {
                    "icon": "palette",
                    "name": "Shader Base",
                    "hint": "Palette color used as shader base",
                    "type": "combobox",
                    "values": Colors.paletteTokenNames,
                    "key": "desktop.bg.shaderColorC"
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
                },
                {
                    "icon": "monitor",
                    "name": "External Monitor Profile",
                    "type": "combobox",
                    "store": "wm",
                    "key": "external_monitor_mode",
                    "values": MonitorsInfo?.availableResolutions ?? []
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
                // {
                //     "icon": "download",
                //     "name": "Current Preset",
                //     "type": "combobox",
                //     "values": BarData.currentInfo.presets.map(i => i.name),
                //     "key": root.expandBarKey("map.name")
                // },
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
                    "icon": "border_all",
                    "name": "Outline",
                    "hint": "Border outline on float-style bar",
                    "key": root.expandBarKey("appearance.outline")
                },
                {
                    "icon": "tune",
                    "name": "Style",
                    "key": root.expandBarKey("appearance.style"),
                    "type": "combobox",
                    "values": BarData.appearanceModes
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
                    "icon": "visibility_off",
                    "name": "Auto Hide",
                    "hint": "Auto-hide bar until mouse hovers edge",
                    "key": "bar.behavior.autoHide"
                },
                {
                    "icon": "palette",
                    "name": "Use Background",
                    "hint": "Background fill behind bar items",
                    "key": root.expandBarKey("appearance.useBg")
                },
                {
                    "icon": "tv",
                    "name": "Show On All Monitors",
                    "hint": "Replicate bar on every monitor",
                    "key": "bar.behavior.showOnAll"
                },
                {
                    "icon": "graphic_eq",
                    "name": "Enable Audio Visualizer",
                    "key": "bar.behavior.enableVisualizer"
                },
                {
                    "icon": "padding",
                    "name": "Spacing",
                    "type": "spin",
                    "key": BarData.isVertical ? "bar.vMap.spacing" : "bar.hMap.spacing"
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
                }
            ]
        },
        {
            "section": "Dock",
            "icon": "dock",
            "shell": "Main",
            "items": [
                {
                    "icon": "dock",
                    "name": "Dock",
                    "hint": "Show application dock",
                    "key": "dock.enabled"
                },
                {
                    "icon": "straighten",
                    "name": "Icon Size",
                    "key": "dock.appearance.iconSizeMultiplier",
                    "type": "slider",
                    "minValue": 0.4,
                    "maxValue": 1
                },
                {
                    "icon": "tune",
                    "name": "Style",
                    "key": "dock.appearance.style",
                    "type": "combobox",
                    "values": ["float", "convex", "sharp"]
                }
            ]
        },
        {
            "section": "Notifications",
            "icon": "notifications",
            "shell": "Main",
            "items": [
                {
                    "icon": "notifications",
                    "name": "OSD",
                    "hint": "On-screen display for volume/brightness",
                    "key": "osd.enabled"
                },
                {
                    "icon": "notifications",
                    "name": "OSD Mode",
                    "key": "desktop.osd.mode",
                    "type": "combobox",
                    "values": ["Pixel", "BottomPill", "CenterIsland", "Windows_10", "Simple"]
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
                    "values": SidebarData.appearanceModes,
                    "type": "combobox"
                },
                {
                    "icon": "edgesensor_high",
                    "name": "Bouncy",
                    "key": "sidebar.appearance.bouncy"
                },
                {
                    "icon": "tune",
                    "name": "ToolBar Style",
                    "key": "sidebar.appearance.toolbarStyle",
                    "values": ["tab", "tool"],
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
                    "icon": "123",
                    "name": "Remember SelectedTab State",
                    "hint": "Remember SelectedTab State for each category",
                    "key": "sidebar.behavior.rememberTabIndex"
                },
                {
                    "icon": "tune",
                    "name": "Navigation Rail Style",
                    "key": "sidebar.navRail.style",
                    "values": ["sidebar", "clear", ...SidebarData.appearanceModes],
                    "type": "combobox"
                },
                {
                    "icon": "width",
                    "name": "Swap Navigation Side",
                    "hint": "Sets nav to the outer side of sidebar",
                    "key": "sidebar.navRail.reverse"
                },
                {
                    "icon": "text_fields",
                    "name": "Show Nav Titles",
                    "hint": "Show text labels on nav rail buttons",
                    "key": "sidebar.navRail.showNavTitles"
                },
                {
                    "icon": "text_fields",
                    "name": "Navigation Rail Indicator Style",
                    "key": "sidebar.navRail.indicatorStyle",
                    "values": ["shape", "pill", "badge", "button"],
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
                    "hint": "Isolate agent db/auth here. Empty = global opencode. Reload shell after set",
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
                    "icon": "check_box",
                    "name": "Tasks",
                    "key": "sidebar.content.tasks"
                },
                {
                    "icon": "history",
                    "name": "History",
                    "key": "sidebar.content.history"
                },
                {
                    "icon": "bookmark",
                    "name": "Bookmarks",
                    "key": "sidebar.content.bookmarks"
                },
                {
                    "icon": "emoji_emotions",
                    "name": "Emojis",
                    "key": "sidebar.content.emojies"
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
                },
                {
                    "icon": "extension",
                    "name": "Widgets",
                    "key": "sidebar.content.widgets"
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
                    "store": "beats",
                    "values": ["Seamless", "PixelPlayer", "MaterialNoon"],
                    "key": "options.homePageStyle"
                },
                {
                    "icon": "palette",
                    "name": "Adaptive Theme",
                    "store": "beats",
                    "key": "options.adaptiveTheme"
                },
                {
                    "icon": "graphic_eq",
                    "name": "Visualizer Mode",
                    "type": "combobox",
                    "store": "beats",
                    "values": ["Filled", "Bars", "Waveform", "CapsuleWaves", "LineGlow"],
                    "key": "options.visualizerMode"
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
                },
                {
                    "icon": "blur_on",
                    "name": "Terminal Opacity",
                    "store": "env",
                    "type": "text",
                    "key": "TERMINAL_OPACITY",
                    "hint": "refresh opacity by fish command"
                }
            ]
        },
        {
            "section": "System",
            "icon": "settings",
            "shell": "Global",
            "items": [
                {
                    "icon": "timer",
                    "name": "Watch Changes",
                    "key": "desktop.behavior.watchChanges"
                },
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
                    "key": "desktop.behavior.sounds.enabled"
                },
                {
                    "icon": "mouse",
                    "name": "Faster Scrolling",
                    "hint": "Increase touchpad scroll speed",
                    "key": "interactions.scrolling.fasterTouchpadScroll"
                },
                {
                    "icon": "mouse",
                    "name": "Mouse Oriented",
                    "hint": "Optimize UI for mouse usage",
                    "key": "interactions.mouseOriented"
                },
                {
                    "icon": "globe",
                    "name": "Search Engine",
                    "type": "combobox",
                    "values": ["google", "duckduckgo", "yandex", "brave", "startpage"],
                    "key": "networking.searchEngine"
                },
                {
                    "icon": "location_on",
                    "name": "Location",
                    "hint": "Default location for weather services",
                    "key": "services.weather.location",
                    "type": "text"
                },
                {
                    "icon": "cloud_download",
                    "name": "System Dependencies",
                    "hint": "Manage Required Dependencies",
                    "type": "action",
                    "actionIcon": "download",
                    "releaseAction": () => {
                        Ipc.call(["sidebar", "reveal", "Packages"]);
                    }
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
        {
            "section": "Matugen",
            "icon": "palette",
            "items": [
                {
                    "icon": "colorize",
                    "name": "Cherry Pick",
                    "hint": "Take Control Of Per App Palette",
                    "key": "services.matugen.cherryPick"
                },
                {
                    "visible": Mem.options.services.matugen.cherryPick,
                    "type": "widget",
                    "widget": "MatugenControls"
                }
            ]
        }
    ]
    readonly property string currentPreset: Mem.options.appearance.preset

    onCurrentPresetChanged: {
        if (!currentPreset || currentPreset === null || !Mem.ready)
            return;
        const currentInfo = root.appearancePresets.find(i => i.name === currentPreset);

        if (!currentInfo)
            return;

        for (const [keyString, value] of Object.entries(currentInfo.values)) {
            const parts = keyString.split(".");
            const prop = parts.pop();
            const target = parts.reduce((obj, part) => obj[part], this);
            if (target && prop in target) {
                target[prop] = value;
            }
        }
    }

    readonly property var appearancePresets: [
        {
            name: "Zen",
            values: {
                "Mem.options.desktop.screenCorners": "Disabled",
                "Mem.options.desktop.enableFrame": false,
                "Mem.options.appearance.rounding.preset": "sharp",
                "BarData.currentInfo.appearance.style": "sharp",
                "BarData.currentInfo.appearance.outline": true,
                "Mem.options.sidebar.appearance.style": "sharp",
                "Mem.options.sidebar.navRail.style": "sharp",
                "Mem.options.dock.appearance.style": "sharp",
                "Mem.options.appearance.transparency.enabled": false,

                // WM
                "Mem.wm.borders": 0,
                "Mem.wm.gaps_out": 2,
                "Mem.wm.gaps_in": 2,
                "Mem.wm.blur": false,
                "Mem.wm.shadows": false,
                "Mem.wm.animation_style": "snappy"
            }
        },
        {
            name: "Hugged",
            values: {
                "Mem.options.desktop.screenCorners": "Overlay",
                "Mem.options.desktop.enableFrame": true,
                "Mem.options.appearance.rounding.preset": "large",
                "BarData.currentInfo.appearance.style": "concave",
                "Mem.options.sidebar.appearance.style": "float",
                "Mem.options.sidebar.navRail.style": "concave",
                "Mem.options.dock.appearance.style": "concave",

                // WM
                "Mem.wm.borders": 1,
                "Mem.wm.gaps_out": 12,
                "Mem.wm.gaps_in": 6,
                "Mem.wm.blur": false,
                "Mem.wm.shadows": false,
                "Mem.wm.animation_style": "bouncy"
            }
        },
        {
            name: "Float",
            values: {
                "Mem.options.desktop.screenCorners": "Overlay",
                "Mem.options.desktop.enableFrame": false,
                "Mem.options.appearance.rounding.preset": "normal",
                "BarData.currentInfo.appearance.style": "float",
                "Mem.options.sidebar.appearance.style": "float",
                "Mem.options.sidebar.navRail.style": "float",
                "Mem.options.dock.appearance.style": "float",

                // WM
                "Mem.wm.borders": 1,
                "Mem.wm.gaps_out": 10,
                "Mem.wm.gaps_in": 5,
                "Mem.wm.blur": false,
                "Mem.wm.shadows": false,
                "Mem.wm.animation_style": "bouncy"
            }
        },
        {
            name: "Gaming",
            values: {
                "Mem.options.desktop.screenCorners": "Disabled",
                "Mem.options.desktop.enableFrame": false,
                "Mem.options.appearance.rounding.preset": "sharp",
                "BarData.currentInfo.appearance.style": "sharp",
                "BarData.currentInfo.appearance.outline": true,
                "Mem.options.sidebar.appearance.style": "sharp",
                "Mem.options.sidebar.navRail.style": "sharp",
                "Mem.options.dock.appearance.style": "sharp",
                "Mem.options.appearance.transparency.enabled": false,
                "Mem.options.appearance.transparency.blur": false,

                // WM
                "Mem.wm.allow_tearing": true,
                "Mem.wm.borders": 0,
                "Mem.wm.gaps_out": 0,
                "Mem.wm.gaps_in": 0,
                "Mem.wm.blur": false,
                "Mem.wm.shadows": false,
                "Mem.wm.animation_style": "snappy"
            }
        },

        ...Mem.options.desktop.userPresets]
    function expandBarKey(key) {
        return (BarData.isVertical ? "bar.vertical" : "bar.horizontal") + "." + key;
    }
}
