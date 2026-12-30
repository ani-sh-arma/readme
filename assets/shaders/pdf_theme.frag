#include <flutter/runtime_effect.glsl>

// Required by Flutter ImageFilter.shader: first uniform is viewport size,
// sampler2D receives the rendered PDF page layer.
uniform vec2 u_size;
uniform vec3 u_bg;               // Target paper color (0..1 RGB)
uniform vec3 u_fg;               // Target ink color (0..1 RGB)
uniform float u_preserve_color;  // 0.0 = duotone scan, 1.0 = preserve saturated hues
uniform float u_invert_luma;     // 1.0 for dark themes, 0.0 for light/sepia themes
uniform sampler2D u_texture;

out vec4 fragColor;

vec3 rgb2hsl(vec3 c) {
    float maxC = max(max(c.r, c.g), c.b);
    float minC = min(min(c.r, c.g), c.b);
    float l = (maxC + minC) * 0.5;
    float d = maxC - minC;
    float s = 0.0;
    float h = 0.0;
    if (d > 0.0001) {
        s = l > 0.5 ? d / (2.0 - maxC - minC) : d / (maxC + minC);
        if (maxC == c.r) {
            h = (c.g - c.b) / d + (c.g < c.b ? 6.0 : 0.0);
        } else if (maxC == c.g) {
            h = (c.b - c.r) / d + 2.0;
        } else {
            h = (c.r - c.g) / d + 4.0;
        }
        h /= 6.0;
    }
    return vec3(h, s, l);
}

float hue2rgb(float p, float q, float t) {
    if (t < 0.0) t += 1.0;
    if (t > 1.0) t -= 1.0;
    if (t < 1.0 / 6.0) return p + (q - p) * 6.0 * t;
    if (t < 0.5) return q;
    if (t < 2.0 / 3.0) return p + (q - p) * (2.0 / 3.0 - t) * 6.0;
    return p;
}

vec3 hsl2rgb(vec3 hsl) {
    float h = hsl.x;
    float s = hsl.y;
    float l = hsl.z;
    if (s < 0.0001) return vec3(l);
    float q = l < 0.5 ? l * (1.0 + s) : l + s - l * s;
    float p = 2.0 * l - q;
    return vec3(
        hue2rgb(p, q, h + 1.0 / 3.0),
        hue2rgb(p, q, h),
        hue2rgb(p, q, h - 1.0 / 3.0)
    );
}

void main() {
    vec2 uv = FlutterFragCoord().xy / max(u_size, vec2(1.0));
    vec4 src = texture(u_texture, uv);
    if (src.a <= 0.001) {
        fragColor = src;
        return;
    }

    vec3 rgb = clamp(src.rgb / src.a, 0.0, 1.0);
    float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));

    // Map black ink (luma=0) -> u_fg, white paper (luma=1) -> u_bg
    vec3 duotone = mix(u_fg, u_bg, luma);

    if (u_preserve_color <= 0.01) {
        fragColor = vec4(duotone * src.a, src.a);
        return;
    }

    // Preserve hue & chroma for colored diagrams, photos, and highlights
    vec3 hsl = rgb2hsl(rgb);
    float satWeight = smoothstep(0.12, 0.38, hsl.y) * u_preserve_color;

    float bgLuma = dot(u_bg, vec3(0.2126, 0.7152, 0.0722));
    float fgLuma = dot(u_fg, vec3(0.2126, 0.7152, 0.0722));
    float targetL = mix(hsl.z, 1.0 - hsl.z, u_invert_luma);
    targetL = clamp(mix(min(bgLuma, fgLuma), max(bgLuma, fgLuma), targetL), 0.06, 0.94);

    vec3 colorPreserved = hsl2rgb(vec3(hsl.x, hsl.y * 0.92, targetL));
    vec3 finalRgb = mix(duotone, colorPreserved, satWeight);
    fragColor = vec4(finalRgb * src.a, src.a);
}
