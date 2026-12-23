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
uniform float frameTimeCounter;
#ifdef DEPTH_OF_FIELD
uniform sampler2D depthtex0;
uniform float centerDepthSmooth;
uniform mat4 gbufferProjection;
#endif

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

// AgX, after Troy Sobotka; compact polynomial fit by Benjamin Wrensch.
// Keeps bright colours believable instead of neon, much like a real camera.
vec3 agx(vec3 c) {
    c = mat3(0.842479, 0.0423282, 0.0423757, 0.0784336, 0.878469, 0.0784336, 0.0792237, 0.0791661, 0.879143) * c;
    c = sat3((log2(max(c, 1e-10)) + 12.47393) / 16.5);
    vec3 x2 = c * c, x4 = x2 * x2;
    c = 15.5 * x4 * x2 - 40.14 * x4 * c + 31.96 * x4 - 6.868 * x2 * c + 0.4298 * x2 + 0.1191 * c - 0.00232;
    c = pow(max(c, 0.0), vec3(1.28));   // AgX is flat by design, this is its "punchy" look
    return mat3(1.196879, -0.0528969, -0.0529716, -0.0980209, 1.151903, -0.0980435, -0.0990297, -0.0989612, 1.151074) * c;
}

#ifdef DEPTH_OF_FIELD
float lensZ(float d) { return gbufferProjection[3][2] / (d * 2.0 - 1.0 + gbufferProjection[2][2]); }
float blurSize(float d, float focus) {
    if (d < 0.56) return 0.0;
    return min(abs(1.0 / max(focus, 0.5) - 1.0 / lensZ(d)) * 0.034 * DOF_STRENGTH, 0.0075);
}
vec3 lensBlur(vec3 sharp) {
    float focus = min(lensZ(centerDepthSmooth), 90.0);
    float r = blurSize(texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).r, focus);
    if (r * viewHeight < 0.7) return sharp;
    float lod = max(log2(r * viewHeight * 0.45), 0.0);
    vec2 dir = vec2(1.0, 0.0);
    vec3 sum = sharp;
    float w = 1.0;
    for (int i = 0; i < 14; i++) {
        dir = mat2(-0.737369, 0.675490, -0.675490, -0.737369) * dir;
        vec2 p = uv + dir * sqrt((float(i) + 0.7) / 14.0) * r * vec2(viewHeight / viewWidth, 1.0);
        float k = smoothstep(0.0, 0.6, blurSize(textureLod(depthtex0, p, 0.0).r, focus) / r);   // sharp things do not smear
        sum += textureLod(colortex0, p, lod).rgb * k;
        w += k;
    }
    return sum / w;
}
#endif

void main() {
    vec3 c = texelFetch(colortex0, ivec2(gl_FragCoord.xy), 0).rgb;
#ifdef DEPTH_OF_FIELD
    c = lensBlur(c);
#endif
#ifdef BLOOM
    vec3 b = bloomLevel(2.0) * 0.36 + bloomLevel(3.5) * 0.34 + bloomLevel(5.0) * 0.30;
    c = mix(c, b, 0.075 * BLOOM_STRENGTH);
    c += max(b - 0.9, 0.0) * 0.10 * BLOOM_STRENGTH;
    // light bouncing off the back of the film, a red halo around highlights
    if (HALATION > 0.0) c += max(b - 0.55, 0.0) * vec3(0.30, 0.065, 0.018) * HALATION;
#endif
#if TONEMAP == 1
    c = sat3(agx(c * exposure * 1.18));
#else
    c = pow(sat3(aces(c * exposure * 1.12)), vec3(1.0 / 2.2));
#endif
    float l = luma(c);
    c += LOOK_SHADOW_TINT * (1.0 - l) * (1.0 - l) + LOOK_LIGHT_TINT * l * l;
    c = mix(vec3(luma(c)), c, SATURATION);
    c = (c - 0.42) * CONTRAST + 0.42;
    c = sat3(c);
#ifdef VIGNETTE
    vec2 q = uv - 0.5;
    c *= 1.0 - dot(q, q) * 0.32;
#endif
    if (FILM_GRAIN > 0.0) {
        vec2 q = floor(gl_FragCoord.xy / max(viewHeight / 1080.0, 1.0)) + floor(fract(frameTimeCounter * 0.37) * 61.0) * vec2(17.0, 29.0);
        float g = fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453) + fract(sin(dot(q, vec2(39.346, 11.135))) * 24634.6345) - 1.0;
        c += g * 0.055 * FILM_GRAIN * (0.35 + 0.65 * sqrt(max(1.0 - luma(c), 0.0)));
    }
    c += (ign(gl_FragCoord.xy) - 0.5) / 255.0;
    outColor = vec4(sat3(c), sat(luma(c)));
}
#endif
