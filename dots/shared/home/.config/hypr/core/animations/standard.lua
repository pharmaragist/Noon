local anim_direction = getAnimDirection()

hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeOutExpo", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.1, 0 }, { 0.0, 1 } } })

hl.curve("pop", { type = "spring", mass = 1, stiffness = 480, dampening = 38 })
hl.curve("snappy", { type = "spring", mass = 1, stiffness = 540, dampening = 44 })
hl.curve("glide", { type = "spring", mass = 1, stiffness = 420, dampening = 38 })

hl.animation({ leaf = "global", enabled = true, speed = 7 * animation_scale, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 4 * animation_scale, bezier = "easeOutQuint" })

hl.animation({ leaf = "windows", enabled = true, speed = 8 * animation_scale, spring = "pop", style = "popin 80%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 8 * animation_scale, spring = "pop", style = "popin 80%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 7 * animation_scale, spring = "snappy", style = "popin 85%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 8 * animation_scale, spring = "snappy" })

hl.animation({ leaf = "fade", enabled = true, speed = 2.5 * animation_scale, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2 * animation_scale, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5 * animation_scale, bezier = "almostLinear" })

hl.animation({ leaf = "layers", enabled = true, speed = 3.5 * animation_scale, bezier = "easeOutExpo" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3.8 * animation_scale, bezier = "easeOutExpo", style = "slide bottom" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.5 * animation_scale, bezier = "quick", style = "slide bottom" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2 * animation_scale, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.3 * animation_scale, bezier = "almostLinear" })

hl.animation({ leaf = "workspaces", enabled = true, speed = 9 * animation_scale, spring = "glide", style = anim_direction })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 9 * animation_scale, spring = "glide", style = anim_direction })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 9 * animation_scale, spring = "glide", style = anim_direction })

hl.animation({ leaf = "zoomFactor", enabled = true, speed = 6 * animation_scale, bezier = "quick" })
