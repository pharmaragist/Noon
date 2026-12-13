
-- Generated from Mem.wm
-- Global Settings & Paths
home = os.getenv("HOME")
shell_path = "/home/pharmaracist/.config/noon"
scriptsDir = shell_path .. "/scripts"
shell_cmd = "qs -c " .. shell_path
ipc = scriptsDir .. "/bin/npc call "
mainMod = "SUPER"

-- Apps
terminal = "foot"
terminal_alt = "kitty"
terminal_opacity = 1
browser = "firefox"
browser_alt = "hellium"
editor = "zed"
file_manager = "stoa"
task_manager = ipc .. "sidebar reveal TaskManager"
task_manager_alt = terminal .. ' fish -c "nvtop"'

-- Decoration & Layout
blur = false
compiz = false
unblur_apps = true
blur_size = 3
blur_passes = 4
noise = 0
xray = true
ignore_opacity = false
new_optimizations = true
allow_tearing = false
shadows = false
shadows_power = 3
shadows_range = 35
gaps_in = 5
gaps_out = 5
gaps_special = 50
borders = 0
rounding = 24
rounding_power = 2
layers_alpha = 0
applications_opacity = 1
hypr_col_alpha = 50
font_main = "Gabarito"
layout = "master"
vertical = true
debug_overlay = false
cursor_theme = "GoogleDot-White"
cursor_size = 25
animation_style = "standard"
animation_scale = 0.85
animation_mode = "slidevert"
direction = vertical and "vertical" or "horizontal"
external_monitor_mode = "1920x1080@75"
float_apps = false
bar_location = "left"
bar_width = 55
smart_gaps = false

-- Monitors
active_monitor = hl.get_active_monitor()
m_width = active_monitor and active_monitor.width or 1920
m_height = active_monitor and active_monitor.height or 1080
