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
    float animTime = ubuf.time * ubuf.speed * 0.12;

    float radius = length(pos);
    float angle = atan(pos.y, pos.x);
    float spiral = angle + 2.5 * radius - animTime * 1.5;
    float bands = 0.5 + 0.5 * sin(spiral * 5.0);
    float core = exp(-radius * 3.5);
    float halo = (1.0 - smoothstep(0.15, 0.9, radius)) * (0.5 + 0.5 * sin(spiral * 2.0));

    vec3 color = mix(ubuf.colorC.rgb * 0.4, ubuf.colorA.rgb, bands * 0.7 + core * 0.3);
    color += ubuf.colorB.rgb * halo * 0.25;
    color *= 0.85 + 0.15 * (1.0 - smoothstep(0.2, 1.2, radius));

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
