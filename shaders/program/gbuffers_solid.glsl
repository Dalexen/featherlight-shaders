// Opaque geometry: only stores surface data, all lighting happens later, once
// per visible pixel. Shared by terrain, block entities, entities, hand, particles.
#include "/lib/common.glsl"

#ifdef VSH
out vec2 uv;
out vec2 lmcoord;
out vec4 tint;
flat out vec3 normalW;
flat out int material;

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

uniform sampler2D gtexture;
uniform float alphaTestRef;
#ifdef G_ENTITIES
uniform vec4 entityColor;
#endif

/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outSurface;

void main() {
    vec4 c = texture(gtexture, uv);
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
    outSurface = packSurface(normalW, lmcoord, material, ao);
}
#endif
