-- [ GENERAL BINDS ]

m_bind("S", hl.dsp.workspace.toggle_special())
m_bind("ALT+S", hl.dsp.window.move({ workspace = "special" }))

hl.bind("CTRL+" .. mainMod .. "+bracketleft", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("CTRL+" .. mainMod .. "+bracketright", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("CTRL+" .. mainMod .. "+up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("CTRL+" .. mainMod .. "+down", hl.dsp.focus({ workspace = "e+1" }))

m_bind("Page_Up", hl.dsp.focus({ workspace = "r-1" }))
m_bind("Page_Down", hl.dsp.focus({ workspace = "r+1" }))

hl.bind("CTRL+" .. mainMod .. "+ALT+right", hl.dsp.focus({ workspace = "m+1" }))
hl.bind("CTRL+" .. mainMod .. "+ALT+left", hl.dsp.focus({ workspace = "m-1" }))

hl.bind("CTRL+" .. mainMod .. "+Page_Down", hl.dsp.focus({ workspace = "r+1" }))
hl.bind("CTRL+" .. mainMod .. "+Page_Up", hl.dsp.focus({ workspace = "r-1" }))

m_bind("mouse_up", hl.dsp.focus({ workspace = "+1" }), { mouse = true })
m_bind("mouse_down", hl.dsp.focus({ workspace = "-1" }), { mouse = true })

hl.bind("CTRL+" .. mainMod .. "+mouse_up", hl.dsp.focus({ workspace = "r+1" }), { mouse = true })
hl.bind("CTRL+" .. mainMod .. "+mouse_down", hl.dsp.focus({ workspace = "r-1" }), { mouse = true })

m_bind("SHIFT+mouse_down", hl.dsp.window.move({ workspace = "r-1" }), { mouse = true })
m_bind("SHIFT+mouse_up", hl.dsp.window.move({ workspace = "r+1" }), { mouse = true })
m_bind("ALT+mouse_down", hl.dsp.window.move({ workspace = "-1" }), { mouse = true })
m_bind("ALT+mouse_up", hl.dsp.window.move({ workspace = "+1" }), { mouse = true })

m_bind("ALT+Page_Down", hl.dsp.window.move({ workspace = "+1" }))
m_bind("ALT+Page_Up", hl.dsp.window.move({ workspace = "-1" }))
m_bind("SHIFT+Page_Down", hl.dsp.window.move({ workspace = "r+1" }))
m_bind("SHIFT+Page_Up", hl.dsp.window.move({ workspace = "r-1" }))

m_bind("G", hl.dsp.group.toggle())
m_bind("CTRL+TAB", hl.dsp.group.next())

m_bind("Q", hl.dsp.window.close())
m_bind("ALT+SPACE", function()
    hl.dispatch(hl.dsp.window.resize({ x = 1280, y = 800 }))
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
end)

m_bind("SHIFT+Right", hl.dsp.window.move({ direction = "right" }))
m_bind("SHIFT+Left", hl.dsp.window.move({ direction = "left" }))
m_bind("SHIFT+Up", hl.dsp.window.move({ direction = "up" }))
m_bind("SHIFT+Down", hl.dsp.window.move({ direction = "down" }))

m_bind("D", hl.dsp.window.fullscreen({ mode = "maximized" }))
m_bind("F", hl.dsp.window.fullscreen())
m_bind("ALT+F", hl.dsp.exec_cmd("hyprctl dispatch fullscreenstate 0 3"))

m_bind("right", focus_dir("right"))
m_bind("left", focus_dir("left"))
m_bind("up", focus_dir("up"))
m_bind("down", focus_dir("down"))

m_bind("mouse:272", hl.dsp.window.drag(), { mouse = true })
m_bind("mouse:274", hl.dsp.window.drag(), { mouse = true })
m_bind("CTRL+mouse:272", hl.dsp.window.resize(), { mouse = true })
m_bind("mouse:273", hl.dsp.window.resize(), { mouse = true })

m_bind("P", hl.dsp.window.pin())

if layout == "scrolling" then
    m_bind("BracketRight", hl.dsp.layout("move +col"))
    m_bind("BracketLeft", hl.dsp.layout("move -col"))
    m_bind("ALT+right", hl.dsp.layout("move +200"))
    m_bind("ALT+left", hl.dsp.layout("move -200"))
    m_bind("SHIFT+right", hl.dsp.layout("colresize +conf"))
    m_bind("SHIFT+left", hl.dsp.layout("colresize -conf"))
    m_bind("SHIFT+up", hl.dsp.layout("colresize +0.1"))
    m_bind("SHIFT+down", hl.dsp.layout("colresize -0.1"))
    hl.bind("CTRL+" .. mainMod .. "+right", hl.dsp.layout("swapcol r"))
    hl.bind("CTRL+" .. mainMod .. "+left", hl.dsp.layout("swapcol l"))
    hl.bind("CTRL+ALT+" .. mainMod .. "+equal", hl.dsp.layout("colresize all 0.5"))
    m_bind("Home", hl.dsp.layout("fit tobeg"))
    m_bind("End", hl.dsp.layout("fit toend"))
    m_bind("A", hl.dsp.layout("fit active"))
    m_bind("SHIFT+A", hl.dsp.layout("fit all"))
    hl.bind("CTRL+" .. mainMod .. "+A", hl.dsp.layout("fit visible"))
end

hl.bind("CTRL+SHIFT+" .. mainMod .. "+right", hl.dsp.layout("movecoltoworkspace +1"))
hl.bind("CTRL+SHIFT+" .. mainMod .. "+left", hl.dsp.layout("movecoltoworkspace -1"))

m_bind("SHIFT+S", hl.dsp.exec_cmd(ipc .. " global toggle_screenshot"))

hl.bind(
    mainMod .. "+SHIFT+T",
    hl.dsp.exec_cmd('grim -g "$(slurp $SLURP_ARGS)" "tmp.png" && tesseract "tmp.png" - | wl-copy && rm "tmp.png"')
)

m_bind("SHIFT+C", hl.dsp.exec_cmd("hyprpicker -a"))

hl.bind("Print", hl.dsp.exec_cmd("grim - | wl-copy"), { locked = true })
hl.bind(
    "CTRL+Print",
    hl.dsp.exec_cmd(
        "mkdir -p $(xdg-user-dir PICTURES)/Screenshots && grim $(xdg-user-dir PICTURES)/Screenshots/Screenshot_\"$(date '+%Y-%m-%d_%H.%M.%S')\".png"
    ),
    { locked = true }
)

m_bind("ALT+R", hl.dsp.exec_cmd(scriptsDir .. "/bash/record.sh"))
hl.bind("CTRL+ALT+R", hl.dsp.exec_cmd(scriptsDir .. "/bash/record.sh --fullscreen"))
m_bind("SHIFT+ALT+R", hl.dsp.exec_cmd(scriptsDir .. "/bash/record.sh --fullscreen-sound"))

m_bind("T", hl.dsp.exec_cmd(terminal))
m_bind("C", hl.dsp.exec_cmd(editor .. " " .. shell_path))
m_bind("Return", hl.dsp.exec_cmd(terminal_alt))
m_bind("E", hl.dsp.exec_cmd(file_manager))
m_bind("B", hl.dsp.exec_cmd(browser))
m_bind("SHIFT+B", hl.dsp.exec_cmd(browser_alt))
m_bind("SHIFT+L", hl.dsp.exec_cmd("sleep 0.1 && systemctl suspend || loginctl suspend"), { locked = true })

hl.bind("CTRL+" .. mainMod .. "+V", hl.dsp.exec_cmd("pavucontrol-qt"))
hl.bind("CTRL+SHIFT+Escape", hl.dsp.exec_cmd(task_manager))
hl.bind("CTRL+" .. mainMod .. "+SHIFT+Escape", hl.dsp.exec_cmd(task_manager_alt))
hl.bind("CTRL+SHIFT+ALT+" .. mainMod .. "+Delete", hl.dsp.exec_cmd("systemctl poweroff || loginctl poweroff"))

for i = 1, 10 do
    m_bind(i % 10, hl.dsp.focus({ workspace = i }))
end

for i = 1, 10 do
    m_bind("ALT+" .. i % 10, hl.dsp.window.move({ workspace = i }))
end

for i = 1, 10 do
    m_bind("CTRL+" .. i % 10, hl.dsp.exec_cmd(ipc .. " sidebar reveal_no " .. i))
end

-- [ SHELL CONTROLS ]
-- Hacks
m_bind("Super_L", hl.dsp.global("noon:superHeld"))
m_bind("CTRL+R", reload_shell())
m_bind("CTRL+Period", hl.dsp.exec_cmd("wl-paste -p | xargs -0 " .. ipc .. " noon translate"))
m_bind("L", hl.dsp.exec_cmd(ipc .. " global lock"))
m_bind("SHIFT+R", hl.dsp.exec_cmd(ipc .. " global pick_random_wall"))
m_bind("ALT+D", hl.dsp.exec_cmd(ipc .. " global toggle_dormant_state"))
m_bind("Backslash", hl.dsp.exec_cmd(ipc .. " global toggle_beam"))
m_bind("X", hl.dsp.exec_cmd(ipc .. " noon open_pie default"))
m_bind("X", hl.dsp.exec_cmd(ipc .. " noon release_pie"), { release = true })
m_bind("CTRL+P", hl.dsp.exec_cmd(ipc .. " noon toggle_pie default"))
m_bind("SHIFT+Space", hl.dsp.exec_cmd(ipc .. " noon toggle_pie default"))

-- Media
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd(ipc .. " global toggle_playing"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd(ipc .. " global previous_track || playerctl previous"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd(ipc .. " global next_track || playerctl next"))
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(ipc .. " global pause_all_players"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(ipc .. " global volume_up"), { locked = false })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(ipc .. " global volume_down"), { locked = false })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"), { locked = true })

-- Brightness
hl.bind(
    "XF86MonBrightnessUp",
    hl.dsp.exec_cmd(ipc .. " global inc_brightness || brightnessctl set +5%"),
    { repeating = true, locked = true }
)
hl.bind(
    "XF86MonBrightnessDown",
    hl.dsp.exec_cmd(ipc .. " global dec_brightness || brightnessctl set 5%-"),
    { repeating = true, locked = true }
)

-- IPC
local beam_actions = {
    shot = "SHIFT+S",
    music = "ALT+M",
    weather = "ALT+W",
    hints = "ALT+Slash",
    appearance = "CTRL+S",
    tools = "CTRL+G",
}

local sidebar_actions = {
    Apps = "Space",
    Walls = "W",
    View = "CTRL+Tab",
    Downloads = "J",
    Beats = "M",
    AI = "A",
    History = "V",
    Emojis = "Period",
    Sounds = "grave",
    Widgets = "Alt+Tab",
    Shelf = "Z",
    Tweaks = "I",
    Notifs = "N",
    Web = "ALT+W",
    Plugins = "P",
    Tasks = "CTRL+T",
    Notes = "CTRL+N",
    Session = "Escape"
}

local noon_actions = {
    toggle_zen = "CTRL+SHIFT+X",
    toggle_beam = "Super_L",
    toggle_beam_pin = "ALT+P",
    toggle_bar_mode = "CTRL+X",
    swap_bar_position = "ALT+X",
    toggle_emoji = "Period",
}

local nobuntu_actions = {
    toggle_overview = "Super_L",
    toggle_notifs = "N",
    toggle_db = "comma",
    toggle_clipboard = "V"
}

local xp_actions = {
    toggle_run = "R",
    toggle_start_menu = "Super_L"
}

loop_ipc(xp_actions, "xp", "")
loop_ipc(nobuntu_actions, "nobuntu", "")

loop_ipc(noon_actions, "noon", "")
loop_ipc(beam_actions, "noon reveal_beam ", "")
loop_ipc(sidebar_actions, "sidebar reveal", "")
