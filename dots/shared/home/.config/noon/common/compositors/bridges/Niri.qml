import QtQuick
import qs.common
import qs.common.functions
import qs.common.utils

/*
Injects Mem.wm values as plain KDL. Included last so these values win.
*/

CompositorConfigGenerator {
    id: root

    readonly property var store: Mem.wm

    tag: "NiriConfigGenerator"
    filePath: Paths.standard.config + "/niri/variables.kdl"

    text: `
layout {
    gaps ${store.gaps_out}

    border {
        ${store.borders > 0 ? "on" : "off"}
        width ${store.borders}
    }

    shadow {
        ${store.shadows ? "on" : "off"}
        softness ${store.shadows_range}
        spread ${store.shadows_power}
        offset x=0 y=5
    }
}

cursor {
    xcursor-theme "${store.cursor_theme}"
    xcursor-size ${store.cursor_size}
    hide-when-typing
    hide-after-inactive-ms 3000
}

overview {
    zoom ${store.animation_scale}

    workspace-shadow {
        ${store.shadows ? "on" : "off"}
        softness ${store.shadows_range}
        spread ${store.shadows_power}
        offset x=0 y=10
    }
}

blur {
    ${store.blur ? "on" : "off"}
    passes ${store.blur_passes}
    offset ${store.blur_size}
    noise ${(store.noise / 100)}
}

binds {
    Super+T { spawn-sh r#"${store.terminal}"#; }
    Super+C { spawn-sh r#"${store.editor} ${Paths.shellDir}"#; }
    Super+Return { spawn-sh r#"${store.terminal_alt}"#; }
    Super+E { spawn-sh r#"${store.file_manager}"#; }
    Super+B { spawn-sh r#"${store.browser}"#; }
    Super+Shift+B { spawn-sh r#"${store.browser_alt}"#; }
    Ctrl+Shift+Escape {
        spawn-sh r#"${Paths.shellDir}/scripts/bin/npc call ${store.task_manager}"#;
    }
    Ctrl+Super+Shift+Escape { spawn-sh r#"${store.task_manager_alt}"#; }
}

window-rule {
    match app-id="^.*"
    geometry-corner-radius ${store.rounding}
    clip-to-geometry true
    background-effect {
        blur ${store.blur}
        noise ${(store.noise / 100)}
        xray ${store.xray}
    }
}
include "core/animations/${TextUtils.shellSingleQuoteEscape(store.animation_style)}.kdl"
`
}
