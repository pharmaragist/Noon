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
    float animTime = ubuf.time * ubuf.speed * 0.15;
    float band = 0.5 + 0.5 * sin(uv.x * 6.0 + animTime * 2.0 + sin(uv.y * 3.0 + animTime));
    float glow = smoothstep(0.35, 0.9, band) * (0.6 + 0.4 * sin(animTime + uv.y * 4.0));
    vec3 color = mix(ubuf.colorC.rgb * 0.35, ubuf.colorA.rgb, glow);
    color += ubuf.colorB.rgb * pow(glow, 3.0) * 0.4;
    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
