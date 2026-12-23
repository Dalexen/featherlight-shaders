// Opaque geometry: only stores surface data, all lighting happens later, once
// per visible pixel. Shared by terrain, block entities, entities, hand, particles.
#include "/lib/common.glsl"

#ifdef VSH
out vec2 uv;
out vec2 lmcoord;
out vec4 tint;
flat out vec3 normalW;
flat out int material;
#ifdef G_TERRAIN
out vec3 scenePos;
flat out vec4 sprite;      // centre and half size of this block's tile in the atlas
#endif

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;

#ifdef G_TERRAIN
in vec4 mc_Entity;
in vec4 mc_midTexCoord;
#include "/lib/waving.glsl"
#endif

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord = cleanLightmap((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy);
    tint = gl_Color;
    normalW = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    material = MAT_DEFAULT;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
#ifdef G_TERRAIN
    float id = floor(mc_Entity.x + 0.5);
    if (id >= 10001.0 && id <= 10004.0) material = MAT_FOLIAGE;
    else if (id == 10011.0) material = MAT_GLASS;
    else if (id == 10020.0) material = MAT_METAL;
    else if (id == 10021.0) material = MAT_POLISHED;
    else if (id == 10030.0) material = MAT_EMISSIVE;
    else if (id == 10032.0) material = MAT_LAVA;
    // crossed plant quads: light them like the ground they grow from
    if (id == 10001.0 || id == 10003.0 || id == 10004.0) normalW = vec3(0.0, 1.0, 0.0);
    if (material == MAT_FOLIAGE) {
        vec3 scene = (gbufferModelViewInverse * view).xyz;
        scene += waveOffset(scene + cameraPosition, id, gl_MultiTexCoord0.y < mc_midTexCoord.y, frameTimeCounter) * lmcoord.y;
        view = gbufferModelView * vec4(scene, 1.0);
    }
#endif
#ifdef G_TERRAIN
    scenePos = (gbufferModelViewInverse * view).xyz;
    sprite = vec4(mc_midTexCoord.xy, abs(uv - mc_midTexCoord.xy));   // same on every corner, so flat is safe
#endif
#ifdef G_HAND
    material = MAT_HAND;
#endif
#ifdef G_PARTICLES
    normalW = vec3(0.0, 1.0, 0.0);
#endif
    gl_Position = gl_ProjectionMatrix * view;
}
#else
in vec2 uv;
in vec2 lmcoord;
in vec4 tint;
flat in vec3 normalW;
flat in int material;
#ifdef G_TERRAIN
in vec3 scenePos;
flat in vec4 sprite;
#endif

uniform sampler2D gtexture;
uniform float alphaTestRef;
#ifdef G_ENTITIES
uniform vec4 entityColor;
#endif

/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outSurface;

#if defined G_TERRAIN && defined SURFACE_DETAIL
// Reads relief out of the block's own texture: dark texels sit lower than bright
// ones. The texture itself is untouched, only the way it catches light changes.
vec3 reliefNormal(vec3 n, float here) {
    float fade = smoothstep(40.0, 12.0, length(scenePos));
    if (fade <= 0.0 || material == MAT_FOLIAGE || material == MAT_LAVA || material == MAT_EMISSIVE) return n;
    vec3 px = dFdx(scenePos), py = dFdy(scenePos);
    vec2 tx = dFdx(uv), ty = dFdy(uv);
    vec3 a = cross(py, n), b = cross(n, px);
    vec3 T = a * tx.x + b * ty.x, B = a * tx.y + b * ty.y;
    float len = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
    vec2 texel = 1.0 / vec2(textureSize(gtexture, 0));
    vec2 lo = sprite.xy - sprite.zw + texel * 0.5, hi = sprite.xy + sprite.zw - texel * 0.5;
    float r = luma(textureLod(gtexture, clamp(uv + vec2(texel.x * 0.6, 0.0), lo, hi), 0.0).rgb);
    float u = luma(textureLod(gtexture, clamp(uv + vec2(0.0, texel.y * 0.6), lo, hi), 0.0).rgb);
    vec2 g = clamp(vec2(r, u) - here, -0.25, 0.25) * 1.5 * DETAIL_STRENGTH * fade;
    return normalize(n - (T * g.x + B * g.y) * len);
}
#endif

void main() {
    vec4 c = texture(gtexture, uv);
#if defined G_TERRAIN && defined SURFACE_DETAIL
    vec3 n = reliefNormal(normalW, luma(textureLod(gtexture, uv, 0.0).rgb));
#else
    vec3 n = normalW;
#endif
#ifdef G_TERRAIN
    float ao = tint.a;      // separateAo keeps baked AO out of the colour
    c.rgb *= tint.rgb;
#else
    float ao = 1.0;
    c *= tint;
#endif
    if (c.a < alphaTestRef) discard;
#ifdef G_ENTITIES
    c.rgb = mix(c.rgb, entityColor.rgb, entityColor.a);
#endif
    outColor = vec4(toLinear(c.rgb), 1.0);
    outSurface = packSurface(n, lmcoord, material, ao);
}
#endif
