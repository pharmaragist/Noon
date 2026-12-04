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
    point = fract(point * vec2(123.34, 456.21));
    point += dot(point, point + 45.32);
    return fract(point.x * point.y);
}

float noise(vec2 point) {
    vec2 cell = floor(point);
    vec2 fraction = fract(point);
    vec2 blend = fraction * fraction * (3.0 - 2.0 * fraction);
    return mix(mix(hashValue(cell), hashValue(cell + vec2(1.0, 0.0)), blend.x),
               mix(hashValue(cell + vec2(0.0, 1.0)), hashValue(cell + vec2(1.0, 1.0)), blend.x), blend.y);
}

float fbm(vec2 point) {
    float sum = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 3; i++) {
        sum += amplitude * noise(point);
        point = point * 2.03 + vec2(3.7, 1.3);
        amplitude *= 0.5;
    }
    return sum;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = ubuf.resolution.x / ubuf.resolution.y;
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0) * 1.5;
    float animTime = ubuf.time * ubuf.speed * 0.07;

    float turbulence = fbm(pos * 1.5 + animTime * 0.1);
    float bands = 0.5 + 0.5 * sin((pos.x + turbulence * 2.0) * 8.0 + animTime);
    float veins = smoothstep(0.75, 0.98, bands);

    vec3 color = mix(ubuf.colorC.rgb * 0.6, ubuf.colorA.rgb, bands * 0.5);
    color += ubuf.colorB.rgb * veins * 0.35;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
