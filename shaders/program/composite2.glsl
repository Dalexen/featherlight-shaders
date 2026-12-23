// Bloom, exposure, tone mapping and grading. Bloom reads the mip chain, which the
// GPU builds almost for free, instead of running a stack of blur passes.
#include "/lib/common.glsl"
const bool colortex0MipmapEnabled = true;

#ifdef VSH
out vec2 uv;
flat out float exposure;
uniform ivec2 eyeBrightnessSmooth;
void main() {
    uv = gl_MultiTexCoord0.xy;
    exposure = EXPOSURE;
#ifdef OVERWORLD
    // eyes adapt: open up in caves, close down in daylight
    exposure *= mix(1.75, 1.0, smoothstep(0.0, 0.8, float(eyeBrightnessSmooth.y) / 240.0));
#elif defined NETHER
    exposure *= 1.35;
#else
    exposure *= 1.25;
#endif
    gl_Position = ftransform();
}
#else
in vec2 uv;
flat in float exposure;
uniform sampler2D colortex0;
uniform float viewWidth;
uniform float viewHeight;

/* RENDERTARGETS: 3 */
layout(location = 0) out vec4 outColor;

#ifdef BLOOM
vec3 bloomLevel(float lod) {
    vec2 t = exp2(lod) / vec2(viewWidth, viewHeight);
    vec2 j = (ign(gl_FragCoord.xy) - 0.5) * t * 0.25;
    vec3 s = textureLod(colortex0, uv + j, lod).rgb * 0.28;
    s += textureLod(colortex0, uv + j + vec2(1.0, 0.4) * t, lod).rgb * 0.18;
    s += textureLod(colortex0, uv + j + vec2(-0.4, 1.0) * t, lod).rgb * 0.18;
    s += textureLod(colortex0, uv + j + vec2(-1.0, -0.4) * t, lod).rgb * 0.18;
    s += textureLod(colortex0, uv + j + vec2(0.4, -1.0) * t, lod).rgb * 0.18;
    return s;
}
#endif

// ACES fitted tone curve (the widely used fit by Stephen Hill)
vec3 aces(vec3 c) {
    c = mat3(0.59719, 0.07600, 0.02840, 0.35458, 0.90834, 0.13383, 0.04823, 0.01566, 0.83777) * c;
    c = (c * (c + 0.0245786) - 0.000090537) / (c * (0.983729 * c + 0.4329510) + 0.238081);
    return mat3(1.60475, -0.10208, -0.00327, -0.53108, 1.10813, -0.07276, -0.07367, -0.00605, 1.07602) * c;
}

void main() {
    vec3 c = texelFetch(colortex0, ivec2(gl_FragCoord.xy), 0).rgb;
#ifdef BLOOM
    vec3 b = bloomLevel(2.0) * 0.36 + bloomLevel(3.5) * 0.34 + bloomLevel(5.0) * 0.30;
    c = mix(c, b, 0.075 * BLOOM_STRENGTH);
    c += max(b - 0.9, 0.0) * 0.10 * BLOOM_STRENGTH;
#endif
    c = aces(c * exposure * 1.12);
    c = mix(vec3(luma(c)), c, SATURATION);
    c = pow(sat3(c), vec3(1.0 / 2.2));
#ifdef VIGNETTE
    vec2 q = uv - 0.5;
    c *= 1.0 - dot(q, q) * 0.32;
#endif
    c += (ign(gl_FragCoord.xy) - 0.5) / 255.0;
    outColor = vec4(c, luma(c));
}
#endif
