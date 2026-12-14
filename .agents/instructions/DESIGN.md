Noon Design System (DESIGN.md)

1. Core Principles
Dynamic First: Every runtime UI color is generated from the active wallpaper via matugen and read from semantic Material You roles. Never hardcode hex values in components or templates.
Material Design 3 (M3 Expressive): Flat, minimal surfaces with rounded corners, generous spacing, and clear visual hierarchy. Avoid heavy drop shadows, glossy effects, or decorative gradients.
Light & Dark Parity: Both light and dark modes must be generated cleanly from the same matugen templates.
Purposeful Motion: Use subtle, short animations only where they add spatial or state clarity.

2. Color System
Semantic Role Tokens (matugen)
Templates live in ~/.config/matugen/templates and compile to ~/.local/state/noon/user/generated. Bind UI elements strictly to semantic roles:
Role	Usage
surface / surface_container*	Window, bar, panel, and card backgrounds
on_surface / on_surface_variant	Primary and secondary text and icons
primary / secondary / tertiary	Interactive accents, active indicators, focus states
*_container / on_*_container	Filled pills, badges, active tabs, and chips
outline / outline_variant	Hairline borders and subtle dividers
error / on_error	Destructive actions, alerts, and error states
Brand Seed & Reference Palette
Use the following brand palette for static identity assets, documentation, and fallback/seed theming—not as hardcoded overrides in live shell components:
Token	Hex (sRGB)	Role
Brand Primary	#382888	Primary brand accent
Brand Deep	#281D68	Deep indigo anchor
Brand Secondary	#483D95	Secondary accent
Muted Indigo	#8986B4	Subtle accent / midtone
Cool Lavender	#BEC1D5	Muted border / neutral tint
Soft Slate	#E1E7EE	Light surface tint
Off-White	#F8F8F8	Light canvas / high-contrast base

3. Typography
Role	Font Family	Weight	Usage
Heading	Climate Crisis	700	Display titles, splash/lockscreen headers, brand marks
Body / UI	Google Sans	400	Shell controls, labels, notifications, settings, body copy
Accent / Mono	Fira Code	400	Terminal (foot), system stats, technical readouts, code
Tabular Numerals (tnum): Enable tnum on all dynamic numeric readouts (clocks, CPU/RAM/GPU metrics, timers, media timestamps) to prevent horizontal jitter.

4. Layout, Surfaces & Motion
Geometry: Flat surfaces with consistent rounding (bound to Mem.wm.rounding) and generous internal padding.
Hierarchy: Separate sections with whitespace and subtle surface-container contrast rather than heavy borders or shadows.
QML Animation Rules:
Prefer GPU-friendly transforms (Translate, opacity) over layout-recomputing properties (width, height, x, y).
Mutate ListModel or ScriptModel entries in place instead of recreating JS arrays.
Keep transitions short and restrained; never alter established easing curves unnecessarily.

5. Live Theming & Hot-Reload
Theme changes must apply instantly to all open applications with zero restarts.
Native Reload Mechanisms: Prefer each target's native reload path (POSIX signals, IPC sockets, or OSC escape sequences sent to PTYs for foot).
Silent & Non-Destructive: Reload scripts must execute quickly and silently—never clear terminal screens, reset application state, or print to stdout.
Format Conversion: Always convert colors to the exact format the target application parses (for example, rgb:RR/GG/BB for terminal OSC sequences) rather than assuming #rrggbb is accepted.
Verify Before Parsing: Inspect the exact generated output file in ~/.local/state/noon/user/generated before writing or updating any parser.

6. Implementation & Code Style
Minimal & Idiomatic: Write the minimum lines of readable, idiomatic code needed to get the job done. Avoid overly clever patterns or over-defensive boilerplate.
Comments: No separator banners or explanatory comments unless the logic is genuinely non-obvious.
Shell & Tooling:
Use POSIX sh for small helper and reload scripts.
Avoid extra dependencies and subshell-heavy pipelines.
Prefer single-pass processing (sed or awk) over chained pipelines.
State Separation: Keep persistent user configuration in ~/.noon/ (state: false) and transient/generated runtime state in ~/.local/state/noon/ (state: true).
