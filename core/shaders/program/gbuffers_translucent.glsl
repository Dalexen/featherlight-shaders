// Everything see-through: drawn after the deferred pass and lit on the spot.
#include "/lib/common.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/shadow.glsl"

#ifdef VSH
out vec2 uv;
out vec2 lmcoord;
out vec4 tint;
out vec3 scenePos;
flat out vec3 normalW;
flat out int material;

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
#ifdef T_TERRAIN
in vec4 mc_Entity;
#endif

void main() {
    setupAtmosphere(gbufferModelViewInverse);
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord = cleanLightmap((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy);
    tint = gl_Color;
    normalW = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    material = MAT_DEFAULT;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    scenePos = (gbufferModelViewInverse * view).xyz;
#ifdef T_TERRAIN
    float id = floor(mc_Entity.x + 0.5);
    if (id == 10010.0) material = MAT_WATER;
    else if (id == 10011.0) material = MAT_GLASS;
    else if (id == 10030.0) material = MAT_EMISSIVE;
    if (material == MAT_WATER && normalW.y > 0.5) {
        vec3 w = scenePos + cameraPosition;
        scenePos.y += (sin(w.x * 0.9 + frameTimeCounter * 1.3) + sin(w.z * 1.1 + frameTimeCounter * 1.7)) * 0.018 * WATER_WAVES - 0.02;
        view = gbufferModelView * vec4(scenePos, 1.0);
    }
#endif
#ifdef T_FLAT_NORMAL
    normalW = vec3(0.0, 1.0, 0.0);
#endif
    gl_Position = gl_ProjectionMatrix * view;
}
#else
in vec2 uv;
in vec2 lmcoord;
in vec4 tint;
in vec3 scenePos;
flat in vec3 normalW;
flat in int material;

uniform sampler2D gtexture;
uniform float alphaTestRef;
uniform vec3 cameraPosition;
#ifdef G_ENTITIES
uniform vec4 entityColor;
#endif

#include "/lib/lighting.glsl"
#include "/lib/water.glsl"

#ifdef T_TERRAIN
/* RENDERTARGETS: 0,1,2 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outSurface;
layout(location = 2) out vec4 outWater;   // the game's own water texture and biome colour
#else
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;
#endif

void main() {
    vec4 c = texture(gtexture, uv);
#ifdef T_TERRAIN
    outWater = vec4(c.rgb * tint.rgb, c.a);
    if (material == MAT_WATER) {
        // Water is resolved entirely in composite1; just leave its surface and texture here.
        vec3 n = normalW;
        if (abs(n.y) > 0.5) {
            n = waterNormal(scenePos.xz + cameraPosition.xz, frameTimeCounter, length(scenePos));
            if (normalW.y < 0.0) n = -n;
        }
        outColor = vec4(0.0);
        outSurface = packSurface(n, lmcoord, MAT_WATER, 1.0);
        return;
    }
    c.rgb *= tint.rgb * tint.a;
#else
    c *= tint;
#endif
    if (c.a < alphaTestRef) discard;
#ifdef G_ENTITIES
    c.rgb = mix(c.rgb, entityColor.rgb, entityColor.a);
#endif
    vec2 lm = vec2(heldLight(lmcoord.x, scenePos), lmcoord.y);
    float shadow = 1.0;
#ifdef OVERWORLD
    shadow = smoothstep(0.55, 0.9, lm.y);
  #ifdef HAS_SHADOWS
    if (lm.y > 0.05 && lightCol.g > 0.001) shadow = mix(shadow, shadowHard(scenePos, normalW), 1.0 - shadowFade(scenePos));
  #endif
#endif
    vec3 lit = lightSurface(toLinear(c.rgb), normalW, lm, material, 1.0, shadow, vec4(0.0, 0.0, 0.0, 1.0));
#ifdef T_WEATHER
    c.a *= 0.45;
#endif
    outColor = vec4(lit, c.a);
#ifdef T_TERRAIN
    outSurface = packSurface(normalW, lmcoord, material, 1.0);
#endif
}
#endif
