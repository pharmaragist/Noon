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

float hash(vec2 point) {
    point = fract(point * vec2(123.34, 456.21));
    point += dot(point, point + 45.32);
    return fract(point.x * point.y);
}

float noise(vec2 point) {
    vec2 cell = floor(point);
    vec2 frac = fract(point);
    vec2 blend = frac * frac * (3.0 - 2.0 * frac);
    return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), blend.x),
               mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), blend.x), blend.y);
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
    vec2 pos = (uv - 0.5) * vec2(aspect, 1.0) * 1.1;
    float animTime = ubuf.time * ubuf.speed * 0.04;

    vec3 mantle = ubuf.colorC.rgb * 0.5;
    vec3 base = ubuf.colorC.rgb * 0.72;
    vec3 surface = mix(ubuf.colorC.rgb, ubuf.colorB.rgb, 0.32);
    vec3 pink = ubuf.colorA.rgb;
    vec3 mauve = ubuf.colorB.rgb;
    vec3 roseWater = mix(ubuf.colorA.rgb, ubuf.colorC.rgb, 0.5);
    vec3 red = mix(ubuf.colorA.rgb, ubuf.colorB.rgb, 0.5);

    vec2 warp = vec2(fbm(pos + vec2(0.0, animTime)),
                     fbm(pos + vec2(5.2, 1.3) - animTime * 0.8));
    float height = fbm(pos + warp * 1.8 + vec2(1.7, 9.2) + animTime * 0.4);

    float bands = 4.0;
    float band = fract(height * bands);
    float bandFadeIn = smoothstep(0.0, 0.2, band);
    float bandFadeOut = 1.0 - smoothstep(0.8, 1.0, band);
    float lineOne = 1.0 - bandFadeIn * bandFadeOut;
    lineOne = smoothstep(0.3, 0.9, lineOne);

    float bandTwo = fract(height * bands * 1.5);
    float fadeInTwo = smoothstep(0.0, 0.26, bandTwo);
    float fadeOutTwo = 1.0 - smoothstep(0.74, 1.0, bandTwo);
    float lineTwo = 1.0 - fadeInTwo * fadeOutTwo;
    lineTwo = smoothstep(0.4, 0.9, lineTwo);

    vec3 color = mantle;
    color = mix(color, base, smoothstep(0.15, 0.45, height));
    color = mix(color, surface, smoothstep(0.4, 0.7, height) * 0.6);

    vec3 lineColor = mix(pink, mauve, smoothstep(0.25, 0.75, height));
    color = mix(color, lineColor, lineOne * 0.38);

    color = mix(color, mauve * 0.65, lineTwo * 0.1);

    float peak = smoothstep(0.55, 0.85, height);
    peak *= peak * peak;
    color += red * peak * 0.08;
    color += pink * peak * 0.04;

    float depth = smoothstep(0.1, 0.6, height);
    color = mix(color, roseWater * 0.5, depth * 0.04);

    float vignette = 1.0 - smoothstep(0.55, 1.3, length(pos));
    color *= 0.7 + 0.3 * vignette;

    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
