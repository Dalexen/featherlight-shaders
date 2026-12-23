// Half resolution god rays: march towards the pixel and ask the shadow map
// at every step whether that bit of air is in the sun.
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
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;

/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 outVL;

void main() {
    outVL = vec4(0.0);
#ifdef HAS_SHADOWS
    if (lightCol.g < 0.002) return;
    float depth = textureLod(depthtex0, uv, 0.0).r;
    vec3 scene = (gbufferModelViewInverse * vec4(projectInverse(gbufferProjectionInverse, vec3(uv, depth) * 2.0 - 1.0), 1.0)).xyz;
    float dist = length(scene);
    vec3 dir = scene / dist;
    float reach = min(dist, shadowDistance * (isEyeInWater == 1 ? 0.35 : 0.8));

    vec3 a = (shadowProjection * (shadowModelView * vec4(0.0, 0.0, 0.0, 1.0))).xyz;
    vec3 b = (shadowProjection * (shadowModelView * vec4(dir * reach, 1.0))).xyz;
    float t = ign(gl_FragCoord.xy);
    float sum = 0.0;
    for (int i = 0; i < VL_SAMPLES; i++) {
        vec3 p = mix(a, b, (float(i) + t) / float(VL_SAMPLES));
        p.xy /= shadowDistortion(p.xy);
        p.z *= 0.2;
        sum += texture(shadowtex1, p * 0.5 + 0.5);
    }
    sum *= reach / float(VL_SAMPLES);
    float s = max(dot(dir, lightDir), 0.0);
    float phase = 0.10 + 0.55 * pow(s, 6.0) + 0.9 * pow(s, 40.0);
    // thicker air in the morning, in the rain and when standing in the dark
    float density = 0.0011 * (1.0 + 2.2 * exp(-lightDir.y * 5.0) + rainStrength * 2.0);
    density *= 1.0 + 1.6 * (1.0 - float(eyeBrightnessSmooth.y) / 240.0);
    vec3 col = lightCol;
    if (isEyeInWater == 1) { density = 0.016; col *= vec3(0.12, 0.55, 0.70); }
    outVL = vec4(col * sum * phase * density * VL_STRENGTH, 1.0);
#endif
}
#endif
