# AGENTS.md — Noon

Quickshell/QML shell at `~/.config/noon` (GPLv3).

## Context & Grounding
- Assume nothing. Never guess APIs, props, tokens, or files.
- Always track full context before changing code.
- Use the `graphify` graph to discover real widgets, services, assets, and dependencies.
- If needed context exists, access it directly. If you cannot access it, ask—never fabricate.

## Code
- 4 spaces, Unix LF, col 110, `ObjectsSpacing` (`qmlformat.ini`).
- Clear, clean, small, efficient. No comments, bloat, or defensive boilerplate.
- Deletion > addition. Reuse existing `qs.common.widgets`, `qs.services`, and helpers before creating.

## Tokens (verify in source)
- Use only defined singleton tokens (`Padding`, `Rounding`, `Colors`, `Fonts`). Never invent names.
- Enable `tnum: 1` on dynamic numeric readouts.

## UI & Motion
- Flat, low-noise, horizontal first. Bare icons beside labels—no nested cards or icon bg circles.
- Bottom-align sibling controls. Match controls to data types.
- Place scroll/edge fade overlays after their target (`z: 1`, `anchors.fill: parent`).
- Match explicit panel size math to `anchors.margins`. Guard reactive writes against unchanged values.
- Prefer GPU-friendly props (`Translate`, `opacity`, `scale`) and mutate models in place.

## State
- Shell source reads/writes `Mem.*` (`ConfigFileView`).
- `PluginFileView` is plugins-only; plugins treat `Mem.*` as read-only.
