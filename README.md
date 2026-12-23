# Featherlight shaders

Eight photoreal shader packs for Minecraft Java **26.3** with [Iris](https://modrinth.com/mod/iris), built from one shared core. No RTX card needed.

**[See and compare them on the website](https://featherlight.noahwilliams.cc)**

<table>
<tr><td width="50%"><img src="site/img/featherlight-inside.jpg" alt="Featherlight"><br><b>Featherlight</b>: the balanced one<br>Clean daylight, warm bounced light and clear reflections. The best place to start.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Featherlight.zip">Download</a></td><td width="50%"><img src="site/img/truelight-day.jpg" alt="Truelight"><br><b>Truelight</b>: like a photograph<br>Natural colour from a camera-style tone curve, towering clouds and stone you can almost feel. Nothing is pushed, so it reads as a photo.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Truelight.zip">Download</a></td></tr>
<tr><td width="50%"><img src="site/img/amberfall-sunset.jpg" alt="Amberfall"><br><b>Amberfall</b>: golden hour, all day<br>Low honeyed sun, long hazy distances and strong shafts of light through the trees. Sunsets take over the whole sky.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Amberfall.zip">Download</a></td><td width="50%"><img src="site/img/stillwater-day.jpg" alt="Stillwater"><br><b>Stillwater</b>: warm shallow seas<br>Glass-clear turquoise water, dancing caustics and a deep tropical sky. Made for beaches, reefs and boats.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Stillwater.zip">Download</a></td></tr>
<tr><td width="50%"><img src="site/img/mistwood-sunset.jpg" alt="Mistwood"><br><b>Mistwood</b>: quiet, cold mornings<br>Mist pools in the valleys under a pale sky, and forests fade into layers of grey and green. Calm, muted and a little lonely.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Mistwood.zip">Download</a></td><td width="50%"><img src="site/img/nightglass-night.jpg" alt="Nightglass"><br><b>Nightglass</b>: for the hours after dark<br>Bright moonlight, a sky full of stars, slow green auroras and lamps that truly glow. Nights you will not want to sleep through.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Nightglass.zip">Download</a></td></tr>
<tr><td width="50%"><img src="site/img/silverscreen-sunset.jpg" alt="Silverscreen"><br><b>Silverscreen</b>: shot on film<br>Teal shadows, warm highlights, fine grain, glowing highlights and a lens that focuses where you look. Every view is a frame from a movie.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Silverscreen.zip">Download</a></td><td width="50%"><img src="site/img/stormfront-day.jpg" alt="Stormfront"><br><b>Stormfront</b>: weather is coming<br>Heavy skies, cold steel light and hard contrast, with the sun breaking through in shafts. Mountains and oceans look enormous.<br><a href="https://github.com/Dalexen/featherlight-shaders/releases/latest/download/Stormfront.zip">Download</a></td></tr>
</table>

*These pictures come from a test renderer that runs the real shader code on the High preset with stand-in blocks. They are not in-game screenshots.*

## What every pack does

- **Bounced light**: surfaces light each other, and lava or lamps colour what is around them
- **Contact hardening shadows**: sharp where they touch, soft further away
- **Surface relief**: blocks catch the light as if their texture had depth
- **Ray marched reflections** on water, glass, ice, metal, polished stone and rain puddles
- **Water** with refraction, depth colour, waves and caustics
- **Thick clouds, god rays, valley mist, stars and the Milky Way**, and separate looks for the Nether and the End
- Optional aurora, depth of field, film grain and halation in any pack

**Your textures stay yours.** The packs contain no texture files and work with any normal resource pack. Only light and effects are added. The exceptions are the sky, stars and clouds, which are drawn by the shader.

It is not hardware ray tracing. Rays are traced through what is already on screen, so things outside the view cannot appear in reflections or bounce light.

## Install

1. Install Iris and Sodium for Minecraft 26.3.
2. Download a pack from the table above or from [Releases](https://github.com/Dalexen/featherlight-shaders/releases/latest). Do not unzip it.
3. In game: Options → Video Settings → Shader Packs → Open Shader Pack Folder, and drop the zip in.
4. Select the pack and press Apply.

If it does not load on Vulkan, set Graphics API to *Prefer OpenGL* and restart.

## Pick a preset

| Preset | For |
|---|---|
| Potato | Machines that barely run the game. No shadows, still has water reflections |
| Low | Old laptops and integrated graphics |
| **Medium** (default) | Most PCs |
| High / Ultra | Dedicated graphics cards |

Need more speed? Turn down, in this order: Sun Shadows, Bounced Light, Thick Clouds, God Rays.

## Testing status

For every pack, every preset and every on/off option by itself compiles with Minecraft 26.3's own Vulkan shader compiler, and every preset links on Apple's OpenGL 4.1 driver for all three dimensions. Block names are checked against 26.3. **The packs have not been verified in game yet**, so please open an issue if something looks wrong, with your GPU and `latest.log`.

Not supported: Distant Horizons, PBR resource packs, OptiFine.

## How the repo is organised

| Folder | What is in it |
|---|---|
| `core/shaders` | The shader code all packs share |
| `packs` | One small JSON file per pack: its settings and colours |
| `site` | The website |
| `tools` | `build.py`, which turns core + packs into zips |

`python3 tools/build.py` builds every pack into `dist`. To make your own, copy a file in `packs`, change the name and values, and build again. `python3 site/build.py` refreshes the website from the same files.

MIT licensed. Not an official Minecraft product. Not approved by or associated with Mojang or Microsoft.
