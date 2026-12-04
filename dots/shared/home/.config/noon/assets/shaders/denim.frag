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

float hashValue(vec2 point) {
    return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = ubuf.resolution.x / ubuf.resolution.y;
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0);
    float animTime = ubuf.time * ubuf.speed * 0.02;

    float stripePhase = fract((pos.x * 0.8 + pos.y) * 14.0 - animTime);
    float stripe = smoothstep(0.22, 0.34, stripePhase) * (1.0 - smoothstep(0.66, 0.78, stripePhase));

    vec2 weave = pos * vec2(110.0, 150.0);
    float threads = sin(weave.x) * sin(weave.y);
    float grain = hashValue(floor(uv * ubuf.resolution * 0.8));
    float texture = 0.5 + 0.25 * threads + 0.25 * grain;

    vec3 color = mix(ubuf.colorC.rgb * 0.55, ubuf.colorB.rgb, stripe * 0.75);
    color = mix(color, ubuf.colorA.rgb, texture * 0.22);
    color *= 0.85 + 0.15 * texture;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
