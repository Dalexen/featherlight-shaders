// The sky itself is computed in deferred1. The game's own sun and moon textures pass through.
#include "/lib/common.glsl"
#ifdef VSH
out vec2 uv;
out vec4 tint;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    gl_Position = gl_ProjectionMatrix * (gl_ModelViewMatrix * gl_Vertex);
}
#else
in vec2 uv;
in vec4 tint;
uniform sampler2D gtexture;
uniform int renderStage;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;
void main() {
#if defined SKY_TEXTURED && defined OVERWORLD && defined MC_RENDER_STAGE_MOON && defined MC_RENDER_STAGE_SUN
    if (renderStage != MC_RENDER_STAGE_MOON && renderStage != MC_RENDER_STAGE_SUN) discard;
    vec4 c = texture(gtexture, uv) * tint;
    float glow = renderStage == MC_RENDER_STAGE_SUN ? 9.0 : 1.4;   // brightness only, so bloom picks it up
    outColor = vec4(toLinear(c.rgb) * glow, c.a);
#else
    discard;
#endif
}
#endif
