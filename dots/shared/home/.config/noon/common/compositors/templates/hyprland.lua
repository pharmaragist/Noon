-- Generated from Mem.wm
-- Global Settings & Paths
home = os.getenv("HOME")
shell_path = "${Paths.shellDir}"
scriptsDir = shell_path .. "/scripts"
shell_cmd = "qs -c " .. shell_path
ipc = ${Mem.wm.ipc ? '"' + Mem.wm.ipc + '"' : 'scriptsDir .. "/bin/npc call "'}
mainMod = "${Mem.wm.main_mod ?? 'SUPER'}"

-- Apps
terminal = "${Mem.wm.terminal}"
terminal_alt = "${Mem.wm.terminal_alt}"
terminal_opacity = ${Mem.wm.terminal_opacity}
browser = "${Mem.wm.browser}"
browser_alt = "${Mem.wm.browser_alt}"
editor = "${Mem.wm.editor}"
file_manager = "${Mem.wm.file_manager}"
task_manager = ipc .. "${Mem.wm.task_manager ?? 'sidebar reveal TaskManager'}"
task_manager_alt = ${Mem.wm.task_manager_alt ? '"' + Mem.wm.task_manager_alt + '"' : 'terminal .. \' fish -c "nvtop"\''}

-- Decoration & Layout
blur = ${!!Mem.wm.blur}
compiz = ${!!Mem.wm.compiz}
unblur_apps = ${!!Mem.wm.unblur_apps}
blur_size = ${Mem.wm.blur_size}
blur_passes = ${Mem.wm.blur_passes}
noise = ${Mem.wm.noise}
xray = ${!!Mem.wm.xray}
ignore_opacity = ${!!Mem.wm.ignore_opacity}
new_optimizations = ${!!Mem.wm.new_optimizations}
allow_tearing = ${!!Mem.wm.allow_tearing}
shadows = ${!!Mem.wm.shadows}
shadows_power = ${Mem.wm.shadows_power}
shadows_range = ${Mem.wm.shadows_range}
gaps_in = ${Mem.wm.gaps_in}
gaps_out = ${Mem.wm.gaps_out}
gaps_special = ${Mem.wm.gaps_special}
borders = ${Mem.wm.borders}
rounding = ${Mem.wm.rounding}
rounding_power = ${Mem.wm.rounding_power}
layers_alpha = ${Mem.wm.layers_alpha}
applications_opacity = ${Mem.wm.applications_opacity}
hypr_col_alpha = ${Mem.wm.hypr_col_alpha}
font_main = "${Mem.wm.font_main}"
layout = "${Mem.wm.layout}"
vertical = ${!!Mem.wm.vertical}
debug_overlay = ${!!Mem.wm.debug_overlay}
cursor_theme = "${Mem.wm.cursor_theme}"
cursor_size = ${Mem.wm.cursor_size}
animation_style = "${Mem.wm.animation_style}"
animation_scale = ${Mem.wm.animation_scale}
animation_mode = "${Mem.wm.animation_mode}"
direction = vertical and "vertical" or "horizontal"
external_monitor_mode = "${Mem.wm.external_monitor_mode ?? '1920x1080@75'}"
float_apps = ${!!(Mem.wm.float_apps ?? false)}
bar_location = "${Mem.wm.bar_location ?? 'left'}"
bar_width = ${Mem.wm.bar_width}
smart_gaps = ${!!Mem.wm.smart_gaps}

-- Monitors
active_monitor = hl.get_active_monitor()
m_width = active_monitor and active_monitor.width or 1920
m_height = active_monitor and active_monitor.height or 1080
