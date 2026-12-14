import QtQuick
import qs.common
import qs.common.utils

/*
Injects Mem.wm values as plain TOML for Umbriel.
*/

CompositorConfigGenerator {
    id: root

    readonly property var store: Mem.wm

    tag: "UmbrielConfigGenerator"
    filePath: Paths.standard.config + "/umbriel/variables.toml"

    text: `
# Generated from Mem.wm

[layout]
mode = '${store.layout}'
gap = ${store.gaps_out}

[input.cursor]
theme = '${store.cursor_theme}'
size = ${store.cursor_size}

[overview]
zoom = ${store.overview_scale}
background_blur = ${store.blur}
shortcuts = false

[appearance]
border_width = ${store.borders}
corner_radius = ${store.rounding}

[appearance.blur]
enabled = ${store.blur}
passes = ${store.blur_passes}
radius = ${store.blur_size}
noise = ${(store.noise / 100)}
optimized = ${store.new_optimizations}

[appearance.shadow]
enabled = ${store.shadows}
softness = ${store.shadows_range}

[animation.windows_in]
scale = ${store.animation_scale}

[animation.windows_out]
scale = ${store.animation_scale}

[keybinds]
"Super+T" = "spawn ${store.terminal}"
"Super+Return" = "spawn ${store.terminal_alt}"
"Super+C" = "spawn ${store.editor} ${Paths.shellDir}"
"Super+E" = "spawn ${store.file_manager}"
"Super+B" = "spawn ${store.browser}"
"Super+Shift+B" = "spawn ${store.browser_alt}"

[[window_rule]]
match = { app_id = ".*" }
opacity = ${store.applications_opacity}
blur = ${store.blur}
tearing = ${store.allow_tearing}

[include.optional]
files = ["core/animations/${store.animation_style}.toml"]

`
}
