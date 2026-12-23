#if defined OVERWORLD && defined SHADOWS
#define HAS_SHADOWS
#endif

float shadowDistortion(vec2 clip) { return length(clip) * 0.88 + 0.12; }

#if defined HAS_SHADOWS && !defined VSH
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform sampler2D shadowtex0;
uniform sampler2DShadow shadowtex1;

// returns shadow map coordinates, w = distortion factor
vec4 toShadowMap(vec3 scenePos, vec3 n) {
    float dist = length(scenePos);
    float texel = 2.0 * shadowDistance / float(shadowMapResolution);
    scenePos += n * texel * (0.35 + dist / shadowDistance * 2.6);
    vec3 clip = (shadowProjection * (shadowModelView * vec4(scenePos, 1.0))).xyz;
    float f = shadowDistortion(clip.xy);
    clip.xy /= f;
    clip.z *= 0.2;
    return vec4(clip * 0.5 + 0.5, f);
}

float shadowFade(vec3 scenePos) {
    return smoothstep(shadowDistance * 0.82, shadowDistance * 0.97, length(scenePos));
}

float shadowHard(vec3 scenePos, vec3 n) {
    vec4 s = toShadowMap(scenePos, n);
    if (any(greaterThan(abs(s.xy - 0.5), vec2(0.499)))) return 1.0;
    return mix(texture(shadowtex1, vec3(s.xy, s.z - 0.00006)), 1.0, shadowFade(scenePos));
}

// Contact hardening shadows: a tiny blocker search sizes the filter, so shadows
// are crisp where they touch and blurry far away, as if traced from a real sun.
float shadowSoft(vec3 scenePos, vec3 n, float noise) {
    float fade = shadowFade(scenePos);
    if (fade >= 1.0) return 1.0;
    vec4 s = toShadowMap(scenePos, n);
    float perBlock = 0.5 * shadowProjection[0][0] / s.w;
    float z = s.z - 0.00006;
    float angle = noise * 6.2831853;
    vec2 dir = vec2(cos(angle), sin(angle));
    float radius = 0.02;
#ifdef SOFT_SHADOWS
    float blockers = 0.0, depthSum = 0.0;
    vec2 bd = dir;
    for (int i = 0; i < 4; i++) {
        float d = textureLod(shadowtex0, s.xy + bd * perBlock * (0.12 + 0.16 * float(i)), 0.0).r;
        if (d < z) { blockers += 1.0; depthSum += d; }
        bd = vec2(-bd.y, bd.x);
    }
    // nothing in the way nearby: one filtered tap is enough
    if (blockers == 0.0) return mix(texture(shadowtex1, vec3(s.xy, z)), 1.0, fade);
    {
        float gap = (z - depthSum / blockers) * 10.0 / abs(shadowProjection[2][2]);
        radius += min(gap * 0.045, 0.55);
    }
#endif
    // never filter below about one shadow texel, that would only show staircases
    float r = max(radius * perBlock, 0.9 / float(shadowMapResolution));
    float sum = 0.0;
    const mat2 golden = mat2(-0.737369, 0.675490, -0.675490, -0.737369);
    for (int i = 0; i < SHADOW_SAMPLES; i++) {
        vec2 o = dir * sqrt((float(i) + 0.5) / float(SHADOW_SAMPLES)) * r;
        sum += texture(shadowtex1, vec3(s.xy + o, z));
        dir = golden * dir;
    }
    return mix(sum / float(SHADOW_SAMPLES), 1.0, fade);
}
#endif
