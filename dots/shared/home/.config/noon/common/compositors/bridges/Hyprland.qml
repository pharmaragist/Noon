import QtQuick
import qs.common
import qs.common.utils

/*
Injects Mem.wm values as Lua globals for Hyprland (hyprlua).
Load before binds and rules so these values win.
*/

CompositorConfigGenerator {
    id: root

    readonly property var store: Mem.wm

    tag: "HyprlandConfigGenerator"
    filePath: Paths.standard.config + "/hypr/variables.lua"

    text: `
-- Generated from Mem.wm
-- Global Settings & Paths
home = os.getenv("HOME")
shell_path = ${JSON.stringify(Paths.shellDir)}
scriptsDir = shell_path .. "/scripts"
shell_cmd = "qs -c " .. shell_path
ipc = ${store.ipc ? JSON.stringify(store.ipc) : 'scriptsDir .. "/bin/npc call "'}
mainMod = ${JSON.stringify(store.main_mod ?? "SUPER")}

-- Apps
terminal = ${JSON.stringify(store.terminal)}
terminal_alt = ${JSON.stringify(store.terminal_alt)}
terminal_opacity = ${store.terminal_opacity}
browser = ${JSON.stringify(store.browser)}
browser_alt = ${JSON.stringify(store.browser_alt)}
editor = ${JSON.stringify(store.editor)}
file_manager = ${JSON.stringify(store.file_manager)}
task_manager = ipc .. ${JSON.stringify(store.task_manager ?? "sidebar reveal TaskManager")}
task_manager_alt = ${store.task_manager_alt ? JSON.stringify(store.task_manager_alt) : 'terminal .. \' fish -c "nvtop"\''}

-- Decoration & Layout
blur = ${!!store.blur}
compiz = ${!!store.compiz}
unblur_apps = ${!!store.unblur_apps}
blur_size = ${store.blur_size}
blur_passes = ${store.blur_passes}
noise = ${store.noise}
xray = ${!!store.xray}
ignore_opacity = ${!!store.ignore_opacity}
new_optimizations = ${!!store.new_optimizations}
allow_tearing = ${!!store.allow_tearing}
shadows = ${!!store.shadows}
shadows_power = ${store.shadows_power}
shadows_range = ${store.shadows_range}
gaps_in = ${store.gaps_in}
gaps_out = ${store.gaps_out}
gaps_special = ${store.gaps_special}
borders = ${store.borders}
rounding = ${store.rounding}
rounding_power = ${store.rounding_power}
layers_alpha = ${store.layers_alpha}
applications_opacity = ${store.applications_opacity}
hypr_col_alpha = ${store.hypr_col_alpha}
font_main = ${JSON.stringify(store.font_main)}
layout = ${JSON.stringify(store.layout)}
vertical = ${!!store.vertical}
debug_overlay = ${!!store.debug_overlay}
cursor_theme = ${JSON.stringify(store.cursor_theme)}
cursor_size = ${store.cursor_size}
animation_style = ${JSON.stringify(store.animation_style)}
animation_scale = ${store.animation_scale}
animation_mode = ${JSON.stringify(store.animation_mode)}
direction = vertical and "vertical" or "horizontal"
external_monitor_mode = ${JSON.stringify(store.external_monitor_mode ?? "1920x1080@75")}
float_apps = ${!!(store.float_apps ?? false)}
bar_location = ${JSON.stringify(store.bar_location ?? "left")}
bar_width = ${store.bar_width}
smart_gaps = ${!!store.smart_gaps}

-- Monitors
active_monitor = hl.get_active_monitor()
m_width = active_monitor and active_monitor.width or 1920
m_height = active_monitor and active_monitor.height or 1080
`
}
