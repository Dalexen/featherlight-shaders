#include "/lib/common.glsl"
#ifdef VSH
out vec2 uv;
void main() {
    uv = gl_MultiTexCoord0.xy;
    gl_Position = ftransform();
}
#else
in vec2 uv;
uniform sampler2D colortex3;
uniform float viewWidth;
uniform float viewHeight;
layout(location = 0) out vec4 outColor;

void main() {
    vec2 t = 1.0 / vec2(viewWidth, viewHeight);
    vec4 m = textureLod(colortex3, uv, 0.0);
    vec4 n = textureLod(colortex3, uv + vec2(0.0, t.y), 0.0);
    vec4 s = textureLod(colortex3, uv - vec2(0.0, t.y), 0.0);
    vec4 e = textureLod(colortex3, uv + vec2(t.x, 0.0), 0.0);
    vec4 w = textureLod(colortex3, uv - vec2(t.x, 0.0), 0.0);
    float lo = min(m.a, min(min(n.a, s.a), min(e.a, w.a)));
    float hi = max(m.a, max(max(n.a, s.a), max(e.a, w.a)));
    float range = hi - lo;
    vec3 c = m.rgb;
#ifdef FXAA
    if (range > max(0.045, hi * 0.14)) {
        // blend along the edge direction
        float nw = textureLod(colortex3, uv + vec2(-t.x, t.y), 0.0).a, ne = textureLod(colortex3, uv + t, 0.0).a;
        float sw = textureLod(colortex3, uv - t, 0.0).a, se = textureLod(colortex3, uv + vec2(t.x, -t.y), 0.0).a;
        vec2 dir = vec2(-((nw + ne) - (sw + se)), (nw + sw) - (ne + se));
        dir.x = -(nw + ne - sw - se);
        dir.y = (nw + sw - ne - se);
        float k = 1.0 / (min(abs(dir.x), abs(dir.y)) + max((nw + ne + sw + se) * 0.03125, 0.0078125));
        dir = clamp(dir * k, vec2(-8.0), vec2(8.0)) * t;
        vec4 a = 0.5 * (textureLod(colortex3, uv - dir / 6.0, 0.0) + textureLod(colortex3, uv + dir / 6.0, 0.0));
        vec4 b = a * 0.5 + 0.25 * (textureLod(colortex3, uv - dir * 0.5, 0.0) + textureLod(colortex3, uv + dir * 0.5, 0.0));
        c = (b.a < lo || b.a > hi) ? a.rgb : b.rgb;
    } else
#endif
    {
        // gentle, contrast limited sharpening on everything that is not an edge
        vec3 blur = (n.rgb + s.rgb + e.rgb + w.rgb) * 0.25;
        c += (m.rgb - blur) * SHARPENING * (1.0 - sat(range * 4.0));
    }
    outColor = vec4(sat3(c), 1.0);
}
#endif
