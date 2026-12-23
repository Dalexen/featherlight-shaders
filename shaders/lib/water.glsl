vec3 waterNormal(vec2 p, float t, float dist) {
    vec2 g = vec2(0.0);
    vec2 d = vec2(0.8, 0.6);
    float f = 0.75, a = 0.055, s = 1.1;
    p += texture(noisetex, p * 0.0045).rg * 3.2;
    for (int i = 0; i < 5; i++) {
        g += d * cos(dot(p, d) * f + t * s) * a;
        d = mat2(0.28, 0.96, -0.96, 0.28) * d;
        f *= 1.62; a *= 0.86; s *= 1.27;
    }
    g *= 0.85 * WATER_WAVES / (1.0 + dist * 0.045);
    return normalize(vec3(-g.x, 1.0, -g.y));
}

float caustics(vec2 p, float t) {
    vec2 q = p * 0.021;
    float a = texture(noisetex, q + vec2(t * 0.006, t * 0.004)).r;
    float b = texture(noisetex, q * 1.31 - vec2(t * 0.005, -t * 0.006)).g;
    float c = 1.0 - abs(a - b) * 3.0;
    c = max(c, 0.0);
    return c * c * c * 1.5;
}
