// Sun, moon, sky colour and clouds. Colours are worked out once per vertex and
// handed to the fragment stage, so the sky costs very little per pixel.
#ifdef VSH
#define ATMO flat out
#else
#define ATMO flat in
#endif
ATMO vec3 sunDir;      // world space
ATMO vec3 lightDir;    // sun or moon, whichever is up
ATMO vec3 lightCol;
ATMO vec3 ambientCol;
ATMO vec3 zenithCol;
ATMO vec3 horizonCol;
ATMO vec3 glowCol;

uniform sampler2D noisetex;
uniform float rainStrength;
uniform float frameTimeCounter;

#ifdef VSH
uniform vec3 sunPosition;
uniform vec3 shadowLightPosition;
uniform vec3 fogColor;
uniform float nightVision;

void setupAtmosphere(mat4 viewInverse) {
    sunDir = normalize(mat3(viewInverse) * sunPosition);
    lightDir = normalize(mat3(viewInverse) * shadowLightPosition);
#if defined NETHER
    vec3 f = toLinear(fogColor);
    f = mix(f, vec3(0.14, 0.035, 0.015), 0.4);
    sunDir = lightDir = vec3(0.0, 1.0, 0.0);
    lightCol = vec3(0.0);
    zenithCol = f * 0.9;
    horizonCol = f * 1.5;
    glowCol = vec3(0.0);
    ambientCol = f * 0.7 + vec3(0.16, 0.10, 0.08);
#elif defined END
    sunDir = lightDir = normalize(vec3(0.35, 0.8, 0.45));
    lightCol = vec3(0.62, 0.48, 0.85) * 0.75;
    zenithCol = vec3(0.012, 0.007, 0.028);
    horizonCol = vec3(0.075, 0.035, 0.13);
    glowCol = vec3(0.30, 0.12, 0.5);
    ambientCol = vec3(0.25, 0.19, 0.36);
#else
    float h = sunDir.y;
    float day = smoothstep(-0.12, 0.22, h);
    float dusk = exp(-h * h * 22.0) * (1.0 - 0.85 * rainStrength);

    vec3 sunCol = mix(vec3(1.0, 0.36, 0.10), vec3(1.0, 0.92, 0.80), smoothstep(0.0, 0.38, h));
    sunCol *= 3.6 * smoothstep(0.0, 0.12, h);
    vec3 moonCol = vec3(0.16, 0.24, 0.42) * 0.65 * NIGHT_BRIGHTNESS * smoothstep(0.0, 0.12, -h);
    lightCol = (h > 0.0 ? sunCol : moonCol) * (1.0 - 0.92 * rainStrength);

    vec3 nightZenith = vec3(0.0035, 0.0065, 0.017) * NIGHT_BRIGHTNESS;
    vec3 nightHorizon = vec3(0.010, 0.018, 0.042) * NIGHT_BRIGHTNESS;
    zenithCol = mix(nightZenith, vec3(0.075, 0.215, 0.60), day);
    horizonCol = mix(nightHorizon, vec3(0.40, 0.66, 1.02), day);
    horizonCol = mix(horizonCol, vec3(0.80, 0.42, 0.25), dusk * 0.6);
    glowCol = vec3(1.0, 0.36, 0.08) * dusk * 1.7;

    vec3 rainZ = vec3(luma(zenithCol)) * vec3(0.85, 0.95, 1.1);
    vec3 rainH = vec3(luma(horizonCol)) * vec3(0.55, 0.60, 0.66);
    zenithCol = mix(zenithCol, rainZ, rainStrength);
    horizonCol = mix(horizonCol, rainH, rainStrength);
    ambientCol = zenithCol * 0.75 + horizonCol * 0.55 + vec3(0.006, 0.009, 0.016) * NIGHT_BRIGHTNESS;
#endif
    ambientCol += vec3(0.35) * nightVision;
}
#else

vec3 skyColor(vec3 dir) {
    float up = max(dir.y, 0.0);
    vec3 c = mix(zenithCol, horizonCol, exp(-up * 4.2));
    c *= 1.0 - 0.35 * sat(-dir.y * 2.0);
    float s = max(dot(dir, sunDir), 0.0);
#if defined OVERWORLD
    float s4 = s * s; s4 *= s4;
    c += glowCol * (0.25 + 0.75 * s4) * s * exp(-abs(dir.y) * 5.5);
    if (sunDir.y > -0.1) c += lightCol * (0.035 * s4 + 0.13 * pow(s, 48.0)) * step(0.0, sunDir.y);
#elif defined END
    vec2 q = dir.xz / (abs(dir.y) + 0.35);
    float n = texture(noisetex, q * 0.06).r * 0.6 + texture(noisetex, q * 0.14 + 0.3).g * 0.4;
    c += glowCol * n * n * n * 0.55;
#endif
    return c;
}

vec3 celestialBodies(vec3 dir) {
    vec3 c = vec3(0.0);
#ifdef OVERWORLD
    float clear = 1.0 - rainStrength;
    float s = dot(dir, sunDir);
    c += vec3(1.0, 0.72, 0.42) * smoothstep(0.99925, 0.9996, s) * 26.0 * smoothstep(-0.06, 0.02, dir.y) * clear;
#endif
#ifndef NETHER
    // Stars live in cells on the sky sphere; cells turn with the sun.
  #ifdef OVERWORLD
    float night = smoothstep(0.05, -0.18, sunDir.y) * (1.0 - rainStrength);
  #else
    float night = 0.8;
  #endif
    if (night > 0.0 && dir.y > -0.05) {
        vec3 axis = normalize(cross(sunDir, vec3(0.0, 0.31, 1.0)));
        vec3 p = vec3(dot(dir, sunDir), dot(dir, axis), dot(dir, cross(sunDir, axis))) * 95.0;
        vec3 cell = floor(p);
        vec3 h = fract(sin(vec3(dot(cell, vec3(127.1, 311.7, 74.7)), dot(cell, vec3(269.5, 183.3, 246.1)),
                                dot(cell, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
        float d = length(fract(p) - 0.3 - 0.4 * h);
        float star = step(0.985, h.x) * smoothstep(0.30, 0.0, d);
        c += mix(vec3(0.65, 0.78, 1.0), vec3(1.0, 0.85, 0.65), h.y) * star * (0.4 + 1.2 * h.z) * night * smoothstep(-0.05, 0.2, dir.y);
    }
#endif
    return c;
}

#if defined OVERWORLD && defined CLOUDS
float cloudDensity(vec2 p, int octaves) {
    float n = 0.0, a = 0.5, t = 0.0;
    for (int i = 0; i < octaves; i++) {
        n += texture(noisetex, p).r * a;
        t += a;
        a *= 0.48;
        p = p * 2.13 + vec2(0.37, 0.11);
    }
    float cover = mix(0.53, 0.30, rainStrength);
    return smoothstep(cover, cover + 0.26, n / t);
}

vec3 addClouds(vec3 sky, vec3 dir, float eyeY, vec2 eyeXZ, int octaves) {
    float height = 210.0 - eyeY;
    if (dir.y * sign(height) < 0.02 || abs(height) < 1.0) return sky;
    float dist = height / dir.y;
    vec2 p = (eyeXZ + dir.xz * dist + vec2(frameTimeCounter * 1.8, 0.0)) * 0.00016;
    float d = cloudDensity(p, octaves);
    if (d < 0.004) return sky;
    // One extra tap towards the sun gives the lit edge and the dark belly.
    float shade = cloudDensity(p + lightDir.xz * 0.0045 / max(lightDir.y, 0.25), 2);
    float s = max(dot(dir, lightDir), 0.0);
    float lit = exp(-shade * 1.5) * 0.85 + 0.15;
    vec3 c = lightCol * lit * (0.30 + 0.9 * pow(s, 10.0) * (1.0 - d * 0.7)) + ambientCol * 0.75 + glowCol * 0.25;
    return mix(sky, c, d * 0.92 * smoothstep(0.02, 0.20, abs(dir.y)));
}
#else
vec3 addClouds(vec3 sky, vec3 dir, float eyeY, vec2 eyeXZ, int octaves) { return sky; }
#endif
#endif
