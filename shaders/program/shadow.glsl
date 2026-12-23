#include "/lib/common.glsl"
#include "/lib/shadow.glsl"
#ifdef VSH
out vec2 uv;
out float alpha;
in vec4 mc_Entity;
in vec4 mc_midTexCoord;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;
#include "/lib/waving.glsl"

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    alpha = 1.0;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    float id = floor(mc_Entity.x + 0.5);
    if (id >= 10001.0 && id <= 10003.0) {
        float skyLight = cleanLightmap((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy).y;
        vec3 scene = (shadowModelViewInverse * view).xyz;
        scene += waveOffset(scene + cameraPosition, id, gl_MultiTexCoord0.y < mc_midTexCoord.y, frameTimeCounter) * skyLight;
        view = shadowModelView * vec4(scene, 1.0);
    }
    vec4 clip = gl_ProjectionMatrix * view;
    clip.xy /= shadowDistortion(clip.xy);
    clip.z *= 0.2;
    gl_Position = clip;
}
#else
in vec2 uv;
in float alpha;
uniform sampler2D gtexture;
layout(location = 0) out vec4 outColor;
void main() {
    if (texture(gtexture, uv).a * alpha < 0.1) discard;
    outColor = vec4(1.0);
}
#endif
