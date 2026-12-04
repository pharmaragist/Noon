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

vec3 palette(float phase) {
    float cosWave = 0.5 + 0.5 * cos(6.28318 * phase);
    float sinWave = 0.5 + 0.5 * sin(6.28318 * phase);
    return mix(ubuf.colorC.rgb, ubuf.colorA.rgb, cosWave) + ubuf.colorB.rgb * sinWave * 0.35;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = ubuf.resolution.x / ubuf.resolution.y;
    vec2 pos = (uv - 0.5) * 3.0 * vec2(aspect, 1.0);
    float animTime = ubuf.time * ubuf.speed * 0.3;
    float wave = sin(pos.x * 2.0 + animTime)
            + sin(pos.y * 2.5 + animTime * 1.3)
            + sin((pos.x + pos.y) * 1.5 + animTime * 0.7)
            + sin(length(pos) * 3.0 - animTime);
    vec3 color = palette(wave * 0.15 + animTime * 0.05);
    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
