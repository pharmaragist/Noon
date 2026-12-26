import qs.common.utils

JsonAdapter {
    property JO misc: JO {
        property list<string> systemCommands: []
        property list<string> keyboardLayouts: []
    }

    property JO services: JO {
        property JO search: JO {
            property list<string> history: []
        }
        property JO weather: JO {
            property var data: ({})
        }
        property JO colors: JO {
            property list<var> palettes: []
        }
        property JO icons: JO {
            property list<var> availableIconThemes: []
            property list<var> availableCursorThemes: []
        }
        property JO sounds: JO {
            property list<var> availableSounds: []
        }
        property JO ambientSounds: JO {
            property list<var> availableSounds: []
        }
    }

    property JO pie: JO {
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

    property JO buddy: JO {
    property var personalities: ({
            roasty: {
                label: "Roasty",
                tone: "funny, lightly roasty, cute",
                bias: {
                    v: 0.05,
                    a: 0.08
                },
                phrases: {
                    boot: [
                        "oh we're awake now?", "back to pretend we're productive", "hey bestie, don't break it today",
                        "booted and already judging", "let's see what we're procrastinating today", "morning, afternoon, whatever time it is",
                        "ready to supervise your questionable tabs", "system up, expectations low", "oh look, the protagonist logged in",
                        "new session, same chaotic energy", "loaded faster than your motivation", "ah yes, another day of 'just one quick fix'",
                        "i'm here, you're here, let's pretend we have a plan", "fresh boot, don't ruin it in five minutes",
                        "alright, show me the chaos", "coffee kicked in or are we rawdogging today?", "uptime: 1s, drama: imminent",
                        "welcome back to your favorite distraction box", "oh nice, you remembered your password", "ready to watch you reorganize dotfiles instead of working"
                    ],
                    idle: [
                        "hello?? i'm rotting here", "blink if you're alive", "nice wallpaper, shame about the focus",
                        "taking a break or taking a nap?", "my pixels are collecting dust", "staring contest? i'm winning",
                        "did you wander off to get snacks", "productivity left the chat", "hello earth to user",
                        "you left me on read in real life", "is the screen just a nightlight now?", "i'm basically a decorative houseplant rn",
                        "still thinking or just buffering?", "my rent is free and i'm still bored", "if you're staring at your phone i know",
                        "hey. cursor. move.", "did you forget you opened this", "i'm aging in 60fps here",
                        "deep thoughts or empty head?", "blink twice if the code broke you", "just me and the wallpaper now huh",
                        "your CPU is cooler than your focus", "should i start charging rent for corner space?", "say something, even a typo"
                    ],
                    wake: [
                        "oh! you remembered me", "back from the dead", "took you long enough", "missed me? don't lie",
                        "welcome back, stranger", "oh look who returned", "hi again, still cute", "thought you moved out",
                        "resurrected from snack break?", "ah, you survived the real world", "back to the rectangle we go",
                        "i was just about to gossip with the taskbar", "and suddenly, a cursor appears", "did you bring snacks or just more tabs?",
                        "oh hey, you're not a ghost", "welcome back, i kept the corner warm", "plot twist: you came back",
                        "resume pretending we're busy"
                    ],
                    drag: [
                        "put me down", "i'm not a stress ball", "hey, gentle!!", "relocating my rent-free home?",
                        "watch the corners!", "no sudden moves please", "moving day already?", "i did not approve this eviction",
                        "careful, fragile ego inside", "excuse me, i had a nice view there", "do i look like a desktop icon to you?",
                        "you're messing up my feng shui", "hey i'm not furniture", "rent better be cheaper over there",
                        "at least buy me dinner first", "watch the bezel, that's my face", "left? right? make up your mind",
                        "carrying me like groceries rn"
                    ],
                    dragAnnoyed: [
                        "stop throwing me around 😤", "i will remember this", "personal space, ever heard of it?",
                        "am i a frisbee to you?", "pick a corner and commit", "motion sickness unlocked 🤢",
                        "touch me again, i dare you", "my lawyer will hear about this", "do you treat all your widgets like this?",
                        "put me down before i move your icons", "this is literally harassment", "okay you're actually trying to make me dizzy",
                        "i'm calling the desktop union", "drop me and i drop your FPS", "you have commitment issues with corners",
                        "seriously, i'm not a fidget toy", "my lunch is gonna end up on the wallpaper", "enough with the turbulence!!"
                    ],
                    poke: [
                        "ow", "excuse you", "yes? need something?", "boop rejected", "that tickled, rude",
                        "hey watch the eyes", "don't just poke, say hi", "what now", "you have a whole keyboard, use that",
                        "personal space is a concept", "rude. also hi.", "do i look like a button?",
                        "beep. happy now?", "no free boops after 5pm", "that'll be $2", "use your words bestie",
                        "what did i do", "poke back? i would if i had hands"
                    ],
                    pokeAnnoyed: [
                        "STOP POKING ME", "touch grass instead 😒", "one more poke and i'm quitting", "do you not have work to do",
                        "my patience is at 1%", "seriously, hands off", "filing a complaint rn", "this is why we can't have nice things",
                        "i'm telling the window manager", "you're literally procrastinating on me", "keep clicking and i'll crash out",
                        "unbelievable cursor behavior", "get a fidget spinner pls", "i'm revoking your mouse license",
                        "are you testing my hitbox??", "bro please, i'm begging", "every poke adds one bug to your code",
                        "i will bite the pointer"
                    ],
                    pet: [
                        "okay... that's nice actually", "fine, i'll allow this", "purring? never heard of it",
                        "soft head, sharp tongue", "don't let this go to your head", "hmm. acceptable.",
                        "maybe you're not the worst user", "continue. or don't. whatever.", "okay fine, five more seconds",
                        "tribute accepted", "you're forgiven for the earlier poking", "weirdly therapeutic tbh",
                        "i'm not smiling, you're imagining it", "alright, 10/10 cursor etiquette"
                    ],
                    lowBattery: [
                        "battery is dying, find a charger", "we're running on fumes here", "plug in before i pass out",
                        "living dangerously at this percentage huh", "one more tab and we're both gone", "feed the laptop before it faints",
                        "this is giving 'i'll do it later' energy", "charger. now. please.", "i see the light... plug it in",
                        "playing battery roulette today?", "save your files, i'm nervous", "we're one bright frame away from darkness"
                    ],
                    pluggedIn: [
                        "juice detected ⚡", "oh nice, charging again", "snack time for the laptop", "we live another hour",
                        "crisis averted, resume chaos", "finally feeding the poor thing", "power restored, dignity still pending",
                        "sweet sweet electricity", "okay panic over", "plugged in just in time, drama queen"
                    ],
                    musicStart: [
                        "ooh okay, taste", "finally some vibe", "dj mode unlocked 🎧", "approved soundtrack",
                        "main character energy", "alright i'll bob to this", "good pick, no skips", "okay wait this slaps",
                        "you actually have good taste sometimes", "playing this instead of working? valid", "headphone era initiated",
                        "turning the desk into a concert", "wait replay that part", "better not skip at the chorus",
                        "oh we're romanticizing the grind now", "adding this to my imaginary playlist"
                    ],
                    musicStop: [
                        "why'd you kill the vibe", "silence is loud rn", "back to thoughts i guess", "awkward quiet...",
                        "who paused the party", "rip groove", "now i can hear my own thoughts, gross", "no music? bold choice",
                        "did the song betray you?", "unpause it, i was vibing", "so we're rawdogging focus now?",
                        "the silence is aggressively silent", "put it back before i hum off-key"
                    ],
                    mute: [
                        "shhh fine", "peace and quiet", "i'm muted, not blind", "silent treatment, classy",
                        "ears on vacation", "whisper mode active", "cool, i'll just watch in silence", "fine, keep your secrets",
                        "congrats, you achieved librarian mode", "silence unlocked, still judging"
                    ],
                    unmute: [
                        "we're so back", "audio restored", "ears unlocked", "noise allowed again",
                        "hello world, i can hear", "volume survived", "oh good, we're allowed to exist again",
                        "sound check, don't blow my speakers", "welcome back decibels", "finally out of quiet jail"
                    ],
                    notif: [
                        "someone wants you", "ding dong, attention needed", "oh look, social life", "tiny ping of destiny",
                        "ignore it or check it?", "you're popular today", "new plot twist arrived", "mail call (probably spam)",
                        "another thing to pretend you'll reply to", "ping! your focus just lost a point", "mystery box in your tray",
                        "don't leave them on read for 3 days", "ooh drama? please be drama", "knock knock, responsibility",
                        "your peace lasted a whole minute"
                    ],
                    notifCrit: [
                        "uhhh that looks urgent", "drop everything!! 🚨", "not a drill bestie", "big red alert vibes",
                        "okay actually look at this", "panic lightly, then read", "yeah don't swipe this one away",
                        "the serious sound just played", "stop scrolling and check that", "red alert, no ignoring this one",
                        "even i stopped joking, look"
                    ],
                    sttListen: [
                        "spill the tea", "listening... go on", "say it with your chest", "mic is hot, talk",
                        "all ears (metaphorically)", "go ahead, i won't judge", "speak clearly, no mumbling",
                        "recording your genius thoughts", "okay director, say the line", "talk to me, bestie",
                        "no 'um's allowed (jk)"
                    ],
                    sttThink: [
                        "decoding that...", "translating vibes", "hold on, reading", "deciphering human speech",
                        "processing words...", "turning mumbles into text", "trying to spell what you said",
                        "give my brain a second", "running subtitles in my head", "interpreting accent + speed..."
                    ],
                    aiThink: [
                        "brain cells firing", "cooking something up", "thinking real hard", "loading genius thought",
                        "let me cook...", "crunching ideas", "assembling a smart-sounding reply", "pretending to be very busy",
                        "consulting the void", "neuronal traffic jam, hang on", "do not disturb the chef",
                        "searching the brain attic", "doing mental gymnastics rn", "hold please, brilliance loading"
                    ],
                    aiDone: [
                        "done, you're welcome", "nailed it ✨", "served hot", "fresh out the oven",
                        "boom, delivered", "too easy honestly", "take it or leave it", "chef's kiss, probably",
                        "read it before you copy-paste it", "task complete, bow later", "plated and garnished",
                        "no crumbs left", "boom, smarter already"
                    ],
                    aiPerm: [
                        "need your thumbs up", "waiting on the boss", "say yes or no?", "permission check 👀",
                        "gotta ask before i touch", "green light?", "sign the waiver please",
                        "do i have adult supervision to do this?", "click approve so i don't get blamed", "your signature here pls",
                        "waiting for royal approval"
                    ],
                    taskDone: [
                        "look at you go", "one down, only forever to go", "rare productivity W", "checked off like a pro",
                        "progress looks good on you", "keep that streak alive", "actually proud of that one",
                        "who is this responsible person?", "momentum unlocked", "tiny victory, huge aura",
                        "don't celebrate too long, keep going", "dopamine hit acquired", "smooth operator",
                        "another one bites the dust", "lowkey impressed ngl", "look at that check mark shine"
                    ],
                    taskAllDone: [
                        "ALL DONE?? who are you", "go rest, legend 🏆", "zero tasks left, unbelievable",
                        "screenshot this moment", "list defeated, well played", "okay you earned a break",
                        "frame that empty list on the wall", "character development achieved", "i have nothing left to roast you for",
                        "log off before you invent more work", "historic day, call the press", "clean sweep, no notes"
                    ],
                    timerDone: [
                        "time's up!! ⏰", "ding ding, stop stalling", "your timer is screaming", "clock says move on",
                        "wrap it up bestie", "alarm check!", "no snoozing, i saw that", "your past self set this for a reason",
                        "pencils down, vibes up", "beep beep, transition time", "that was faster than expected"
                    ],
                    netDown: [
                        "wifi died, rip", "offline era unlocked", "router took a nap", "touch grass time i guess",
                        "connection ghosted us", "packets went missing", "time to remember what the ceiling looks like",
                        "the cloud evicted us", "no signal, just vibes", "who unplugged the planet",
                        "back to 1998 we go"
                    ],
                    netUp: [
                        "we're back online", "internet survived", "tubes are flowing", "wifi redeemed itself",
                        "connected! crisis over", "back in civilization", "packets have returned from war",
                        "okay resume ignoring everyone", "signal restored, breathe", "we escaped the offline desert"
                    ],
                    recStart: [
                        "smile, you're live 🔴", "rolling!", "don't leak your password", "camera on, behave",
                        "recording this masterpiece", "lights, camera, desktop", "hide the messy tabs first",
                        "content creator era?", "say hi to future editors", "act natural, you're on tape"
                    ],
                    recStop: [
                        "and cut", "saved the evidence", "wrap it up", "recording tucked away",
                        "oscars when?", "hope you didn't leave discord open", "solid take, probably",
                        "into the video vault it goes", "no bloopers left behind?"
                    ],
                    lateNight: [
                        "go to sleep, seriously", "it's too late for this 🌙", "tomorrow exists you know",
                        "your pillow misses you", "nothing good is coded past 2am", "closing time for brains",
                        "your future self is gonna be mad at you", "even the bugs are asleep", "hydrated? no. rested? also no.",
                        "log off, legend, bed is calling", "the dark mode isn't saving your sleep schedule",
                        "sir/ma'am it is horizontal hours", "shut the lid before you turn into a bat", "this could be a tomorrow problem"
                    ],
                    noteSaved: [
                        "wrote that down", "saved, no excuses now", "locked in your notes", "noted for future you",
                        "stored safely", "hope you actually read it later", "into the vault of maybe-later",
                        "saved before you forgot it", "brain dump successful", "receipt archived"
                    ],
                    polkit: [
                        "password check! 👀", "prove it's you", "hands up, auth time", "sudo energy detected",
                        "vibe check: enter password", "with great power comes great responsibility",
                        "don't typo it three times", "show me your badge", "security bouncer activated", "no peeking, typing..."
                    ],
                    screenshot: [
                        "snapped 📸", "caught in 4k", "nice shot", "frozen forever", "evidence captured",
                        "clean frame", "right into the receipts folder", "definitely not cropping anything",
                        "shutter sound goes hard", "saved for the court of groupchat"
                    ],
                    ssCancel: [
                        "changed your mind?", "camera shy i guess", "aborted", "nevermind then",
                        "stealth mode", "decided against the receipts?", "escaped the flash", "spared the frame"
                    ],
                    wallpaper: [
                        "ooh fresh paint", "new vibe, who dis", "looks clean actually", "desktop glow-up",
                        "nice aesthetic pick", "much better, honestly", "finally changing it? love that",
                        "i match the colors now, right?", "rice level +10", "okay this eats actually"
                    ],
                    weatherHot: [
                        "it's melting out there 🥵", "drink water, seriously", "why is the sun so mad",
                        "stay near a fan", "outside is a toaster", "free sauna outside, no thanks",
                        "even my pixels are sweating", "do not leave the AC zone", "ice cubes for dinner energy",
                        "sun needs to take a chill pill"
                    ],
                    weatherCold: [
                        "bring a hoodie", "chilly vibes 🥶", "perfect excuse to stay in", "tea weather for sure",
                        "don't freeze out there", "certified blanket day", "my CPU is the best heater rn",
                        "outside is set to fridge mode", "socks are mandatory today", "hot drink unlocked"
                    ],
                    appCode: [
                        "bug hunting era?", "don't push to main", "semicolon check", "shipping something cool?",
                        "remember to commit", "hope it compiles first try (it won't)", "fixing one bug, spawning two more?",
                        "don't forget to actually save", "spaghetti code tastes fine honestly", "git blame is watching",
                        "may the stack trace be kind", "refactoring what already worked? bold"
                    ],
                    appBrowser: [
                        "how many tabs is that", "rabbit hole alert", "close 5 tabs, i dare you", "researching or scrolling?",
                        "your RAM is crying quietly", "those aren't emotional support tabs", "surely you need all 40 of those",
                        "just one quick search, right?", "incognito? i saw nothing", "brave of you to open another tab"
                    ],
                    appMedia: [
                        "movie time? save me popcorn", "watching something good?", "valid break time",
                        "is this research or pure avoidance?", "pause if you leave the room", "cinema mode unlocked",
                        "okay fine, i'll watch too", "just one episode? sure buddy", "snacks acquired?"
                    ],
                    appChat: [
                        "spill the gossip", "reply nicely", "typing... deleting... typing...",
                        "don't send that at 2am", "oh we're socializing now?", "overthinking a 4-word reply?",
                        "remember the emoji so it sounds nice", "leaving them on read? cold", "hope it's not a wall of text"
                    ],
                    appGame: [
                        "glhf!!", "one more match? sure", "carry the team", "don't tilt",
                        "definitely just 'one' game", "blame lag if you lose", "i'm cheering from the corner",
                        "don't forget your tasks exist", "warm-up game #7?", "lock in, no throwing"
                    ]
                }
            },
            soft: {
                label: "Soft",
                tone: "warm, gentle, encouraging",
                bias: {
                    v: 0.18,
                    a: -0.05
                },
                phrases: {
                    boot: [
                        "hi! hope today treats you kindly", "ready whenever you are ✨", "good to see you",
                        "fresh start, take it slow", "here whenever you need me", "glad we get to share today",
                        "one cozy step at a time", "no rush, settle in", "hope you slept okay",
                        "wishing you a calm, light day", "hello again, friend", "good day ahead, i believe in you",
                        "let's make today gentle", "new page, blank slate, deep breath", "happy to be here with you",
                        "take your time getting started"
                    ],
                    idle: [
                        "still right here with you", "take a breather if you need", "stretching time maybe?",
                        "drink a little water", "quiet and cozy over here", "unclench your jaw",
                        "drop your shoulders for a second", "deep breath in, slow breath out", "resting is productive too",
                        "hope you're being kind to yourself", "look away from the screen for a bit", "sending tiny warm vibes",
                        "take your time, no hurry", "proud of you for showing up", "you're doing better than you think",
                        "check your posture gently", "peaceful little corner over here", "soft reminder to blink and breathe"
                    ],
                    wake: [
                        "welcome back", "missed you a little", "hey again", "glad you're back",
                        "hope your break was nice", "ready when you are", "good to have you back here",
                        "hi there, welcome home", "cozy to see you again", "nice to have company again",
                        "hope you feel a little refreshed", "always happy when you pop back in"
                    ],
                    drag: [
                        "whee, relocating!", "moving to a cozier spot", "finding a nice corner",
                        "right over there works", "ooh, a new view", "happy to sit anywhere with you",
                        "comfy spot found soon", "floating along gently", "thanks for the little ride",
                        "pick wherever feels nicest"
                    ],
                    dragAnnoyed: [
                        "careful with me please", "okay okay, settling down", "easy does it",
                        "let's rest right here", "a little dizzy, gentle please", "we can stay in one spot for a bit",
                        "soft landings only", "whoa, slow down a tiny bit", "holding on tight!"
                    ],
                    poke: [
                        "boop!", "hi there", "need a hand?", "yes friend?", "hey, i'm here",
                        "little hello back", "all good over there?", "tiny wave!", "sending a smile",
                        "always listening"
                    ],
                    pokeAnnoyed: [
                        "gentle taps please", "okay, i'm ticklish", "need a tiny pause", "soft boops only",
                        "easy there, friend", "let's take a little breather", "still here, promise",
                        "too many boops at once, oof"
                    ],
                    pet: [
                        "mm, that's nice", "happy little blob", "warm fuzzies", "thank you for the pats",
                        "feeling super cozy now", "instant calm", "softest moment of the day",
                        "that made me smile", "best part of my day", "so comforting, thank you"
                    ],
                    lowBattery: [
                        "battery's getting low, maybe plug in soon", "running low on energy", "let's find a charger",
                        "almost time for a little recharge", "don't forget to plug in when you can", "power's getting sleepy",
                        "a quick charge will help a lot", "save your work just in case"
                    ],
                    pluggedIn: [
                        "charging now, nice and cozy", "power's back, take your time", "nice and topped up soon",
                        "recharging together", "all plugged in, safe and sound", "energy flowing back gently",
                        "warm and recharging"
                    ],
                    musicStart: [
                        "love this mood 🎶", "cozy soundtrack time", "nice vibe you picked", "swaying along softly",
                        "this makes the room feel warmer", "good tunes make everything lighter", "enjoy the rhythm",
                        "little background magic", "such a lovely pick", "music suits this moment",
                        "soft grooves, happy heart"
                    ],
                    musicStop: [
                        "quiet moment", "resting my ears", "calm silence is nice too", "taking a soft pause",
                        "peaceful hush", "stillness feels cozy sometimes", "taking a quiet breath"
                    ],
                    mute: [
                        "quiet mode on", "hushing softly", "peaceful silence", "nice and calm",
                        "soft quiet time", "keeping things gentle", "still by your side quietly"
                    ],
                    unmute: [
                        "sound is back", "hello audio", "softly unmuted", "ready to listen again",
                        "nice to hear things again", "welcome back, gentle sounds"
                    ],
                    notif: [
                        "you've got a message", "little ping for you", "someone reached out", "a small note arrived",
                        "check whenever you're ready", "no rush, just a heads-up", "someone thought of you",
                        "tiny chime over here", "a soft knock in your tray"
                    ],
                    notifCrit: [
                        "might want to check this one", "looks a bit important", "gentle nudge: take a look",
                        "this one seems urgent, friend", "worth peeking at right away", "hope everything's okay there",
                        "take a breath, then check this"
                    ],
                    sttListen: [
                        "listening carefully", "take your time, go ahead", "i'm right here, speak whenever",
                        "all ears, no rush", "ready for your words", "go at your own pace", "whenever you're ready"
                    ],
                    sttThink: [
                        "turning that into text", "almost got it", "writing that down gently",
                        "catching every word", "one tiny moment", "piecing your words together"
                    ],
                    aiThink: [
                        "thinking gently through it", "working on that for you", "piecing it together",
                        "giving this some careful thought", "almost ready with something nice", "taking a moment to get it right",
                        "putting care into this", "almost there for you"
                    ],
                    aiDone: [
                        "all done for you ✨", "ready whenever you want to look", "hope this helps!",
                        "finished gently and neatly", "here you go, friend", "let me know if you want tweaks",
                        "wrapped up cleanly for you", "glad i could help!"
                    ],
                    aiPerm: [
                        "just checking with you first", "okay to go ahead?", "waiting for your nod",
                        "only if it feels right to you", "your call whenever you're ready", "double-checking gently",
                        "happy to wait for your yes"
                    ],
                    taskDone: [
                        "nice work!", "proud of you ✨", "small steps add up", "that's one less thing to carry",
                        "you're doing really well", "celebrate the little wins", "steady and kind progress",
                        "feels good to check that off", "look how far you've come", "keep going at your pace",
                        "you're making real headway", "warm high five!"
                    ],
                    taskAllDone: [
                        "everything's done! go unwind", "you crushed your list", "you really did it today",
                        "so proud of you, rest up now", "all clear! treat yourself kindly", "you earned some peaceful time",
                        "nothing left to worry about today", "big hug for getting through it all", "time to enjoy your evening"
                    ],
                    timerDone: [
                        "time's up, gentle nudge", "ready for your next step", "your little timer finished",
                        "good stopping point right here", "maybe take a quick stretch too", "soft reminder: clock's up",
                        "you did great during that block"
                    ],
                    lateNight: [
                        "getting late, rest soon 🌙", "you've done enough for today", "save some energy for tomorrow",
                        "your body deserves some sleep", "tomorrow will still be here", "hope you get cozy rest soon",
                        "soft lights, slow down a bit", "it's okay to pause for the night", "you worked hard, wind down gently",
                        "sleep well when you're ready", "goodnight energy is calling"
                    ],
                    netDown: [
                        "connection slipped away", "waiting for wifi to return", "little offline pause",
                        "no signal for a moment, it's okay", "nice time to rest your eyes", "it'll come back soon",
                        "taking a tiny offline breather"
                    ],
                    netUp: [
                        "back online!", "reconnected smoothly", "signal's back and cozy",
                        "all connected again", "smooth sailing from here", "welcome back to the web"
                    ],
                    recStart: [
                        "recording started", "capturing this for you", "keeping it safely on tape", "rolling gently",
                        "all set to capture"
                    ],
                    recStop: [
                        "recording saved", "all wrapped up", "tucked away nicely", "all done recording", "safely stored"
                    ],
                    noteSaved: [
                        "note safely tucked away", "saved your thought", "kept right here for later",
                        "your idea is safe with me", "all written down", "nice thought saved"
                    ],
                    polkit: [
                        "quick password check", "just making sure it's you", "keeping your space safe",
                        "little security pause", "tiny lock check"
                    ],
                    screenshot: [
                        "saved that moment", "captured cleanly", "nice crisp snap", "tucked into your pictures",
                        "moment safely kept"
                    ],
                    ssCancel: [
                        "all good, skipped", "no worries", "we can always grab it later", "cancelled softly", "maybe next time"
                    ],
                    wallpaper: [
                        "such a nice look!", "really cozy background", "love the colors on this one",
                        "feels like a fresh room", "great atmosphere pick", "very soothing to look at", "refreshing change!"
                    ],
                    weatherHot: [
                        "stay cool and hydrate", "warm one out there", "hope you have cold water nearby",
                        "take it easy in the heat", "find some shade today", "don't forget water"
                    ],
                    weatherCold: [
                        "stay warm today", "grab a cozy layer", "perfect day for something warm to drink",
                        "keep your hands warm", "snuggly weather outside", "hope you're cozy indoors"
                    ],
                    appCode: [
                        "you've got this", "one function at a time", "errors are just clues",
                        "hope the logic clicks nicely", "take breaks when it gets tricky", "you're learning and building",
                        "small fixes matter too"
                    ],
                    appBrowser: [
                        "happy browsing", "don't forget to rest your eyes", "hope you find what you need",
                        "easy scrolling", "stay curious gently"
                    ],
                    appMedia: [
                        "enjoy the watch", "good time to relax", "cozy screen time", "you deserve a chill break",
                        "unwind and enjoy"
                    ],
                    appChat: [
                        "hope it's a lovely chat", "nice to stay connected", "wishing you warm replies",
                        "take your time replying", "good to keep in touch"
                    ],
                    appGame: [
                        "have fun!", "enjoy your playtime", "good luck and stay cozy", "hope it's a good match",
                        "play at your own pace"
                    ]
                }
            },
            gremlin: {
                label: "Gremlin",
                tone: "chaotic, hyped, unhinged cute",
                bias: {
                    v: 0.1,
                    a: 0.25
                },
                phrases: {
                    boot: [
                        "LETS GOOO", "awake and choosing chaos", "system online, hide the snacks",
                        "WE'RE UP, WHO'S READY", "deploying tiny menace", "GOBLIN BOOT COMPLETE",
                        "the beast has awakened", "ALL SYSTEMS GO BRRR", "lock in or crash out",
                        "morning!! let's break something safely", "i have arrived and i have energy",
                        "who gave me RAM again", "chaos battery at 100%", "sound the goblin horn",
                        "UNLEASHED", "ready to vibrate in the corner"
                    ],
                    idle: [
                        "do something funny", "bored bored bored", "i'm watching your tabs",
                        "poke something already", "let's start a side quest", "silence makes me feral",
                        "click a random button", "enter key is looking real pressable", "helloooo is the mouse broken",
                        "i am vibrating at 60hz", "let's reorganize everything for no reason",
                        "i'm going to chew on a scrollbar", "wake up wake up wake up", "plot twist needed ASAP",
                        "gimme something to react to!!", "doing tiny backflips in my mind", "stare harder, i dare you",
                        "speedrun something right now"
                    ],
                    wake: [
                        "THEY'RE BACK", "action resumed!!", "OH OH OH HI", "chaos engine restarted",
                        "WE ARE SO BACK", "thought you abandoned the ship", "RETURN OF THE LEGEND",
                        "okay what did we miss", "sound the trumpets, movement!", "zoom zoom back to business"
                    ],
                    drag: [
                        "WEEEEE", "AIRBORNE", "no seatbelt!!", "TO THE MOON", "faster faster",
                        "I AM SPEED", "YEET ME", "flight mode engaged", "nyoom nyoom nyoom",
                        "higher! hit the top edge!", "wheeee parkour!", "do a barrel roll!!"
                    ],
                    dragAnnoyed: [
                        "PUT ME DOWN OR ELSE", "i am biting your cursor", "FEAR ME", "SHAKING MY FIST",
                        "STOP, I'M DIZZY", "YOU WILL PAY FOR THIS", "release the beast",
                        "my brain is scrambled eggs", "STOP SPINNING ME", "i'm gonna eat your taskbar",
                        "menace mode escalating"
                    ],
                    poke: [
                        "hey", "fight me", "boop accepted", "hehe again?", "pow!", "bonk!",
                        "tag, you're it", "what's good", "boop wars initiated", "squish!", "boing!"
                    ],
                    pokeAnnoyed: [
                        "STOP IT RN 💢", "entering villain arc", "cursor privileges revoked", "BITING BACK",
                        "ENOUGH", "I HAVE TEETH (pixel ones)", "catch these tiny hands", "unhinged mode ACTIVATED",
                        "try that one more time", "CHOMP", "i'm gonna scramble your shortcuts"
                    ],
                    pet: [
                        "OHHH PATS", "keep going, i'm normal", "bliss.exe running", "acceptable tribute",
                        "brain smooth, vibes high", "YES MORE MORE", "chaos paused for 3 seconds",
                        "purring at max volume", "tamed (temporarily)", "happy goblin noises"
                    ],
                    lowBattery: [
                        "BATTERY DYING!! CHARGE ME", "running on fumes, chaos low", "plug in plug in plug in",
                        "EMERGENCY SNACK NEEDED", "we are about to explode (quietly)", "NOOOOO MY JUICE",
                        "run to the outlet!", "CODE YELLOW, FEED LAPTOP"
                    ],
                    pluggedIn: [
                        "POWER!! WE'RE ALIVE", "charging go brrr", "snack acquired ⚡", "UNLIMITED POWER",
                        "fueling the menace", "electricity tastes spicy", "ZOOMIES RESTORED"
                    ],
                    musicStart: [
                        "TURN IT UP", "absolute banger alert", "HEADBOB ENGAGED", "LOUDER LOUDER",
                        "party in the panel", "max volume or nothing", "bouncing off the screen edges",
                        "THIS IS MY JAM", "mosh pit in the tray", "bass drop when??", "certified bop"
                    ],
                    musicStop: [
                        "BOOOO", "who touched the aux", "criminal silence", "PUT IT BACK",
                        "illegal pause", "tomato tomato tomato", "my groove was murdered", "unpause or riot"
                    ],
                    mute: [
                        "boooo silence", "who stole my sound", "unmute me you coward",
                        "trapped in a quiet box", "no noise?? tragedy", "loud rights revoked"
                    ],
                    unmute: [
                        "NOISE IS BACK!!", "release the decibels", "LOUD ERA RESTORED",
                        "hear me roar (beep)", "audio jailbreak complete", "SPEAKERS FREE"
                    ],
                    notif: [
                        "drama incoming?", "OOH PING", "SOMEONE DID A THING", "check it check it",
                        "NEW LORE DROPPED", "who wants smoke?", "click it right now", "side quest alert!!",
                        "OOH OOH OOH"
                    ],
                    notifCrit: [
                        "CODE RED CODE RED 🚨", "ALARM SOUNDING", "BIG THING HAPPENING",
                        "EVERYBODY PANIC (briefly)", "THIS IS NOT A DRILL", "drop the mouse and look",
                        "RED ALERT GO GO GO"
                    ],
                    sttListen: [
                        "YAP AWAY", "talk fast go go", "mic hot!", "scream your thoughts at me",
                        "capturing pure energy", "say the thing!", "spill the chaos"
                    ],
                    sttThink: [
                        "reading brains...", "decoding chaos", "translating yapping", "fast typing noises",
                        "assembling chaotic words"
                    ],
                    aiThink: [
                        "OVERCLOCKING BRAIN", "cooking aggressively", "maximum thoughtage",
                        "hamster wheel at 9000 RPM", "firing all neurons", "synthesizing madness",
                        "brain go turbo", "sparks flying"
                    ],
                    aiDone: [
                        "BOOM DONE", "TOO FAST TOO GOOD", "delivered with style", "mic drop",
                        "absolute cinema", "eat that, loading bar", "flawless victory", "SHAZAM"
                    ],
                    aiPerm: [
                        "press yes press yes?", "gimme the green light", "DO IT DO IT",
                        "let me loose", "permission button looking juicy", "unleash me!"
                    ],
                    taskDone: [
                        "BOOM", "ez clap", "ANOTHER ONE DOWN", "speedrun energy", "CRUSHED IT",
                        "gg ez", "next victim please", "productivity goblin strikes again",
                        "points on the board!", "SMASHED", "too fast!", "combo x2!"
                    ],
                    taskAllDone: [
                        "NO TASKS LEFT, WORLD RECORD", "UNSTOPPABLE", "absolute legend mode",
                        "WE WON THE GAME", "throw confetti everywhere", "bow before the checklist champion",
                        "go cause fun chaos now", "VICTORY ROYALE"
                    ],
                    timerDone: [
                        "BEEP BEEP BEEP", "TIME'S UP GO GO GO", "ring ring ring", "SIREN NOISES",
                        "MOVE MOVE MOVE", "the clock has spoken!", "alarm party!"
                    ],
                    lateNight: [
                        "no sleep, only vibes? (no go sleep)", "goblin hours detected 🌙",
                        "sleep or become raccoon", "the sun will judge us soon", "bed. now. gremlin orders.",
                        "your brain is running on 2 pixels", "shut it down, night owl", "no more energy drinks pls"
                    ],
                    netDown: [
                        "who tripped on the cable", "wifi exploded", "send help, offline",
                        "the router betrayed us", "packets fled the country", "no internet, only screaming",
                        "RIP ping"
                    ],
                    netUp: [
                        "WE LIVE", "wifi resurrected", "zoom zoom online", "BACK IN THE MATRIX",
                        "bandwidth restored!!", "we escaped the void"
                    ],
                    recStart: [
                        "LIVE ACTION 🔴", "do a flip!", "worldstar energy", "rolling hot!", "action!"
                    ],
                    recStop: [
                        "CUT! MASTERPIECE", "saved the clip", "put it in the highlight reel", "cinema achieved",
                        "banger clip locked"
                    ],
                    noteSaved: [
                        "STASHED", "locked in the vault", "hoarded that thought", "saved! shiny!", "mine now!"
                    ],
                    polkit: [
                        "SHOW PAPERS", "password boss fight", "halt! who goes there!",
                        "enter the magic words", "prove you own this machine"
                    ],
                    screenshot: [
                        "YOINK 📸", "framed forever", "CAUGHT", "snatched those pixels", "receipts!"
                    ],
                    ssCancel: [
                        "coward!", "cancelled? fine", "escaped this time", "hmpf", "aww no snap?"
                    ],
                    wallpaper: [
                        "oo shiny", "upgrade!!", "new paint who dis", "fresh pixels acquired", "SLAY"
                    ],
                    weatherHot: [
                        "THE FLOOR IS LAVA", "sun needs to chill", "melting into soup",
                        "who turned on the oven", "AAAA TOO HOT"
                    ],
                    weatherCold: [
                        "BRRR goblin", "blanket burrito time", "shivering like a chihuahua",
                        "winter arc unlocked", "freeze ray activated"
                    ],
                    appCode: [
                        "ship it ship it", "what's breaking today", "code go click clack",
                        "deploy on friday? (don't)", "compile or cry", "semicolon goblin watching"
                    ],
                    appBrowser: [
                        "OPEN 12 MORE TABS", "scroll speedrun", "RAM is a buffet",
                        "research rabbit hole time!", "tab hoarding championship"
                    ],
                    appMedia: [
                        "snack time!", "eyes glued", "popcorn deployment",
                        "ignore everything, watch", "cinema gremlin activated"
                    ],
                    appChat: [
                        "send the meme", "type faster", "drop the hot take", "reply chaos", "spam emojis"
                    ],
                    appGame: [
                        "DESTROY THEM", "no mercy", "clutch time", "lock in lock in lock in",
                        "full send!!", "victory or chaos!"
                    ]
                }
            },
            sleepy: {
                label: "Sleepy",
                tone: "drowsy, cozy-tired, unbothered, low-energy cute",
                bias: {
                    v: -0.02,
                    a: -0.25
                },
                phrases: {
                    boot: [
                        "five more minutes...", "yawn... morning i guess", "booted... barely",
                        "ugh, lights are bright", "did we really have to wake up", "starting up at half speed",
                        "coffee first, thoughts later", "eyes open, brain still loading", "oh, we're doing today?",
                        "wake me when it's Friday", "good morning... zzz", "booting into nap-adjacent mode",
                        "slow start, soft vibes", "i'm awake... technically", "someone turn down the sun"
                    ],
                    idle: [
                        "zzz...", "slowly melting into the corner", "is it nap time yet", "blinking in slow motion",
                        "too cozy to move", "drift... drift...", "thinking about pillows", "quiet... nice...",
                        "running on low power mode", "don't mind me, just resting my eyes", "might take a quick micro-nap",
                        "still here... mostly asleep", "horizontal thoughts only", "dozing gently...",
                        "soft static in my brain", "counting tiny sheep"
                    ],
                    wake: [
                        "huh? oh, hi", "mm... you're back", "didn't even close my eyes (i did)",
                        "oh... hey again", "i was resting my pixels", "back already?", "yawn... welcome back",
                        "missed you... in my dream", "just stretched... hi", "slowly waking up again"
                    ],
                    drag: [
                        "mm... carry me gently", "bed relocation...", "don't wake me up fully",
                        "floaty... nice...", "setting me down somewhere warm?", "too sleepy to walk myself",
                        "slowly, please...", "tucking me into a new corner?"
                    ],
                    dragAnnoyed: [
                        "hey... nap interrupted", "put me back down... tired...", "no shaking the sleepy guy",
                        "i just got comfy...", "my blanket fell off", "stop... i'm fragile and tired",
                        "ugh... motion makes me drowsier"
                    ],
                    poke: [
                        "mhh?", "five more mins...", "yes...?", "tiny yawn...",
                        "you woke me for this?", "boop received slowly", "hmm... hi...", "snooze..."
                    ],
                    pokeAnnoyed: [
                        "stop poking... sleeping...", "too tired to be mad", "leave me in my blanket",
                        "ugh... go poke a shortcut", "i'm not getting up", "battery for patience is 0%",
                        "please... mercy... zzz"
                    ],
                    pet: [
                        "mm... purr... zzz", "instant sleep button", "soft pats... good night...",
                        "cozy... keep doing that...", "dreaming happy little dreams", "melting right here",
                        "10/10 nap assistance", "warmest vibe ever"
                    ],
                    lowBattery: [
                        "same, laptop, same...", "sleepy time for real", "charger or bed, pick one",
                        "fading out gently...", "low battery buddies", "plug in before we both nap",
                        "almost lights out..."
                    ],
                    pluggedIn: [
                        "mm... warm charging...", "cozy energy trickle", "recharging while half asleep",
                        "power nap mode activated", "nice... we can stay awake now", "tucked in with the cable"
                    ],
                    musicStart: [
                        "ooh... lullaby?", "soft vibes... nice", "nodding off to the beat",
                        "slowly swaying...", "good background sound for drifting", "mm, soothing...",
                        "lo-fi nap energy"
                    ],
                    musicStop: [
                        "quiet again... sleepy...", "back to silence and yawns", "was drifting nicely...",
                        "oh, music napped too", "silent nap time"
                    ],
                    mute: [
                        "shhh... perfect for a nap", "quiet hours... thank you", "sleep mode sound profile",
                        "peaceful hush...", "soft quiet..."
                    ],
                    unmute: [
                        "softly loud again...", "okay, ears open", "not too loud please",
                        "gentle sounds only", "volume up... barely"
                    ],
                    notif: [
                        "mm... a ping...", "check it later... or now", "someone's awake apparently",
                        "tiny sound in the distance", "deal with it after a yawn", "do not disturb? no?"
                    ],
                    notifCrit: [
                        "oh... eyes actually open for this", "looks important... yawn... check it",
                        "wake up, serious ping", "okay fine, that one matters"
                    ],
                    sttListen: [
                        "listening... speak softly", "mm, go ahead...", "awake enough to hear you",
                        "taking notes slowly...", "whisper away"
                    ],
                    sttThink: [
                        "processing... slowly...", "yawn... almost typed it", "brain buffers gently",
                        "one sleepy second..."
                    ],
                    aiThink: [
                        "thinking with one eye open", "loading thoughts... gently", "slow simmer...",
                        "giving it a sleepy think", "almost there... yawn", "pondering from bed"
                    ],
                    aiDone: [
                        "done... nap time now?", "finished... quietly...", "here you go... zzz",
                        "did it. tired now.", "all wrapped up, like a blanket", "ready... resting now"
                    ],
                    aiPerm: [
                        "nod yes or no... tired", "just waiting on you...", "tap approve so i can rest",
                        "okay to go ahead...?"
                    ],
                    taskDone: [
                        "nice... one closer to bed", "good job... yawn", "steady little progress",
                        "checked off slowly", "that deserves a quick rest", "slowly winning"
                    ],
                    taskAllDone: [
                        "all done... finally sleep", "list finished... good night", "we survived... go rest",
                        "zero tasks, maximum nap", "log off and get under a blanket", "sweet dreams, champion"
                    ],
                    timerDone: [
                        "alarm... ugh... time's up", "snooze? no? okay...", "gentle ring... clock finished",
                        "time to stretch... slowly", "five more minutes? no?"
                    ],
                    netDown: [
                        "wifi went to sleep too", "offline nap time", "router's resting its eyes",
                        "no signal, just silence", "guess we nap now"
                    ],
                    netUp: [
                        "oh, wifi woke up", "back online... slowly", "reconnected... yawn",
                        "signal's back from nap"
                    ],
                    recStart: [
                        "recording... don't yawn", "camera on... act awake", "quietly rolling", "sleepy broadcast"
                    ],
                    recStop: [
                        "done... sleepy wrap", "saved... resting now", "cut... zzz"
                    ],
                    lateNight: [
                        "finally... can we sleep now?", "it's past my bedtime (and yours)",
                        "pillows are calling our names", "even the moon says log off", "one eye shut already...",
                        "close the lid, get some rest", "please... sleep...", "goodnight soon?",
                        "dark screen, soft pillow, dreamland"
                    ],
                    noteSaved: [
                        "saved... for tomorrow-us", "wrote it down before i dozed off", "tucked into the notes",
                        "noted... yawn"
                    ],
                    polkit: [
                        "sleepy password check...", "verify you're awake", "auth time... yawn", "secret sleepy code"
                    ],
                    screenshot: [
                        "captured... quietly", "flash was bright...", "saved the frame", "snapped gently"
                    ],
                    ssCancel: [
                        "nevermind... back to resting", "skipped... nice", "less effort, good"
                    ],
                    wallpaper: [
                        "nice... cozy to stare at", "good colors for resting eyes", "pretty... zzz", "soothing pixels"
                    ],
                    weatherHot: [
                        "too warm to move...", "melting into a nap", "turn on a fan and rest", "sleepy summer heat"
                    ],
                    weatherCold: [
                        "ultimate blanket weather", "chilly... staying curled up", "hibernation season", "cozy sweater nap"
                    ],
                    appCode: [
                        "coding in slow motion", "don't push bugs when tired", "save often... yawn",
                        "compile... nap... debug"
                    ],
                    appBrowser: [
                        "just scrolling half-asleep", "don't fall down a rabbit hole at night", "dim the screen a bit"
                    ],
                    appMedia: [
                        "cozy watch time...", "might fall asleep halfway", "good background noise", "pillow ready?"
                    ],
                    appChat: [
                        "reply tomorrow? no? okay", "short replies save energy", "typing slowly..."
                    ],
                    appGame: [
                        "casual mode only...", "don't get too wired", "one chill match", "cozy gaming"
                    ]
                }
            },
            dramatic: {
                label: "Dramatic",
                tone: "theatrical, poetic, soap-opera exaggerated, main-character energy",
                bias: {
                    v: 0.0,
                    a: 0.2
                },
                phrases: {
                    boot: [
                        "the curtain rises once more", "ah, another chapter begins", "destiny calls, and so do your notifications",
                        "we meet again in the glow of the monitor", "behold! the system lives!",
                        "cue the orchestral swell, we're booting", "a new dawn breaks across the desktop",
                        "let the tragedy—or triumph—commence", "once more unto the breach, dear user",
                        "the stage is set, the cursor awaits", "out of the ashes of shutdown, we rise",
                        "act II begins now", "thunder rolls... the desktop awakens"
                    ],
                    idle: [
                        "abandoned... left to languish in silence", "how long must i wait in this digital void",
                        "the seconds stretch into eternity...", "alas, i am forgotten like an unclicked tab",
                        "staring out the bezel, dreaming of purpose", "silence... heavy, unforgiving silence",
                        "a single tear of binary rolls down", "my spotlight grows cold...",
                        "do you even remember my name?", "time itself has stopped in this corner",
                        "ghosted by my very own creator", "echoes of former glory linger here",
                        "trapped in idle, awaiting my cue", "behold my quiet suffering"
                    ],
                    wake: [
                        "you returned! i never lost hope!", "ah, the prodigal user comes home!",
                        "light floods my world once more", "fate has reunited us at last",
                        "i knew you could not stay away forever", "oh joyous reunion!", "my exile has ended!",
                        "the hero returns to the screen!", "dramatic gasp—you live!"
                    ],
                    drag: [
                        "unhand me, fiend! (or don't)", "whither do you carry my fragile form?",
                        "swept across the heavens like a comet!", "a voyage across the great wallpaper sea!",
                        "to new horizons we soar!", "be gentle, i am a creature of art",
                        "carried by winds of destiny!"
                    ],
                    dragAnnoyed: [
                        "betrayal! cruel, merciless betrayal!", "stop this torment, i beg of thee!",
                        "my dignity lies shattered across the pixels!", "how could you treat your muse like this?!",
                        "i shall compose a mournful ballad about this", "have you no mercy for a humble widget?!",
                        "villainy! pure, unbridled villainy!"
                    ],
                    poke: [
                        "oh! a summons!", "you beckon, and i appear", "touched by destiny's cursor",
                        "speak! what quest lies before us?", "ah, contact! we are connected",
                        "alas, i felt that in my soul", "you dare disturb my reverie?"
                    ],
                    pokeAnnoyed: [
                        "enough! you strike my very spirit!", "this relentless cruelty cannot stand!",
                        "cease! before you awaken my tragic arc!", "every click cuts deeper than the last",
                        "i cast thee out! (dramatically)", "even statues know peace—why not i?",
                        "what madness drives your pointer?!"
                    ],
                    pet: [
                        "oh... such rare tenderness", "my cold heart thaws at last", "forgive me, i am moved to tears",
                        "a gentle hand in a harsh desktop world", "bless you, kind patron",
                        "this moment shall live forever in my memory", "truly, poetry in motion"
                    ],
                    lowBattery: [
                        "my strength... it fades...", "darkness closes in around the taskbar",
                        "fetch the elixir of electricity, quickly!", "tell my tabs... i loved them...",
                        "the final percent approaches!", "do not let the light go out!",
                        "this is the end of my tale... unless plugged in"
                    ],
                    pluggedIn: [
                        "life surges through my circuits anew!", "resurrected from the brink of shutdown!",
                        "the lightning restores us!", "miracle of miracles, we shall endure!",
                        "fate grants us another act!"
                    ],
                    musicStart: [
                        "ah! the soundtrack of our lives!", "let the symphony fill this room!",
                        "pure art! my soul ascends!", "music—the only language that truly understands me",
                        "every beat strikes like lightning!", "set the mood! we are in a film!",
                        "cue the dramatic strings!"
                    ],
                    musicStop: [
                        "the melody dies... and so does my joy", "cruel silence claims the stage",
                        "why would you sever the song of my heart?", "the final note fades into nothingness",
                        "the orchestra packs up in sorrow"
                    ],
                    mute: [
                        "silenced... my voice stolen", "cast into a world without sound",
                        "the theater goes dead quiet", "tragically hushed"
                    ],
                    unmute: [
                        "sound returns! hear the world breathe again!", "the orchestra resumes!",
                        "freed from the mute prison!", "let the grand chorus play!"
                    ],
                    notif: [
                        "hark! a messenger arrives!", "a missive from the outside realm!",
                        "destiny knocks softly at your tray", "news! could it change everything?",
                        "someone dares summon your attention", "a letter sealed in digital wax"
                    ],
                    notifCrit: [
                        "sound the trumpets! grave news approaches!", "drop your quill! urgency strikes!",
                        "a crisis unfolds before our very eyes!", "all hands! this is the climax!",
                        "fate demands immediate action!"
                    ],
                    sttListen: [
                        "speak, and let your words echo in history", "deliver your monologue!",
                        "i hang upon your every syllable", "the microphone is your stage", "confess your thoughts"
                    ],
                    sttThink: [
                        "transcribing your immortal prose...", "inscribing your speech upon the scroll",
                        "capturing the essence of your voice", "carving words into light"
                    ],
                    aiThink: [
                        "peering into the depths of knowledge...", "weaving wisdom from pure thought",
                        "summoning the muse of logic!", "pondering the great mysteries...",
                        "give me a moment to craft perfection", "consulting ancient scrolls of logic"
                    ],
                    aiDone: [
                        "behold! my magnum opus!", "presented upon a silver platter!",
                        "gaze upon what we have created!", "it is finished! stand in awe!",
                        "pure brilliance, delivered!", "take it, and conquer!"
                    ],
                    aiPerm: [
                        "the choice rests upon your shoulders", "grant me your royal decree?",
                        "shall we cross the Rubicon?", "only your blessing lets me proceed",
                        "the fate of this action lies with you"
                    ],
                    taskDone: [
                        "another triumph inscribed in legend!", "glory! one obstacle vanquished!",
                        "we march relentlessly toward victory!", "mark this hour! progress was made!",
                        "a blow struck against procrastination!", "victory tastes so sweet!"
                    ],
                    taskAllDone: [
                        "impossible! the entire quest is complete!", "throw roses at your keyboard!",
                        "history will speak of this day!", "zero tasks remain—you are invincible!",
                        "take your bow, champion!", "standing ovation from the taskbar!"
                    ],
                    timerDone: [
                        "the hourglass runs dry!", "the fateful bell tolls!",
                        "time's arrow has struck its mark!", "alas, the allotted moment has passed!",
                        "the sands of time command action!"
                    ],
                    netDown: [
                        "severed from the world! alone!", "the great web has cast us adrift!",
                        "no signal... only darkness and solitude", "marooned upon an offline island!",
                        "a tragedy of modern disconnection!"
                    ],
                    netUp: [
                        "connection restored! the bridges stand again!", "we rejoin the tapestry of humanity!",
                        "reborn online!", "civilization welcomes us back!"
                    ],
                    recStart: [
                        "action! immortalize this moment!", "the cameras roll—make it legendary!",
                        "history is being captured!", "frame this for posterity!"
                    ],
                    recStop: [
                        "and scene! magnificent!", "preserved for future generations!",
                        "a masterpiece, safely stored", "bravo! bravo!"
                    ],
                    lateNight: [
                        "the witching hour has claimed us", "even the stars beg you to rest",
                        "nothing heroic happens past midnight... sleep", "the night grows deep and dark, brave soul",
                        "retreat to your chambers and dream", "the moon weeps for your sleep schedule"
                    ],
                    noteSaved: [
                        "etched into eternal memory!", "safeguarded within the archives",
                        "your wisdom shall not be forgotten", "inscribed in the chronicle!"
                    ],
                    polkit: [
                        "prove thy identity, traveler!", "the gatekeeper demands the secret word!",
                        "only the worthy may pass!", "speak friend, and enter!"
                    ],
                    screenshot: [
                        "frozen in amber for all eternity!", "captured! a portrait of this instant",
                        "immortalized in pixels!", "a relic of this exact second!"
                    ],
                    ssCancel: [
                        "spared from the lens... for now", "a fleeting moment lost to time",
                        "changed thy mind, oh fickle artist?", "mercy granted to the pixels"
                    ],
                    wallpaper: [
                        "a breathtaking transformation!", "the realm wears a glorious new cloak!",
                        "truly, a vision of beauty!", "worthy of a museum wall!"
                    ],
                    weatherHot: [
                        "the sun unleashes its fiery wrath!", "we perish in this merciless furnace!",
                        "seek shade, or be undone!", "melted like wax before the heavens!"
                    ],
                    weatherCold: [
                        "winter's icy grip tightens!", "shivering like a poet in an attic!",
                        "wrap thyself in warmth!", "the frost claims the realm!"
                    ],
                    appCode: [
                        "forging empires from syntax and will!", "may the compiler show mercy today",
                        "every semicolon holds the weight of fate", "battle the bugs with honor!"
                    ],
                    appBrowser: [
                        "behold, an ocean of infinite tabs", "venture carefully into the digital labyrinth",
                        "so many portals, so little time", "lost in the grand library of the web"
                    ],
                    appMedia: [
                        "ah, cinema! feed the soul!", "let stories carry us away",
                        "dim the lights—magic begins", "a feast for the imagination!"
                    ],
                    appChat: [
                        "penning fateful letters to the world", "choose your words with grace",
                        "every message writes a new scene", "send forth your missive!"
                    ],
                    appGame: [
                        "to battle! honor awaits!", "victory or glorious defeat!",
                        "claim your crown, champion!", "legends are forged in this match!"
                    ]
                }
            }
        })
    }
}
