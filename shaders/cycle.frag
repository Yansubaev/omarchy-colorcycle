#version 440
// Palette lookup with color cycling. Each cycle c = (low, high, amount, reversed).
// amount is the (fractional) shift computed on the CPU; the fraction blends
// neighbouring entries (Joseph Huckaby's BlendShift).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 c0; vec4 c1; vec4 c2; vec4 c3; vec4 c4; vec4 c5; vec4 c6; vec4 c7;
    vec4 c8; vec4 c9; vec4 c10; vec4 c11; vec4 c12; vec4 c13; vec4 c14; vec4 c15;
};
layout(binding = 1) uniform sampler2D indexMap;
layout(binding = 2) uniform sampler2D basePalette;

vec3 pal(float i) { return texture(basePalette, vec2((i + 0.5) / 256.0, 0.5)).rgb; }

void main() {
    float p = floor(texture(indexMap, qt_TexCoord0).r * 255.0 + 0.5);
    vec3 col = pal(p);
    // Unrolled: array constructors are missing from older GLSL targets.
    vec4 c = vec4(0.0);
    if      (p >= c0.x && p <= c0.y && c0.y > c0.x) c = c0;
    else if (p >= c1.x && p <= c1.y && c1.y > c1.x) c = c1;
    else if (p >= c2.x && p <= c2.y && c2.y > c2.x) c = c2;
    else if (p >= c3.x && p <= c3.y && c3.y > c3.x) c = c3;
    else if (p >= c4.x && p <= c4.y && c4.y > c4.x) c = c4;
    else if (p >= c5.x && p <= c5.y && c5.y > c5.x) c = c5;
    else if (p >= c6.x && p <= c6.y && c6.y > c6.x) c = c6;
    else if (p >= c7.x && p <= c7.y && c7.y > c7.x) c = c7;
    else if (p >= c8.x && p <= c8.y && c8.y > c8.x) c = c8;
    else if (p >= c9.x && p <= c9.y && c9.y > c9.x) c = c9;
    else if (p >= c10.x && p <= c10.y && c10.y > c10.x) c = c10;
    else if (p >= c11.x && p <= c11.y && c11.y > c11.x) c = c11;
    else if (p >= c12.x && p <= c12.y && c12.y > c12.x) c = c12;
    else if (p >= c13.x && p <= c13.y && c13.y > c13.x) c = c13;
    else if (p >= c14.x && p <= c14.y && c14.y > c14.x) c = c14;
    else if (p >= c15.x && p <= c15.y && c15.y > c15.x) c = c15;
    if (c.y > c.x) {
        float size = c.y - c.x + 1.0;
        float whole = floor(c.z);
        float frac = c.z - whole;
        float dir = c.w > 0.5 ? -1.0 : 1.0;
        float a = c.x + mod(p - c.x - dir * whole, size);
        float b = c.x + mod(a - c.x - dir, size);
        col = mix(pal(a), pal(b), frac);
    }
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
