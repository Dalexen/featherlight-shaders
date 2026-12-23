#include "/lib/settings.glsl"

const float PI = 3.14159265;

float sat(float x) { return clamp(x, 0.0, 1.0); }
vec3 sat3(vec3 x) { return clamp(x, vec3(0.0), vec3(1.0)); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 toLinear(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

// Interleaved gradient noise: a well spread dither that costs one line.
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

vec2 signNZ(vec2 v) { return vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0); }

vec2 encodeNormal(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 e = n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * signNZ(n.xy);
    return e * 0.5 + 0.5;
}

vec3 decodeNormal(vec2 e) {
    e = e * 2.0 - 1.0;
    vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y));
    if (n.z < 0.0) n.xy = (1.0 - abs(n.yx)) * signNZ(n.xy);
    return normalize(n);
}

float pack2x8(vec2 v) {
    v = floor(clamp(v, 0.0, 1.0) * 255.0 + 0.5);
    return (v.x + v.y * 256.0) / 65535.0;
}

vec2 unpack2x8(float p) {
    float i = floor(p * 65535.0 + 0.5);
    float hi = floor(i / 256.0);
    return vec2(i - hi * 256.0, hi) / 255.0;
}

// G-buffer 1: normal.xy | lightmap | material + baked AO
vec4 packSurface(vec3 n, vec2 lm, int mat, float ao) {
    return vec4(encodeNormal(n), pack2x8(lm), pack2x8(vec2(float(mat) / 255.0, ao)));
}

int surfaceMaterial(vec4 g) { return int(unpack2x8(g.w).x * 255.0 + 0.5); }

vec2 cleanLightmap(vec2 lm) { return clamp((lm - 1.0 / 32.0) * (32.0 / 30.0), 0.0, 1.0); }

vec3 projectInverse(mat4 m, vec3 ndc) {
    vec4 h = m * vec4(ndc, 1.0);
    return h.xyz / h.w;
}
