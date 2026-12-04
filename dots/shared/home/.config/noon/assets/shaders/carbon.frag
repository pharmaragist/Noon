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

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = ubuf.resolution.x / ubuf.resolution.y;
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0);
    float animTime = ubuf.time * ubuf.speed * 0.06;

    vec2 weave = pos * 12.0;
    vec2 cell = floor(weave);
    vec2 local = fract(weave);
    float checker = mod(cell.x + cell.y, 2.0);
    float horizontal = smoothstep(0.15, 0.35, abs(local.y - 0.5));
    float vertical = smoothstep(0.15, 0.35, abs(local.x - 0.5));
    float sheen = mix(horizontal, vertical, checker);
    sheen *= 0.85 + 0.15 * sin(animTime + cell.x * 0.6 + cell.y * 0.4);

    vec3 color = mix(ubuf.colorC.rgb * 0.55, ubuf.colorB.rgb, 0.35 + 0.3 * sheen);
    color += ubuf.colorA.rgb * pow(sheen, 3.0) * 0.2;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
