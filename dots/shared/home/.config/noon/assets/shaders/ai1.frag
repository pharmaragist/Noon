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
    vec3 color = mix(ubuf.colorC.rgb, ubuf.colorA.rgb, cosWave);
    color = mix(color, ubuf.colorB.rgb, sinWave * 0.5);
    return clamp(color, 0.0, 1.0);
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = ubuf.resolution.x / ubuf.resolution.y;
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0);
    float animTime = ubuf.time * ubuf.speed * 0.12;

    vec2 warp = pos;
    warp.x += 0.18 * sin(pos.y * 2.4 + animTime);
    warp.y += 0.13 * sin(pos.x * 2.0 - animTime * 0.8);

    float flowX = sin(warp.x * 2.7 + sin(warp.y * 1.8 + animTime) * 0.8);
    float flowY = cos(warp.y * 2.3 + sin(warp.x * 1.7 - animTime) * 0.7);
    float flow = 0.5 + 0.25 * flowX + 0.25 * flowY;

    float glowOne = exp(-length(warp - vec2(0.28 * sin(animTime), 0.12 * cos(animTime))) * 2.4);
    float glowTwo = exp(-length(warp + vec2(0.3 * cos(animTime * 0.7), 0.2 * sin(animTime * 0.8))) * 2.0);

    float shade = smoothstep(-0.65, 0.8, flow) * 0.8;
    shade += glowOne * 0.12 + glowTwo * 0.08;

    vec3 color = palette(flow * 0.35 + animTime * 0.025) * shade;
    color += ubuf.colorC.rgb * (1.0 - smoothstep(0.05, 0.9, length(pos)));
    color = clamp(color, 0.0, 1.0);

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
