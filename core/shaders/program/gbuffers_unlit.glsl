// Lines, beams, glowing eyes, lightning, crumbling, glint and other things that
// bring their own colour. MAT_UNLIT tells the deferred pass to leave them alone.
#include "/lib/common.glsl"

#ifdef VSH
out vec2 uv;
out vec2 lmcoord;
out vec4 tint;

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord = cleanLightmap((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy);
    tint = gl_Color;
    gl_Position = gl_ProjectionMatrix * (gl_ModelViewMatrix * gl_Vertex);
}
#else
in vec2 uv;
in vec2 lmcoord;
in vec4 tint;

#ifndef U_COLOR_ONLY
uniform sampler2D gtexture;
#endif
uniform float alphaTestRef;

#ifdef U_OVERLAY
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;
#else
/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outSurface;
#endif

void main() {
#ifdef U_COLOR_ONLY
    vec4 c = tint;
#else
    vec4 c = texture(gtexture, uv) * tint;
#endif
    if (c.a < max(alphaTestRef, 0.004)) discard;
#if defined U_CRUMBLING
    outColor = c;                       // multiplicative blend, 0.5 is neutral
#elif defined U_GLINT
    outColor = vec4(toLinear(c.rgb) * 0.7, c.a);
#elif defined U_EMISSIVE
    outColor = vec4(toLinear(c.rgb) * 3.0, c.a);
#else
    float l = max(max(lmcoord.x, lmcoord.y), 0.06);
    outColor = vec4(toLinear(c.rgb) * l, c.a);
#endif
#ifndef U_OVERLAY
    outSurface = packSurface(vec3(0.0, 1.0, 0.0), lmcoord, MAT_UNLIT, 1.0);
#endif
}
#endif
