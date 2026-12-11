"""Draws the tiles of the Starfall Isles and writes the Godot tile set.

Run from anywhere:  python3 raw_assets/sprites/make_island_tiles.py
Needs Pillow. Writes:
  assets/tilesets/overworld/islands_top.png    the tiles, 12 across
  assets/tilesets/overworld/islands_edges.png  borders, wall faces, shadows
                                               and details laid over a room
                                               (src/world/tile_shading.gd)
  assets/tilesets/overworld/islands_top.tres   the TileSet: collision and
                                               what each tile is
  raw_assets/maps/island_tiles.json            each tile's name and place,
                                               for the room builder

The art is in island_grounds.py (grounds, floors, walls), island_objects.py
(things standing on the ground) and island_edges.py (the edge sheet), all
drawn with the colours of the shared palette. Each thing is drawn once and
put on every ground it can stand on, with a soft shadow under it.

What a tile is, in the tile set's custom data (room.gd and tile_shading.gd
read it): hazard (hurts), water (the hero wades), cuttable (the sword cuts
it), deep (deep water: blocked, deep-sea fish), terrain (the ground it
shows, for the borders), raised ("block" for a wall that gets a front face,
"ledge" for one whose picture shows its front). The tile set's metadata
tells tile_shading.gd where its pieces are in the edge sheet.

Running it again draws the same pictures (nothing random changes), so a
room built with these tiles keeps its look. A new tile goes at the end of
its list, so the tiles before it keep their place in the sheet.
"""

import json
import os

from PIL import Image

from island_art import T, oval_shadow
from island_edges import COLUMNS, DETAILS, LIT_COLUMN, edge_sheet
from island_grounds import GROUND_ART, GROUND_SHADOW, bridge, floor_art, hedge, palisade, planks, \
    thicket, wall_art
from island_objects import OBJECTS

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "tilesets", "overworld")
RES = "res://assets/tilesets/overworld/"
CATALOGUE = os.path.join(ROOT, "raw_assets", "maps", "island_tiles.json")

GROUNDS = ["grass", "jungle", "sand", "white", "dirt", "path", "basalt", "water", "deep", "lava"]
VARIANTS = 4
# From the lowest ground to the highest: a higher ground runs onto a lower
# one with a wavy border. Lava takes no part (nothing hides any of it).
HEIGHTS = ["deep", "water", "dirt", "sand", "white", "basalt", "path", "grass", "jungle"]
BORDERED = ["water", "dirt", "sand", "white", "basalt", "path", "grass", "jungle"]
DETAILED = ["grass", "jungle", "sand", "white", "dirt", "basalt"]
WALL_ORDER = ["cliff", "rock", "basalt_wall", "jungle_wall", "tide_wall", "ember_wall", "fort_wall"]
FLOORS = ["jungle_floor", "tide_floor", "ember_floor", "fort_floor"]
FULL = (-16, -16, 16, 16)


def tile(name, art, terrain="", water=False, deep=False, hazard=False, cut=False, raised="",
         box=None):
    return {"name": name, "art": art, "terrain": terrain, "water": water, "deep": deep,
            "hazard": hazard, "cut": cut, "raised": raised, "box": box}


def ground_picture(ground):
    if ground in GROUND_ART:
        return GROUND_ART[ground](0)
    if ground == "planks":
        return planks(False)
    return floor_art(ground, 0)


def all_tiles():
    tiles = []
    for g in GROUNDS:
        for v in range(VARIANTS):
            tiles.append(tile("%s_%d" % (g, v), GROUND_ART[g](v),
                              terrain=g if g in HEIGHTS else "",
                              water=g in ("water", "deep"), deep=g == "deep",
                              hazard=g == "lava", box=FULL if g == "deep" else None))
    tiles.append(tile("planks", planks(False)))
    tiles.append(tile("planks_v", planks(True)))
    tiles.append(tile("bridge", bridge(False)))
    tiles.append(tile("bridge_v", bridge(True)))
    for f in FLOORS:
        for v in range(2):
            tiles.append(tile("%s_%d" % (f, v), floor_art(f, v)))
    for w in WALL_ORDER:
        tiles.append(tile(w, wall_art(w), raised="block", box=FULL))
    tiles.append(tile("thicket", thicket(), raised="ledge", box=FULL))
    tiles.append(tile("hedge", hedge(), raised="ledge", box=(-16, -16, 16, 14)))
    tiles.append(tile("palisade", palisade(), raised="ledge", box=FULL))
    for name, art, grounds, box, cut, hurt, shade in OBJECTS:
        thing = art()
        for g in grounds:
            base = ground_picture(g)
            if shade is not None:
                base = oval_shadow(base, thing, GROUND_SHADOW[g], *shade)
            picture = base.copy()
            picture.alpha_composite(thing)
            wet = g in ("water", "deep") and name != "stepping_stone"
            if g == "deep":
                box = FULL
            tiles.append(tile("%s_%s" % (name, g), picture, terrain=g if g in HEIGHTS else "",
                              water=wet, deep=g == "deep", hazard=hurt, cut=cut, box=box))
    return tiles


def place(tiles):
    for i, t in enumerate(tiles):
        t["cell"] = (i % COLUMNS, i // COLUMNS)


def write_sheet(tiles):
    rows = (len(tiles) + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGBA", (COLUMNS * T, rows * T), (0, 0, 0, 0))
    for t in tiles:
        c, r = t["cell"]
        sheet.paste(t["art"], (c * T, r * T))
    sheet.save(os.path.join(OUT, "islands_top.png"))


def vec(cell):
    return "Vector2i(%d, %d)" % cell


def write_tres(tiles):
    by_name = {t["name"]: t for t in tiles}
    lines = [
        '[gd_resource type="TileSet" format=3]',
        "",
        '[ext_resource type="Texture2D" path="%sislands_top.png" id="1_tex"]' % RES,
        '[ext_resource type="Texture2D" path="%sislands_edges.png" id="2_edges"]' % RES,
        "",
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_islands"]',
        'texture = ExtResource("1_tex")',
        "texture_region_size = Vector2i(32, 32)",
    ]
    for t in tiles:
        key = "%d:%d/0" % t["cell"]
        lines.append("%s = 0" % key)
        if t["box"] is not None:
            left, top, right, bottom = t["box"]
            lines.append("%s/physics_layer_0/polygon_0/points = PackedVector2Array(%d, %d, %d, %d, "
                         "%d, %d, %d, %d)" % (key, left, top, right, top, right, bottom, left,
                                              bottom))
        for layer, field in ((0, "hazard"), (1, "water"), (2, "cut"), (3, "deep")):
            if t[field]:
                lines.append("%s/custom_data_%d = true" % (key, layer))
        if t["terrain"]:
            lines.append('%s/custom_data_4 = "%s"' % (key, t["terrain"]))
        if t["raised"]:
            lines.append('%s/custom_data_5 = "%s"' % (key, t["raised"]))
    faces = ", ".join("%s: %d" % (vec(by_name[w]["cell"]), i) for i, w in enumerate(WALL_ORDER))
    details = ", ".join("%s: %d" % (vec(by_name["%s_%d" % (g, v)]["cell"]), i)
                        for i, g in enumerate(DETAILED) for v in range(VARIANTS))
    plain = ", ".join('"%s": %s' % (g, vec(by_name["%s_0" % g]["cell"])) for g in GROUNDS)

    def names(items):
        return "PackedStringArray(%s)" % ", ".join('"%s"' % n for n in items)

    lines += [
        "",
        "[resource]",
        "tile_size = Vector2i(32, 32)",
        "physics_layer_0/collision_layer = 1",
        "physics_layer_0/collision_mask = 0",
    ]
    for i, (name, kind) in enumerate((("hazard", 1), ("water", 1), ("cuttable", 1), ("deep", 1),
                                      ("terrain", 4), ("raised", 4))):
        lines.append('custom_data_layer_%d/name = "%s"' % (i, name))
        lines.append("custom_data_layer_%d/type = %d" % (i, kind))
    lines += [
        'sources/0 = SubResource("TileSetAtlasSource_islands")',
        'metadata/edges = ExtResource("2_edges")',
        "metadata/heights = %s" % names(HEIGHTS),
        "metadata/bordered = %s" % names(BORDERED),
        "metadata/faces = {%s}" % faces,
        "metadata/lit_column = %d" % LIT_COLUMN,
        "metadata/details = {%s}" % details,
        "metadata/detail_count = %d" % DETAILS,
        "metadata/ground_tiles = {%s}" % plain,
        "",
    ]
    with open(os.path.join(OUT, "islands_top.tres"), "w") as f:
        f.write("\n".join(lines))


def write_catalogue(tiles):
    data = {
        "_help": "Every tile of islands_top.png by name: its column and row, and what it is. "
                 "Written by raw_assets/sprites/make_island_tiles.py; read by the room builder.",
        "grounds": GROUNDS,
        "variants": VARIANTS,
        "tiles": {t["name"]: {"cell": list(t["cell"]), "terrain": t["terrain"],
                              "solid": t["box"] is not None} for t in tiles},
    }
    os.makedirs(os.path.dirname(CATALOGUE), exist_ok=True)
    with open(CATALOGUE, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


def main():
    tiles = all_tiles()
    place(tiles)
    write_sheet(tiles)
    edge_sheet(BORDERED, WALL_ORDER, DETAILED).save(os.path.join(OUT, "islands_edges.png"))
    write_tres(tiles)
    write_catalogue(tiles)
    print("%d tiles: islands_top.png, islands_edges.png, islands_top.tres, island_tiles.json"
          % len(tiles))


if __name__ == "__main__":
    main()

