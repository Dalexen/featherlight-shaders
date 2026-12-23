// The sky itself is computed in deferred1. Only the textured moon passes through.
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
#if defined SKY_TEXTURED && defined OVERWORLD && defined MC_RENDER_STAGE_MOON
    if (renderStage != MC_RENDER_STAGE_MOON) discard;
    vec4 c = texture(gtexture, uv) * tint;
    outColor = vec4(toLinear(c.rgb) * vec3(0.85, 0.93, 1.1) * 1.4, c.a);
#else
    discard;
#endif
}
#endif
