import qs.common.utils

JsonAdapter {
    property JO options: JO {
        property bool enabled: true
    }

    property JO appearance: JO {
        property int radius: 108
        property int innerRadius: 54
        property int childInnerRadius: 116
        property int childOuterRadius: 168
        property int flarePx: 7
        property bool showQuickKeys: true
        property bool animationsEnabled: true
    }

    property JO behavior: JO {
        property string positionMode: "cursor" // "cursor" | "center" | "fixed"
        property int fixedX: 0
        property int fixedY: 0
        property bool hideOnFocusLoss: true
        property int postCloseDelayMs: 55
        property int postFocusDelayMs: 80
    }

    property list<var> menus: [
        {
            "id": "default",
            "name": "Noon Pie",
            "positionMode": "cursor",
            "items": [
                {
                    "id": "media",
                    "label": "Media",
                    "icon": "music_note",
                    "quickKey": "m",
                    "type": "submenu",
                    "scrollUp": [{ "type": "noon_ipc", "args": ["global", "volume_up"] }],
                    "scrollDown": [{ "type": "noon_ipc", "args": ["global", "volume_down"] }],
                    "children": [
                        {
                            "id": "media-prev",
                            "label": "Previous",
                            "icon": "skip_previous",
                            "quickKey": "a",
                            "type": "workflow",
                            "actions": [{ "type": "noon_ipc", "args": ["global", "previous_track"] }]
                        },
                        {
                            "id": "media-play",
                            "label": "Play / Pause",
                            "icon": "play_pause",
                            "quickKey": "s",
                            "type": "workflow",
                            "actions": [{ "type": "noon_ipc", "args": ["global", "toggle_playing"] }]
                        },
                        {
                            "id": "media-next",
                            "label": "Next",
                            "icon": "skip_next",
                            "quickKey": "d",
                            "type": "workflow",
                            "actions": [{ "type": "noon_ipc", "args": ["global", "next_track"] }]
                        },
                        {
                            "id": "vol-up",
                            "label": "Vol +",
                            "icon": "volume_up",
                            "quickKey": "w",
                            "type": "workflow",
                            "actions": [{ "type": "noon_ipc", "args": ["global", "volume_up"] }]
                        },
                        {
                            "id": "vol-down",
                            "label": "Vol -",
                            "icon": "volume_down",
                            "quickKey": "x",
                            "type": "workflow",
                            "actions": [{ "type": "noon_ipc", "args": ["global", "volume_down"] }]
                        }
                    ]
                },
                {
                    "id": "switch-window",
                    "label": "Open Windows",
                    "icon": "tab",
                    "quickKey": "o",
                    "source": "windows"
                },
                {
                    "id": "window",
                    "label": "Window",
                    "icon": "select_window",
                    "quickKey": "w",
                    "type": "submenu",
                    "children": [
                        {
                            "id": "win-float",
                            "label": "Toggle Float",
                            "icon": "picture_in_picture_alt",
                            "quickKey": "f",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "toggle_float" }
                            ]
                        },
                        {
                            "id": "win-max",
                            "label": "Maximize",
                            "icon": "open_in_full",
                            "quickKey": "x",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "toggle_maximize" }
                            ]
                        },
                        {
                            "id": "win-full",
                            "label": "Fullscreen",
                            "icon": "fullscreen",
                            "quickKey": "m",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "toggle_fullscreen" }
                            ]
                        },
                        {
                            "id": "win-center",
                            "label": "Center Float",
                            "icon": "filter_center_focus",
                            "quickKey": "c",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "center_window" }
                            ]
                        },
                        {
                            "id": "win-pin",
                            "label": "Pin Above",
                            "icon": "keep",
                            "quickKey": "p",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "toggle_pin" }
                            ]
                        },
                        {
                            "id": "win-scratch",
                            "label": "Scratchpad",
                            "icon": "inventory_2",
                            "quickKey": "s",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "toggle_scratchpad" }
                            ]
                        },
                        {
                            "id": "win-extent",
                            "label": "Cycle Width",
                            "icon": "width",
                            "quickKey": "r",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "cycle_extent" }
                            ]
                        },
                        {
                            "id": "win-stack",
                            "label": "Stack / Split",
                            "icon": "view_column",
                            "quickKey": "t",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "consume_or_expel" }
                            ]
                        },
                        {
                            "id": "win-close",
                            "label": "Close Window",
                            "icon": "close",
                            "quickKey": "q",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "close_window" }
                            ]
                        }
                    ]
                },
                {
                    "id": "workspace",
                    "label": "Workspace",
                    "icon": "workspaces",
                    "quickKey": "g",
                    "type": "submenu",
                    "children": [
                        {
                            "id": "ws-overview",
                            "label": "Overview",
                            "icon": "grid_view",
                            "quickKey": "o",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "overview" }
                            ]
                        },
                        {
                            "id": "ws-spread",
                            "label": "Window Spread",
                            "icon": "dashboard",
                            "quickKey": "s",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "overview_spread" }
                            ]
                        },
                        {
                            "id": "ws-prev",
                            "label": "Prev Workspace",
                            "icon": "chevron_left",
                            "quickKey": "a",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "ws_prev" }
                            ]
                        },
                        {
                            "id": "ws-next",
                            "label": "Next Workspace",
                            "icon": "chevron_right",
                            "quickKey": "d",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "ws_next" }
                            ]
                        },
                        {
                            "id": "ws-move-prev",
                            "label": "Move → Prev WS",
                            "icon": "arrow_back",
                            "quickKey": "q",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "move_ws_prev" }
                            ]
                        },
                        {
                            "id": "ws-move-next",
                            "label": "Move → Next WS",
                            "icon": "arrow_forward",
                            "quickKey": "e",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "compositor_action", "action": "move_ws_next" }
                            ]
                        }
                    ]
                },
                {
                    "id": "capture",
                    "label": "Capture",
                    "icon": "photo_camera",
                    "quickKey": "c",
                    "type": "submenu",
                    "children": [
                        {
                            "id": "cap-shot",
                            "label": "Screenshot",
                            "icon": "screenshot_region",
                            "quickKey": "s",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "toggle_screenshot"] }
                            ]
                        },
                        {
                            "id": "cap-rec",
                            "label": "Record Region",
                            "icon": "radio_button_checked",
                            "quickKey": "r",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "exec", "cmd": "bash -c '~/.config/noon/scripts/bash/record.sh'" }
                            ]
                        },
                        {
                            "id": "cap-rec-full",
                            "label": "Record Fullscreen",
                            "icon": "videocam",
                            "quickKey": "f",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "exec", "cmd": "bash -c '~/.config/noon/scripts/bash/record.sh --fullscreen'" }
                            ]
                        },
                        {
                            "id": "cap-color",
                            "label": "Color Picker",
                            "icon": "colorize",
                            "quickKey": "p",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "exec", "cmd": ["hyprpicker", "-a", "-q"] }
                            ]
                        }
                    ]
                },
                {
                    "id": "ai",
                    "label": "Voice & AI",
                    "icon": "auto_awesome",
                    "quickKey": "a",
                    "type": "submenu",
                    "children": [
                        {
                            "id": "ai-stt",
                            "label": "Dictate (STT)",
                            "icon": "mic",
                            "quickKey": "v",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "toggle_stt"] }
                            ]
                        },
                        {
                            "id": "ai-stop-tts",
                            "label": "Stop Speech",
                            "icon": "volume_off",
                            "quickKey": "x",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "stop_tts"] }
                            ]
                        },
                        {
                            "id": "ai-translate",
                            "label": "Translate Selection",
                            "icon": "translate",
                            "quickKey": "t",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "exec", "cmd": "wl-paste -p | xargs -0 npc call noon beam_translate" }
                            ]
                        },
                        {
                            "id": "ai-note",
                            "label": "Note Selection",
                            "icon": "note_add",
                            "quickKey": "n",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "exec", "cmd": "wl-paste -p | xargs -0 npc call global note" }
                            ]
                        },
                        {
                            "id": "ai-speak",
                            "label": "Speak Selection",
                            "icon": "record_voice_over",
                            "quickKey": "s",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "exec", "cmd": "wl-paste -p | xargs -0 npc call global speak" }
                            ]
                        },
                        {
                            "id": "ai-search",
                            "label": "Search Selection",
                            "icon": "search",
                            "quickKey": "g",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "exec", "cmd": "q=$(wl-paste -p | python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.stdin.read().strip()))'); [ -n \"$q\" ] && xdg-open \"https://www.google.com/search?q=$q\"" }
                            ]
                        },
                        {
                            "id": "ai-clear-clip",
                            "label": "Clear Clipboard",
                            "icon": "cleaning_services",
                            "quickKey": "c",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "clear_clipboard"] }
                            ]
                        }
                    ]
                },
                {
                    "id": "looks",
                    "label": "Appearance",
                    "icon": "palette",
                    "quickKey": "t",
                    "type": "submenu",
                    "children": [
                        {
                            "id": "looks-mode",
                            "label": "Light / Dark",
                            "icon": "contrast",
                            "quickKey": "d",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "toggleLightMode"] }
                            ]
                        },
                        {
                            "id": "looks-wall",
                            "label": "Random Wallpaper",
                            "icon": "wallpaper",
                            "quickKey": "w",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "pick_random_wall"] }
                            ]
                        },
                        {
                            "id": "looks-accent",
                            "label": "Pick Accent",
                            "icon": "format_color_fill",
                            "quickKey": "a",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "pick_accent"] }
                            ]
                        },
                        {
                            "id": "looks-zen",
                            "label": "Toggle Zen Bar",
                            "icon": "view_quilt",
                            "quickKey": "z",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["noon", "toggle_zen"] }
                            ]
                        },
                        {
                            "id": "looks-swap-bar",
                            "label": "Swap Bar Side",
                            "icon": "swap_horiz",
                            "quickKey": "s",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["noon", "swap_bar_position"] }
                            ]
                        },
                        {
                            "id": "looks-refresh",
                            "label": "Refresh Theme",
                            "icon": "auto_fix_high",
                            "quickKey": "r",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["global", "refresh_appearance"] }
                            ]
                        },
                        {
                            "id": "looks-pie-settings",
                            "label": "Pie Settings",
                            "icon": "tune",
                            "quickKey": "p",
                            "type": "workflow",
                            "actions": [
                                { "type": "close_menu" },
                                { "type": "noon_ipc", "args": ["noon", "pie_settings"] }
                            ]
                        }
                    ]
                }
            ]
        }
    ]
}
