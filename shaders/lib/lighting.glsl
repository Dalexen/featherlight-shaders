uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;

const vec3 torchCol = vec3(1.0, 0.50, 0.19);

float heldLight(float lmx, vec3 scenePos) {
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    return max(lmx, (held - length(scenePos)) / 15.0);
}

vec3 blockLight(float x) {
    float l = x * x;
    // hot and yellow close to the source, deep orange as it falls away
    return mix(torchCol, vec3(1.0, 0.74, 0.46), l * l) * (l * l * 2.1 + l * 0.32) * BLOCKLIGHT_STRENGTH;
}

vec3 emission(vec3 albedo, int mat) {
    if (mat == MAT_LAVA) return albedo * (0.8 + 3.2 * luma(albedo));
    float b = max(albedo.r, max(albedo.g, albedo.b));
    return albedo * b * 4.5;
}

vec3 lightSurface(vec3 albedo, vec3 n, vec2 lm, int mat, float ao, float shadow, vec4 gi) {
    float ndl = dot(n, lightDir);
    float direct = max(ndl, 0.0);
    if (mat == MAT_FOLIAGE) direct = 0.34 + 0.36 * abs(ndl);

    float occ = ao * gi.a;
#ifdef OVERWORLD
    float sky = lm.y * lm.y * (0.35 + 0.65 * lm.y);
    float skyWrap = 0.68 + 0.32 * n.y;
    // light the sun throws back up off the ground
    vec3 bounce = lightCol * 0.055 * (0.6 - 0.4 * n.y) * max(lightDir.y, 0.0);
#else
    float sky = 1.0;
    float skyWrap = 0.75 + 0.25 * n.y;
    vec3 bounce = vec3(0.0);
#endif
    vec3 light = lightCol * direct * shadow;
    light += (ambientCol * skyWrap + bounce) * sky * occ;
    light += blockLight(lm.x) * mix(occ, 1.0, lm.x * 0.5);
    light += vec3(0.0065, 0.0075, 0.010) * occ;
    light += gi.rgb;
    vec3 c = albedo * light;
    if (mat == MAT_EMISSIVE || mat == MAT_LAVA) c += emission(albedo, mat);
    return c;
}
