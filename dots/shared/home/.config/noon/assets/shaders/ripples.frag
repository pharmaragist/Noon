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
    float animTime = ubuf.time * ubuf.speed * 0.25;

    float radius = length(pos);
    float waveA = sin(radius * 14.0 - animTime * 3.0);
    float waveB = sin((pos.x - pos.y) * 5.0 + animTime * 1.4);
    float ripple = 0.5 + 0.25 * waveA + 0.15 * waveB;
    float ring = smoothstep(0.65, 0.95, ripple);

    vec3 color = mix(ubuf.colorC.rgb * 0.45, ubuf.colorA.rgb, ring);
    color += ubuf.colorB.rgb * (1.0 - ring) * 0.18 * (0.5 + 0.5 * waveB);
    color *= 0.8 + 0.2 * (1.0 - smoothstep(0.4, 1.3, radius));

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
