// ---------------------------------------------------------------- user options
#define SHADOWS
#define SOFT_SHADOWS
#define SHADOW_SAMPLES 6 //[3 4 6 8 12 16]
const int shadowMapResolution = 1024; //[512 1024 1536 2048 3072 4096]
const float shadowDistance = 96.0; //[48.0 64.0 80.0 96.0 128.0 160.0 192.0]

#define SSGI
#define SSGI_SAMPLES 6 //[3 4 6 8 12 16]
#define SSGI_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define AO_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.25 1.5]

#define REFLECTIONS
#define SSR_STEPS 16 //[8 12 16 24 32 48]
#define BLOCK_REFLECTIONS
#define RAIN_PUDDLES

#define VOLUMETRIC_LIGHT
#define VL_SAMPLES 6 //[4 6 8 12 16]
#define VL_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0]

#define CLOUDS
#define CLOUD_OCTAVES 4 //[2 3 4 5]
#define CAUSTICS
#define WATER_TEXTURE 0.75 //[0.0 0.25 0.5 0.75 1.0]
#define WAVING_PLANTS
#define WATER_WAVES 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0]

#define BLOOM
#define BLOOM_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0]
#define FXAA
#define SHARPENING 0.3 //[0.0 0.15 0.3 0.45 0.6]
#define VIGNETTE
#define EXPOSURE 1.0 //[0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.4 1.6]
#define SATURATION 1.08 //[0.6 0.7 0.8 0.9 1.0 1.08 1.15 1.25 1.35]
#define NIGHT_BRIGHTNESS 1.0 //[0.5 0.75 1.0 1.5 2.0 3.0]
#define BLOCKLIGHT_STRENGTH 1.0 //[0.5 0.75 1.0 1.25 1.5]

#define SURFACE_DETAIL
#define DETAIL_STRENGTH 1.0 //[0.25 0.5 0.75 1.0 1.5 2.0]
#define VOLUMETRIC_CLOUDS
#define CLOUD_STEPS 8 //[6 8 12 16 24]
#define CLOUD_COVER 0.5 //[0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9]
#define GROUND_MIST 0.15 //[0.0 0.15 0.3 0.5 0.75 1.0 1.5 2.0]
#define HAZE 1.0 //[0.25 0.5 1.0 1.5 2.0 3.0]
//#define AURORA
#define MILKY_WAY
//#define DEPTH_OF_FIELD
#define DOF_STRENGTH 1.0 //[0.5 1.0 1.5 2.0]
#define FILM_GRAIN 0.0 //[0.0 0.25 0.5 0.75 1.0]
#define HALATION 0.0 //[0.0 0.25 0.5 0.75 1.0]
#define TONEMAP 0 //[0 1]
#define CONTRAST 1.0 //[0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.3]

#include "/lib/look.glsl"

// ------------------------------------------------------------- engine settings
const float sunPathRotation = -30.0;
const float shadowDistanceRenderMul = 1.0;
const float ambientOcclusionLevel = 1.0;
const float eyeBrightnessHalflife = 6.0;
const float wetnessHalflife = 60.0;
const float drynessHalflife = 30.0;
const int noiseTextureResolution = 128;
// shadowtex1 = hardware compared (free 2x2 PCF), shadowtex0 = raw depth.
const bool shadowHardwareFiltering1 = true;
const bool shadowtex0Nearest = true;

/*
const int colortex0Format = R11F_G11F_B10F;
const int colortex1Format = RGBA16;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA8;
const int colortex4Format = RGBA16F;
const int colortex5Format = R11F_G11F_B10F;
*/
const vec4 colortex0ClearColor = vec4(0.0, 0.0, 0.0, 1.0);
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const bool colortex2Clear = false;
const bool colortex3Clear = false;
const bool colortex4Clear = false;
const bool colortex5Clear = false;

// ------------------------------------------------------------------- materials
#define MAT_DEFAULT  0
#define MAT_FOLIAGE  1
#define MAT_WATER    2
#define MAT_GLASS    3
#define MAT_METAL    4
#define MAT_POLISHED 5
#define MAT_EMISSIVE 6
#define MAT_LAVA     7
#define MAT_UNLIT    8
#define MAT_HAND     9
