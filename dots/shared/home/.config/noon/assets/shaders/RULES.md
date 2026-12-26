# Shader rules

Every shader here is a self-contained Qt Quick `ShaderEffect` fragment shader. The shell loads
only the baked `<name>.frag.qsb`; the `.frag` file is the source of truth and must always have a
matching baked file.

## Required header

Use this header verbatim, including order, types and the `ubuf` instance name:

```glsl
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 resolution;
    float speed;
    vec4 colorA;
    vec4 colorB;
    vec4 colorC;
} ubuf;
```

- These are the **only** uniforms. No samplers, no extra uniforms, no other instancing names.
  `ShaderLayer.qml` supplies exactly these properties.
- Always read uniforms as `ubuf.<name>` — never bare `time`, `speed`, etc.
- Always write `fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;` as the last statement.
- Colors come only from `ubuf.colorA` (accent), `ubuf.colorB` (secondary) and `ubuf.colorC`
  (background). Numeric mixing weights are fine; hardcoded palette colors are not.

## Naming

- Local variables and helper functions: `lowerCamelCase`.
- Only `const` values use `UPPER_SNAKE_CASE`.
- No single-letter locals except the loop counter `i`.
- Reuse these names for the same concepts across all shaders:

  | Name       | Meaning                                      |
  | ---------- | -------------------------------------------- |
  | `uv`       | `qt_TexCoord0` in `main()`                    |
  | `pos`      | aspect-corrected coordinates centred on zero |
  | `aspect`   | `ubuf.resolution.x / ubuf.resolution.y`       |
  | `animTime` | `ubuf.time * ubuf.speed * <scale>`            |
  | `color`    | final RGB value before `fragColor`            |
  | `phase`    | palette helper input                          |
  | `point`    | helper input coordinate                       |

- Motion always goes through `animTime`, never raw `ubuf.time`. That keeps `desktop.bg.shader.speed: 0`
  frozen and makes the speed option behave consistently.

## Making a new shader

1. Name it `<lowercase-name>.frag` with no spaces or dashes. The option value is that name
   without `.frag.qsb`.
2. Copy the header above verbatim.
3. In `main()`: set `uv`, optional `aspect`/`pos`, then `animTime`.
4. Build the pattern from `pos` and `animTime`; mix the three palette uniforms into `color`.
5. End with the `fragColor` line above. Keep loops small and fixed-length; no dynamic branches
   into texture lookups.
6. Bake it, then reload the shell and select the new name in the shader settings:

   ```sh
   /usr/lib64/qt6/bin/qsb --qt6 <name>.frag -o <name>.frag.qsb
   ```

`qsb --qt6` must exit cleanly. Never leave a `.frag` change without rebaking its `.qsb`.
