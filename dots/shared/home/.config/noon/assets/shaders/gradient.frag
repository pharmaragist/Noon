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
    float animTime = ubuf.time * ubuf.speed * 0.1;
    float mixValue = smoothstep(0.0, 1.0, uv.y + 0.15 * sin(uv.x * 3.0 + animTime));
    vec3 color = mix(ubuf.colorC.rgb, ubuf.colorA.rgb, mixValue);
    color = mix(color, ubuf.colorB.rgb, 0.25 * (1.0 - mixValue) * (0.5 + 0.5 * sin(uv.x * 6.0 + animTime)));
    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
