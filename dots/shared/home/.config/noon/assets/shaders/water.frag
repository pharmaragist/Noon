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
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0) * 3.0;
    float animTime = ubuf.time * ubuf.speed * 0.1;

    float waveOne = sin(pos.x * 2.0 + pos.y + animTime * 2.0);
    float waveTwo = sin(pos.y * 2.5 - pos.x * 0.6 + animTime * 1.5);
    float waveThree = sin((pos.x + pos.y) * 3.0 - animTime * 2.5);
    float interference = waveOne + waveTwo + waveThree;

    float caustic = smoothstep(0.4, 1.2, interference);
    float depth = 0.5 + 0.5 * sin(pos.y * 1.5 - animTime);

    vec3 color = mix(ubuf.colorC.rgb * 0.55, ubuf.colorB.rgb, depth * 0.5);
    color += ubuf.colorA.rgb * caustic * 0.45;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
