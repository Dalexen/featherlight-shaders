// Full resolution lighting: sky, sun shadows, ambient, torches, bounced light.
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/shadow.glsl"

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
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float wetness;
#ifdef SSGI
uniform sampler2D colortex4;
#endif

#include "/lib/lighting.glsl"

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

float viewZ(float depth) {
    return gbufferProjection[3][2] / (depth * 2.0 - 1.0 + gbufferProjection[2][2]);
}

#ifdef SSGI
// Depth-aware blur that also brings the half-res GI back to full resolution.
// Four bilinear taps placed on texel corners average a 4x4 block, which is
// exactly the footprint of the dither pattern, for the price of four reads.
vec4 gatherGI(float z, float slope) {
    vec2 texel = 1.0 / vec2(textureSize(colortex4, 0));
    vec4 sum = vec4(0.0);
    float weights = 0.0;
    vec2 corner = (floor(uv / texel - 0.5) + 1.0) * texel;
    for (int i = 0; i < 4; i++) {
        vec2 p = corner + (vec2(i & 1, i >> 1) * 2.0 - 1.0) * texel;
        float dz = abs(viewZ(textureLod(depthtex0, p, 0.0).r) - z);
        float w = exp(-dz * slope) + 1e-4;
        sum += textureLod(colortex4, p, 0.0) * w;
        weights += w;
    }
    return sum / weights;
}
#endif

void main() {
    vec3 base = texelFetch(colortex0, ivec2(gl_FragCoord.xy), 0).rgb;
    float depth = texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).r;
    float noise = ign(gl_FragCoord.xy);
    vec3 view = projectInverse(gbufferProjectionInverse, vec3(uv, depth) * 2.0 - 1.0);
    vec3 scene = (gbufferModelViewInverse * vec4(view, 1.0)).xyz;

    if (depth >= 1.0) {
        vec3 dir = normalize(mat3(gbufferModelViewInverse) * view);
        vec3 c = skyColor(dir) + stars(dir) + base * (1.0 - rainStrength) + aurora(dir, noise);
        c = addCloudsVolume(c, dir, cameraPosition.y, cameraPosition.xz, noise);
        outColor = vec4(c * (1.0 + (noise - 0.5) * 0.03), 1.0);
        return;
    }

    vec4 g = texelFetch(colortex1, ivec2(gl_FragCoord.xy), 0);
    int mat = surfaceMaterial(g);
    if (mat == MAT_UNLIT) { outColor = vec4(base, 1.0); return; }

    vec3 n = decodeNormal(g.xy);
    vec2 lm = unpack2x8(g.z);
    float ao = unpack2x8(g.w).y;
    lm.x = heldLight(lm.x, scene);

    vec4 gi = vec4(0.0, 0.0, 0.0, 1.0);
#ifdef SSGI
    if (mat != MAT_HAND) gi = gatherGI(-view.z, 3.0 / (0.4 - 0.02 * view.z));
#endif

    float shadow = 1.0;
#ifdef OVERWORLD
    // Beyond the shadow map, open sky is a good stand-in for "in the sun".
    shadow = smoothstep(0.55, 0.9, lm.y);
  #ifdef HAS_SHADOWS
    float facing = mat == MAT_FOLIAGE ? 1.0 : dot(n, lightDir);
    if (facing > 0.0 && lightCol.g > 0.001) {
        shadow = mix(shadowSoft(scene, n, noise), shadow, shadowFade(scene));
    }
  #endif
    #ifdef RAIN_PUDDLES
    base *= 1.0 - 0.38 * wetness * smoothstep(0.85, 0.97, lm.y) * sat(n.y) * float(mat != MAT_HAND);
    #endif
#endif
    vec3 c = lightSurface(base, n, lm, mat, ao, shadow, gi);
#ifdef SURFACE_DETAIL
    // a soft sheen where the sun catches the relief of the surface
    if (mat != MAT_FOLIAGE && shadow > 0.0 && dot(n, lightDir) > 0.0) {
        vec3 H = normalize(lightDir - normalize(scene));
        float gloss = mat == MAT_POLISHED || mat == MAT_METAL ? 0.7 : 0.10 + 0.16 * luma(base);
        c += lightCol * shadow * gloss * pow(max(dot(n, H), 0.0), 28.0) * DETAIL_STRENGTH;
    }
#endif
    outColor = vec4(c, 1.0);
}
#endif
