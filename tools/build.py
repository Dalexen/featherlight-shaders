#!/usr/bin/env python3
"""Builds every shader pack: core/ + packs/<name>.json -> dist/<Name>.zip

    python3 tools/build.py [--jar path/to/minecraft-client.jar]

With a client jar, every block name is checked against that Minecraft version.
"""
import argparse, json, re, shutil, sys, zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
ROOT = None   # shaders folder of the pack being built
WORLDS = {"world0": "OVERWORLD", "world-1": "NETHER", "world1": "END"}

S, U, T = "gbuffers_solid", "gbuffers_unlit", "gbuffers_translucent"
PROGRAMS = {
    "gbuffers_terrain": (S, "G_TERRAIN"), "gbuffers_block": (S, ""),
    "gbuffers_entities": (S, "G_ENTITIES"), "gbuffers_item": (S, ""),
    "gbuffers_hand": (S, "G_HAND"), "gbuffers_particles": (S, "G_PARTICLES"),
    "gbuffers_textured_lit": (S, "G_PARTICLES"),
    "gbuffers_basic": (U, "U_COLOR_ONLY"), "gbuffers_line": (U, "U_COLOR_ONLY"),
    "gbuffers_textured": (U, ""), "gbuffers_beaconbeam": (U, "U_EMISSIVE"),
    "gbuffers_spidereyes": (U, "U_EMISSIVE"), "gbuffers_lightning": (U, "U_COLOR_ONLY U_EMISSIVE"),
    "gbuffers_armor_glint": (U, "U_OVERLAY U_GLINT"), "gbuffers_damagedblock": (U, "U_OVERLAY U_CRUMBLING"),
    "gbuffers_water": (T, "T_TERRAIN"), "gbuffers_hand_water": (T, ""),
    "gbuffers_entities_translucent": (T, "G_ENTITIES"), "gbuffers_block_translucent": (T, ""),
    "gbuffers_particles_translucent": (T, "T_FLAT_NORMAL"), "gbuffers_weather": (T, "T_FLAT_NORMAL T_WEATHER"),
    "gbuffers_skybasic": ("gbuffers_sky", ""), "gbuffers_skytextured": ("gbuffers_sky", "SKY_TEXTURED"),
    "shadow": ("shadow", ""), "deferred": ("deferred", ""), "deferred1": ("deferred1", ""),
    "composite": ("composite", ""), "composite1": ("composite1", ""), "composite2": ("composite2", ""),
    "final": ("final", ""),
}
OVERWORLD_ONLY = {"shadow", "composite"}


def programs():
    for world, dim in WORLDS.items():
        out = ROOT / world
        shutil.rmtree(out, ignore_errors=True)
        out.mkdir(parents=True)
        for name, (body, flags) in PROGRAMS.items():
            if name in OVERWORLD_ONLY and dim != "OVERWORLD":
                continue
            for ext, stage in (("vsh", "VSH"), ("fsh", "FSH")):
                defines = "".join(f"#define {d}\n" for d in [dim, stage, *flags.split()])
                (out / f"{name}.{ext}").write_text(f'#version 330 compatibility\n{defines}#include "/program/{body}.glsl"\n')


COLORS = "white orange magenta light_blue yellow lime pink gray light_gray cyan purple blue brown green red black".split()
WOODS = "oak spruce birch jungle acacia dark_oak mangrove cherry pale_oak poplar".split()
OX = ["", "exposed_", "weathered_", "oxidized_"]
copper = [w + o + b for w in ("", "waxed_") for o in OX for b in ("cut_copper", "chiseled_copper", "copper_grate")]
copper += ["copper_block", "waxed_copper_block"] + [w + o + "copper" for w in ("", "waxed_") for o in OX[1:]]
bulbs = [w + o + "copper_bulb:lit=true" for w in ("", "waxed_") for o in OX]


def shapes(names):
    return [n + s for n in names for s in ("", "_slab", "_stairs")]


BLOCKS = [
    (10001, "short plants, only the top sways", """short_grass fern dead_bush bush firefly_bush short_dry_grass tall_dry_grass
        dandelion golden_dandelion poppy blue_orchid allium azure_bluet red_tulip orange_tulip white_tulip pink_tulip oxeye_daisy
        cornflower lily_of_the_valley wither_rose torchflower open_eyeblossom closed_eyeblossom wheat carrots potatoes
        beetroots nether_sprouts crimson_roots warped_roots sweet_berry_bush red_shrub tall_grass:half=lower
        large_fern:half=lower sunflower:half=lower lilac:half=lower rose_bush:half=lower peony:half=lower
        pitcher_plant:half=lower""".split() + [w + "_sapling" for w in WOODS if w != "mangrove"]),
    (10002, "leaves and vines, gentle sway", [w + "_leaves" for w in WOODS if w != "poplar"] +
        "red_poplar_leaves orange_poplar_leaves yellow_poplar_leaves azalea_leaves flowering_azalea_leaves vine".split()),
    (10003, "upper half of tall plants", [p + ":half=upper" for p in
        "tall_grass large_fern sunflower lilac rose_bush peony pitcher_plant".split()]),
    (10004, "plants that stay still", """sugar_cane kelp kelp_plant seagrass tall_seagrass cave_vines cave_vines_plant
        weeping_vines weeping_vines_plant twisting_vines twisting_vines_plant pink_petals wildflowers leaf_litter
        hanging_roots pale_hanging_moss bamboo_sapling mangrove_propagule""".split()),
    (10010, "water", ["water"]),
    (10011, "glass and ice", ["glass", "glass_pane", "tinted_glass", "ice", "packed_ice", "blue_ice", "frosted_ice"] +
        [c + s for c in COLORS for s in ("_stained_glass", "_stained_glass_pane")]),
    (10020, "metals and gems", ["iron_block", "gold_block", "diamond_block", "emerald_block", "netherite_block",
        "lapis_block", "raw_gold_block", "iron_trapdoor", "iron_door", "heavy_core"] + copper),
    (10021, "polished stone", shapes(["polished_andesite", "polished_diorite", "polished_granite", "polished_deepslate",
        "polished_blackstone", "polished_tuff", "polished_cinnabar", "polished_sulfur", "smooth_quartz", "dark_prismarine"]) +
        ["quartz_block", "quartz_bricks", "quartz_pillar", "quartz_slab", "quartz_stairs", "chiseled_quartz_block",
         "smooth_stone", "obsidian", "coal_block", "polished_basalt"] + [c + "_glazed_terracotta" for c in COLORS]),
    (10030, "light sources", """glowstone sea_lantern shroomlight ochre_froglight verdant_froglight pearlescent_froglight
        torch wall_torch soul_torch soul_wall_torch copper_torch copper_wall_torch lantern soul_lantern copper_lantern
        jack_o_lantern end_rod fire soul_fire beacon magma_block nether_portal crying_obsidian
        redstone_torch:lit=true redstone_wall_torch:lit=true redstone_lamp:lit=true campfire:lit=true
        soul_campfire:lit=true""".split() + bulbs),
    (10032, "lava", ["lava", "lava_cauldron"]),
]


def blocks(jar):
    if jar:
        prefix = "assets/minecraft/blockstates/"
        known = {n[len(prefix):-5] for n in zipfile.ZipFile(jar).namelist() if n.startswith(prefix) and n.endswith(".json")}
        bad = [b for _, _, names in BLOCKS for b in names if b.split(":")[0] not in known]
        if bad:
            sys.exit("unknown blocks: " + " ".join(bad))
    lines = ["# Generated by tools/build.py"]
    for id_, why, names in BLOCKS:
        assert len(set(names)) == len(names), id_
        lines += ["", f"# {why}", f"block.{id_}={' '.join(names)}"]
    (ROOT / "block.properties").write_text("\n".join(lines) + "\n")


def literal(value):
    """[r, g, b] becomes a vec3, everything else is written as it is."""
    return f"vec3({', '.join(str(float(v)) for v in value)})" if isinstance(value, list) else str(value)


def set_option(src, name, value):
    if isinstance(value, bool):
        new, n = re.subn(rf"^(?://)?#define {name}[ ]*$", ("" if value else "//") + f"#define {name}", src, flags=re.M)
    else:
        pattern = rf"^#define {name} (?:vec3\(.*\)|\S+)(.*)$"
        found = re.search(pattern, src, re.M)
        choices = re.search(r"\[(.*)\]", found[1]) if found else None
        if choices and str(value) not in choices[1].split():
            sys.exit(f"{name}={value} is not one of its choices")
        new, n = re.subn(pattern, lambda m: f"#define {name} {literal(value)}{m[1]}", src, flags=re.M)
    if n != 1:
        sys.exit(f"unknown option {name}")
    return new


def build(pack, jar):
    global ROOT
    out = REPO / "dist" / pack["name"]
    shutil.rmtree(out, ignore_errors=True)
    shutil.copytree(REPO / "core/shaders", out / "shaders", ignore=shutil.ignore_patterns(".DS_Store"))
    ROOT = out / "shaders"
    programs()
    blocks(jar)
    for file, key in (("lib/settings.glsl", "options"), ("lib/look.glsl", "look")):
        src = (ROOT / file).read_text()
        for name, value in pack.get(key, {}).items():
            src = set_option(src, name, value)
        (ROOT / file).write_text(src)
    props = ROOT / "shaders.properties"
    props.write_text(props.read_text().replace("@PACK@", pack["name"]))
    shutil.copy(REPO / "LICENSE", out)
    (out / "README.txt").write_text(f"{pack['name']} - {pack['tagline']}\n\n{pack['about']}\n\nPut the zip in your shaderpacks folder (do not unzip it). Needs Iris for Minecraft 26.3.\nhttps://github.com/Dalexen/featherlight-shaders\n")
    archive = REPO / "dist" / f"{pack['name']}.zip"
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(out.rglob("*")):
            if f.is_file():
                z.write(f, f.relative_to(out))
    print(f"{archive.name:20} {archive.stat().st_size // 1024} KB")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--jar")
    jar = ap.parse_args().jar
    for f in sorted((REPO / "packs").glob("*.json")):
        build(json.loads(f.read_text()), jar)
