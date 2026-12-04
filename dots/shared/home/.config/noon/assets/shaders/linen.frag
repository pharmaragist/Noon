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

float threadWave(float coordinate, float phase) {
    return sin(coordinate + 0.35 * sin(coordinate * 0.27 + phase));
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = ubuf.resolution.x / ubuf.resolution.y;
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0);
    float animTime = ubuf.time * ubuf.speed * 0.08;

    vec2 weave = pos * vec2(24.0, 21.0);
    float warp = threadWave(weave.x, animTime);
    float weft = threadWave(weave.y, -animTime);
    float weaveMask = 0.5 + 0.25 * warp + 0.25 * weft;
    float highlight = smoothstep(0.55, 0.95, weaveMask);

    vec3 color = mix(ubuf.colorC.rgb * 0.7, ubuf.colorA.rgb, highlight * 0.5);
    color += ubuf.colorB.rgb * smoothstep(0.1, 0.6, weaveMask) * 0.12;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
