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
    float animTime = ubuf.time * ubuf.speed * 0.01;

    vec2 chunkCell = floor(pos * 3.0 + animTime);
    vec2 chunkLocal = fract(pos * 3.0 + animTime);
    vec2 dirtCell = floor(pos * 22.0);

    float chunkValue = hashValue(chunkCell);
    float speckValue = hashValue(dirtCell + floor(chunkValue * 4.0));
    float chunkTone = floor(chunkValue * 3.0) * 0.5;
    float speck = step(0.82, speckValue);
    float edgeDistance = min(min(chunkLocal.x, 1.0 - chunkLocal.x),
                             min(chunkLocal.y, 1.0 - chunkLocal.y));
    float seam = 1.0 - smoothstep(0.0, 0.05, edgeDistance);

    vec3 color = mix(ubuf.colorC.rgb * 0.6, ubuf.colorB.rgb, chunkTone);
    color = mix(color, ubuf.colorA.rgb * 0.8, speck * 0.35);
    color *= 1.0 - seam * 0.25;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
