// block ids come from block.properties
vec3 waveOffset(vec3 world, float id, bool top, float t) {
#ifdef WAVING_PLANTS
    float amount = 0.0;
    if (id == 10001.0) amount = top ? 0.09 : 0.0;
    else if (id == 10003.0) amount = 0.09;
    else if (id == 10002.0) amount = 0.028;
    if (amount == 0.0) return vec3(0.0);
    float a = dot(world, vec3(0.55, 0.35, 0.75));
    float gust = 0.6 + 0.4 * sin(t * 0.45 + dot(world.xz, vec2(0.045, 0.06)));
    return vec3(sin(t * 1.9 + a), 0.25 * sin(t * 2.6 + a * 1.7), cos(t * 1.6 + a * 1.3)) * amount * gust;
#else
    return vec3(0.0);
#endif
}
