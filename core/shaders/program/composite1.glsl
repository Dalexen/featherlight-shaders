// Water, ray marched reflections, fog and god rays.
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
uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex5;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float far;
uniform float wetness;
uniform float blindness;
uniform float darknessFactor;
uniform int isEyeInWater;

#include "/lib/water.glsl"
#include "/lib/lighting.glsl"

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

const vec3 waterAbsorb = LOOK_WATER_ABSORB;

float viewZ(float depth) {
    return gbufferProjection[3][2] / (depth * 2.0 - 1.0 + gbufferProjection[2][2]);
}

vec3 toView(vec2 p, float depth) { return projectInverse(gbufferProjectionInverse, vec3(p, depth) * 2.0 - 1.0); }
vec3 toScene(vec3 view) { return (gbufferModelViewInverse * vec4(view, 1.0)).xyz; }

vec2 toScreen(vec3 view) {
    vec4 c = gbufferProjection * vec4(view, 1.0);
    return c.xy / c.w * 0.5 + 0.5;
}

#ifdef REFLECTIONS
// Marches the depth buffer with growing steps, then bisects the hit.
// rgb = reflected colour, a = confidence
vec4 traceReflection(vec3 origin, vec3 dir, float noise) {
    float len = 0.12 + 0.03 * -origin.z;
    float t = len * (0.4 + 0.8 * noise), prev = 0.0;
    float grow = 1.0 + 5.2 / float(SSR_STEPS);
    for (int i = 0; i < SSR_STEPS; i++) {
        vec3 p = origin + dir * t;
        if (p.z > -0.06) break;
        vec2 s = toScreen(p);
        if (s != clamp(s, 0.0, 1.0)) break;
        float gap = -p.z - viewZ(textureLod(depthtex1, s, 0.0).r);
        if (gap > 0.0 && gap < (t - prev) * 2.0 + 0.4) {
            float lo = prev, hi = t;
            for (int j = 0; j < 5; j++) {
                float mid = 0.5 * (lo + hi);
                vec3 q = origin + dir * mid;
                vec2 m = toScreen(q);
                if (-q.z > viewZ(textureLod(depthtex1, m, 0.0).r)) hi = mid; else lo = mid;
            }
            s = toScreen(origin + dir * hi);
            float d = textureLod(depthtex1, s, 0.0).r;
            // a ray that slipped behind something thin is a miss, not a streak
            float miss = abs(-(origin + dir * hi).z - viewZ(d));
            if (d >= 1.0 || d < 0.56 || miss > 0.25 + 3.0 * (hi - lo) + 0.015 * -(origin + dir * hi).z) return vec4(0.0);
            vec2 e = smoothstep(vec2(0.0), vec2(0.09), s) * smoothstep(vec2(0.0), vec2(0.09), 1.0 - s);
            return vec4(textureLod(colortex0, s, 0.0).rgb, e.x * e.y);
        }
        prev = t;
        len *= grow;
        t += len;
    }
    return vec4(0.0);
}
#endif

vec3 fogged(vec3 c, vec3 scene, float dist) {
    vec3 dir = scene / max(dist, 1e-3);
#if defined NETHER
    float f = 1.0 - exp(-dist * 0.012);
    f = max(f, smoothstep(far * 0.7, far, dist));
#elif defined END
    float f = (1.0 - exp(-dist * 0.0022)) * 0.8;
    f = max(f, smoothstep(far * 0.8, far, dist));
#else
    float low = exp(-max(scene.y + cameraPosition.y - 63.0, 0.0) * 0.012);
    float f = 1.0 - exp(-dist * (0.0009 * HAZE + 0.0055 * rainStrength) * (0.4 + low));
    f = max(f, smoothstep(far * 0.78, far * 0.98, length(scene.xz)));
#endif
    vec3 air = skyColor(vec3(dir.x, max(dir.y, 0.0), dir.z));
#ifdef OVERWORLD
    if (GROUND_MIST > 0.0) {
        // Mist that pools in valleys, integrated exactly along the view ray.
        const float fall = 0.075;
        float base = exp(-max(cameraPosition.y - 62.0, -4.0) * fall);
        float slope = scene.y * fall;
        float path = abs(slope) > 0.001 ? (1.0 - exp(-slope)) / slope : 1.0;
        float patchy = 0.55 + 0.9 * texture(noisetex, (cameraPosition.xz + scene.xz) * 0.0011 + frameTimeCounter * 0.0004).r;
        float dawn = 0.55 + 1.6 * exp(-sunDir.y * sunDir.y * 14.0);
        float m = 1.0 - exp(-dist * 0.0070 * GROUND_MIST * base * path * patchy * dawn);
        float s = max(dot(dir, lightDir), 0.0);
        vec3 mist = ambientCol * 0.85 + lightCol * (0.07 + 0.30 * pow(s, 8.0)) + glowCol * 0.16 * s;
        c = mix(c, mist, m);
    }
#endif
    return mix(c, air, f);
}

void main() {
    ivec2 px = ivec2(gl_FragCoord.xy);
    vec3 c = texelFetch(colortex0, px, 0).rgb;
    vec4 g = texelFetch(colortex1, px, 0);
    float d0 = texelFetch(depthtex0, px, 0).r;
    float noise = ign(gl_FragCoord.xy);
    vec3 view = toView(uv, d0);
    vec3 scene = toScene(view);
    float dist = length(view);
    vec3 V = scene / max(dist, 1e-3);
    int mat = surfaceMaterial(g);
    bool hand = d0 < 0.56;

    if (d0 < 1.0 && !hand) {
        vec3 n = decodeNormal(g.xy);
        vec2 lm = unpack2x8(g.z);
        float skyMask = smoothstep(0.35, 0.95, lm.y);
#ifndef OVERWORLD
        skyMask = 1.0;
#endif
        float f0 = 0.0, metal = 0.0;

        if (mat == MAT_WATER) {
            vec2 r = uv;
            float d1 = texelFetch(depthtex1, px, 0).r;
            vec3 bent = mat3(gbufferModelView) * vec3(n.x, 0.0, n.z);
            vec2 ruv = clamp(uv + bent.xy * 0.45 / (1.0 + dist * 0.35), 0.001, 0.999);
            float rd = textureLod(depthtex1, ruv, 0.0).r;
            if (rd > d0) { r = ruv; d1 = rd; }
            c = textureLod(colortex0, r, 0.0).rgb;
            vec4 tex = texelFetch(colortex2, px, 0);
            tex.rgb = toLinear(tex.rgb);
            vec3 biome = tex.rgb / max(luma(tex.rgb), 0.02);
            if (isEyeInWater != 1) {
                vec3 floorPos = toScene(toView(r, d1));
                float thick = min(length(floorPos) - dist, 40.0);
#if defined CAUSTICS && defined OVERWORLD
                float k = caustics(floorPos.xz + cameraPosition.xz + floorPos.y * 0.4, frameTimeCounter);
                c *= 1.0 + (k - 0.35) * 0.5 * sat(thick * 0.6) * skyMask * sat(sunDir.y * 3.0) * (1.0 - rainStrength);
#endif
                vec3 trans = exp(-waterAbsorb * max(thick, 0.0));
                vec3 scatter = mix(LOOK_WATER_SCATTER, 0.075 * biome, 0.35) * (ambientCol + lightCol * 0.28 * max(lightDir.y, 0.0)) * (0.05 + 0.95 * skyMask);
                c = c * trans + scatter * (1.0 - trans);
                f0 = 0.022;
            } else {
                // from below: past the critical angle the surface is a mirror
                float up = abs(dot(V, n));
                c = mix(vec3(0.01, 0.07, 0.09) * (ambientCol + 0.02), c, smoothstep(0.60, 0.72, up));
            }
            // the vanilla texture floats on top, lit like any other surface
            vec3 lit = ambientCol * (0.08 + 0.92 * skyMask) + lightCol * 0.6 * max(lightDir.y, 0.0) * skyMask + blockLight(lm.x);
            c = mix(c, tex.rgb * lit, tex.a * WATER_TEXTURE * 0.7);
        }
#ifdef BLOCK_REFLECTIONS
        else if (mat == MAT_GLASS) f0 = 0.05;
        else if (mat == MAT_METAL) { f0 = 0.42; metal = 1.0; }
        else if (mat == MAT_POLISHED) f0 = 0.055;
#endif
#if defined RAIN_PUDDLES && defined OVERWORLD
        if (mat == MAT_DEFAULT && wetness > 0.01 && n.y > 0.75) {
            vec2 w = scene.xz + cameraPosition.xz;
            float pool = texture(noisetex, w * 0.0065).r * 0.65 + texture(noisetex, w * 0.021).g * 0.35;
            f0 = 0.08 * smoothstep(0.42, 0.62, pool) * wetness * smoothstep(0.88, 0.97, lm.y);
        }
#endif
#ifdef REFLECTIONS
        if (f0 > 0.003) {
            float cosT = sat(-dot(V, n));
            float fres = 1.0 - cosT;
            float f5 = fres * fres; f5 *= f5 * fres;
            float F = f0 + (1.0 - f0) * f5 * (mat == MAT_WATER ? 1.0 : sat(f0 * 12.0));
            vec3 R = reflect(V, n);
            if (mat == MAT_WATER && R.y < 0.0) R.y = -R.y;
            // Rays are only worth firing where the surface reflects noticeably.
            vec4 hit = vec4(0.0);
            float worth = smoothstep(0.026, 0.042, F);
            if (worth > 0.0) {
                hit = traceReflection(view, mat3(gbufferModelView) * R, noise);
                hit.a *= worth;
            }
            vec3 ref = hit.rgb;
            if (hit.a < 1.0) {
                vec3 sky = addClouds(skyColor(R), R, cameraPosition.y, cameraPosition.xz, 2) * skyMask;
                sky += ambientCol * 0.02 * (1.0 - skyMask);
                ref = mix(sky, hit.rgb, hit.a);
                skyMask *= 1.0 - hit.a;
            } else skyMask = 0.0;
            vec3 tintCol = mix(vec3(1.0), c / max(max(c.r, max(c.g, c.b)), 1e-3), metal * 0.75);
            c = mix(c, ref * tintCol, F);
  #ifdef OVERWORLD
            // the sun's own glint, with a real shadow test
            float spec = pow(max(dot(R, lightDir), 0.0), mat == MAT_WATER ? 420.0 : 160.0);
            if (spec * skyMask > 0.002) {
                float sh = 1.0;
    #ifdef HAS_SHADOWS
                sh = shadowHard(scene, n);
    #endif
                c += lightCol * spec * sh * skyMask * (mat == MAT_WATER ? 5.0 : 2.0 * f0 + 0.2);
            }
  #endif
        }
#endif
    }

    if (!hand && isEyeInWater == 0 && d0 < 1.0) c = fogged(c, scene, dist);
    if (isEyeInWater == 1) {
#if defined CAUSTICS && defined OVERWORLD
        if (d0 < 1.0 && !hand && mat != MAT_WATER) {
            float k = caustics(scene.xz + cameraPosition.xz + scene.y * 0.4, frameTimeCounter);
            c *= 1.0 + (k - 0.35) * 0.8 * unpack2x8(g.z).y * sat(sunDir.y * 3.0) * (1.0 - rainStrength);
        }
#endif
        vec3 trans = exp(-waterAbsorb * 0.45 * min(dist, 90.0));
        c = c * trans + vec3(0.010, 0.075, 0.095) * (ambientCol + lightCol * 0.15 + 0.02) * (1.0 - trans);
    } else if (isEyeInWater == 2) {
        c = mix(c, vec3(1.6, 0.35, 0.04), 1.0 - exp(-dist * 1.6));
    } else if (isEyeInWater == 3) {
        c = mix(c, vec3(0.65, 0.78, 0.95) * (ambientCol + 0.05), 1.0 - exp(-dist * 1.2));
    }

#if defined VOLUMETRIC_LIGHT && defined HAS_SHADOWS
    if (!hand) {
        vec2 t = 1.0 / vec2(textureSize(colortex5, 0));
        vec3 vl = textureLod(colortex5, uv, 0.0).rgb;
        vl += textureLod(colortex5, uv + vec2(1.5, 0.5) * t, 0.0).rgb;
        vl += textureLod(colortex5, uv + vec2(-0.5, 1.5) * t, 0.0).rgb;
        vl += textureLod(colortex5, uv + vec2(-1.5, -0.5) * t, 0.0).rgb;
        vl += textureLod(colortex5, uv + vec2(0.5, -1.5) * t, 0.0).rgb;
        c += vl * 0.2;
    }
#endif

    float dark = max(blindness, darknessFactor * 0.8);
    if (dark > 0.0) c *= mix(1.0, exp(-dist * 0.35), dark);

    outColor = vec4(max(c, 0.0), 1.0);
}
#endif
