# Featherlight

A shader pack for Minecraft Java **26.3** with [Iris](https://modrinth.com/mod/iris). It aims for a ray traced look on ordinary hardware: no RTX card needed.

![Sunset over a lake](docs/sunset.jpg)

| Indoors | Daylight | Night |
|---|---|---|
| ![](docs/inside.jpg) | ![](docs/lakeday.jpg) | ![](docs/night.jpg) |

*These pictures come from the pack's own test renderer, running the real shader code on the Medium preset with placeholder textures. They are not in-game screenshots.*

## What it does

- **Bounced light**: surfaces light each other, and lava or lamps colour what is around them
- **Contact hardening shadows**: sharp where they touch, soft further away
- **Ray marched reflections** on water, glass, ice, metal, polished stone and rain puddles
- **Water** with refraction, depth colour, waves and caustics
- **God rays, clouds, sunsets, stars**, and separate looks for the Nether and the End
- Bloom, film-like tone mapping and edge smoothing

**Your textures stay yours.** The pack contains no texture files and works with any normal resource pack. Blocks, items, mobs, water, sun and moon keep the game's own textures; only light and effects are added. The exceptions are the sky, stars and clouds, which are drawn by the shader.

It is not hardware ray tracing. Rays are traced through what is already on screen, so things outside the view cannot appear in reflections or bounce light.

## Install

1. Install Iris and Sodium for Minecraft 26.3.
2. Download `Featherlight-x.y.z.zip` from Releases. Do not unzip it.
3. In game: Options → Video Settings → Shader Packs → Open Shader Pack Folder, and drop the zip in.
4. Select Featherlight and press Apply.

If it does not load on Vulkan, set Graphics API to *Prefer OpenGL* and restart.

## Pick a preset

| Preset | For |
|---|---|
| Potato | Machines that barely run the game. No shadows, still has water reflections |
| Low | Old laptops and integrated graphics |
| **Medium** (default) | Most PCs |
| High / Ultra | Dedicated graphics cards |

Need more speed? Turn down, in this order: Sun Shadows, Bounced Light, God Rays.

## Why it is light

- Lighting runs once per visible pixel, however much geometry is behind it.
- Bounced light and god rays run at half resolution (a quarter of the pixels).
- Reflection rays are only fired where the surface visibly reflects.
- Bloom reads the GPU's mip chain instead of running a stack of blur passes.
- Effects you switch off are compiled out, and whole passes are skipped.

## Testing status

Every preset, and every on/off option by itself, compiles with Minecraft 26.3's own Vulkan shader compiler. Every preset also links on Apple's OpenGL 4.1 driver, for all three dimensions. Block names are checked against 26.3. **It has not been verified in game yet**, so please open an issue if something looks wrong, with your GPU and `latest.log`.

Not supported: Distant Horizons, PBR resource packs, OptiFine.

## Development

`python3 tools/generate.py [client.jar]` rewrites the per-dimension stubs and `block.properties`. `tools/package.sh 1.0.0` builds the zip. The shaders live in `shaders/program` and `shaders/lib`.

MIT licensed.
