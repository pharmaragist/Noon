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

vec2 hashPoint(vec2 cell) {
    return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)),
                          dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

float cellEdge(vec2 point, float animTime) {
    vec2 cell = floor(point);
    vec2 local = fract(point);
    float nearest = 8.0;
    float second = 8.0;

    for (int offsetY = -1; offsetY <= 1; offsetY++) {
        for (int offsetX = -1; offsetX <= 1; offsetX++) {
            vec2 neighbor = vec2(offsetX, offsetY);
            vec2 seed = hashPoint(cell + neighbor);
            seed = 0.5 + 0.5 * sin(animTime + 6.28318 * seed);
            float distanceToSeed = length(neighbor + seed - local);
            if (distanceToSeed < nearest) {
                second = nearest;
                nearest = distanceToSeed;
            } else if (distanceToSeed < second) {
                second = distanceToSeed;
            }
        }
    }
    return second - nearest;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = ubuf.resolution.x / ubuf.resolution.y;
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0) * 4.0;
    float animTime = ubuf.time * ubuf.speed * 0.5;

    float edge = cellEdge(pos, animTime);
    float glow = 1.0 - smoothstep(0.0, 0.35, edge);
    float body = smoothstep(0.0, 0.5, edge);

    vec3 color = mix(ubuf.colorC.rgb * 0.5, ubuf.colorB.rgb, body * 0.6);
    color += ubuf.colorA.rgb * glow * 0.55;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
