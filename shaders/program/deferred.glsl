// Half resolution screen-space global illumination + ambient occlusion.
// Every pixel fires a few short rays into the scene and gathers the light that
// nearby surfaces bounce back, including the glow of lava, lamps and torches.
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"

#ifdef VSH
out vec2 uv;
uniform mat4 gbufferModelViewInverse;
void main() {
    setupAtmosphere(gbufferModelViewInverse);
    uv = gl_MultiTexCoord0.xy;
    gl_Position = ftransform();
}
#else
in vec2 uv;
uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform float viewWidth;
uniform float viewHeight;

#include "/lib/lighting.glsl"

/* RENDERTARGETS: 4 */
layout(location = 0) out vec4 outGI;

const float GI_RADIUS = 2.6;

void main() {
    outGI = vec4(0.0, 0.0, 0.0, 1.0);
    vec2 size = vec2(viewWidth, viewHeight);
    vec2 px = (floor(uv * size) + 0.5) / size;
    float depth = textureLod(depthtex0, px, 0.0).r;
    if (depth >= 1.0 || depth < 0.56) return;

    vec3 pos = projectInverse(gbufferProjectionInverse, vec3(px, depth) * 2.0 - 1.0);
    vec3 n = mat3(gbufferModelView) * decodeNormal(textureLod(colortex1, px, 0.0).xy);
    float dist = -pos.z;
    if (dist > 110.0) return;
    pos += n * dist * 0.002;

    vec2 scale = vec2(gbufferProjection[0][0], gbufferProjection[1][1]) * 0.5 * GI_RADIUS / max(dist, 1.0);
    scale *= min(1.0, 0.28 / max(scale.x, scale.y));

    float noise = ign(gl_FragCoord.xy);
    float angle = noise * 6.2831853;
    float start = fract(noise * 7.13);
    vec2 dir = vec2(cos(angle), sin(angle));
    const mat2 golden = mat2(-0.737369, 0.675490, -0.675490, -0.737369);

    vec3 lightV = mat3(gbufferModelView) * lightDir;
    float ao = 0.0;
    vec3 gi = vec3(0.0);
    for (int i = 0; i < SSGI_SAMPLES; i++) {
        float r = (float(i) + start) / float(SSGI_SAMPLES);
        vec2 suv = px + dir * scale * (r * r * 0.92 + 0.08);
        dir = golden * dir;
        if (suv != clamp(suv, 0.0, 1.0)) continue;
        float sd = textureLod(depthtex0, suv, 0.0).r;
        if (sd >= 1.0 || sd < 0.56) continue;
        vec3 d = projectInverse(gbufferProjectionInverse, vec3(suv, sd) * 2.0 - 1.0) - pos;
        float len2 = dot(d, d) + 1e-4;
        d *= inversesqrt(len2);
        float facing = max(dot(n, d) - 0.06, 0.0);
        float fall = sat(1.0 - len2 / (GI_RADIUS * GI_RADIUS));
        ao += facing * fall;

        if (facing * fall > 0.0) {
            vec4 g = textureLod(colortex1, suv, 0.0);
            vec3 sn = mat3(gbufferModelView) * decodeNormal(g.xy);
            float back = max(-dot(sn, d), 0.0);
            vec3 albedo = textureLod(colortex0, suv, 0.0).rgb;
            vec2 lm = unpack2x8(g.z);
            int mat = surfaceMaterial(g);
            vec3 rad = lightCol * max(dot(sn, lightV), 0.0) * smoothstep(0.75, 1.0, lm.y) * 0.75 + blockLight(lm.x) * 0.35;
            rad *= albedo;
            if (mat == MAT_EMISSIVE || mat == MAT_LAVA) { rad += emission(albedo, mat) * 1.4; back = max(back, 0.4); }
            gi += rad * facing * back * fall;
        }
    }
    float w = 1.0 / float(SSGI_SAMPLES);
    float fade = smoothstep(110.0, 70.0, dist);
    outGI.a = mix(1.0, pow(sat(1.0 - ao * w * 2.1), AO_STRENGTH), fade);
    outGI.rgb = gi * w * 2.4 * SSGI_STRENGTH * fade;
}
#endif
