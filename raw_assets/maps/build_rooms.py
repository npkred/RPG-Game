"""Builds the room scenes of the Starfall Isles from the room plans in this
folder (one .py file per room, see sunhaven.py for an example).

    python3 raw_assets/maps/build_rooms.py            (every room)
    python3 raw_assets/maps/build_rooms.py sunhaven   (one room)

A room plan holds a map drawn with letters (one letter per 32 x 32 tile,
see LEGEND below) and a function build(room) that adds what stands in the
room: entry points, exits, people, creatures, chests and so on. The builder
turns the map into tiles of assets/tilesets/overworld/islands_top.tres:
  - a ground letter picks one of that ground's four tiles, so a field does
    not repeat (the same tile for the same spot every time);
  - a thing (a bush, a rock, a barrel...) is put on the ground most of its
    neighbours show (a bush among sand gets sand under it).
Then it writes the whole .tscn. It writes the scene again from the plan
each time, so a change made to a built room in the Godot editor is lost
when the builder runs on that room again: change the plan instead, or stop
building that room.
"""

import base64
import importlib.util
import json
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
TILE = 32

# One letter per tile. A ground's name picks one of its tiles; a thing's
# name is put on the ground around it; any other name is that exact tile
# of island_tiles.json. A space is no tile at all (the edge of the room).
LEGEND = {
    ",": "grass",
    ";": "jungle",
    ".": "sand",
    "'": "white",
    ":": "dirt",
    "=": "path",
    "b": "basalt",
    "w": "water",
    "~": "deep",
    "L": "lava",
    "_": "planks",
    "|": "planks_v",
    "H": "bridge",
    "I": "bridge_v",
    "j": "jungle_floor",
    "t": "tide_floor",
    "e": "ember_floor",
    "f": "fort_floor",
    "C": "cliff",
    "R": "rock",
    "B": "basalt_wall",
    "J": "jungle_wall",
    "T": "tide_wall",
    "E": "ember_wall",
    "F": "fort_wall",
    "#": "thicket",
    "h": "hedge",
    "P": "palisade",
    "*": "bush",
    "%": "berry_bush",
    '"': "tall_grass",
    "+": "flowers",
    "x": "blue_flowers",
    "o": "rock",
    "O": "dark_rock",
    "@": "ember_rock",
    "s": "shells",
    "S": "starfish",
    "d": "driftwood",
    "g": "dune_grass",
    "p": "fan_palm",
    "c": "coral",
    "k": "warm_coral",
    "v": "seaweed",
    "l": "lily",
    "r": "sea_rock",
    "y": "reeds",
    "n": "stepping_stone",
    "q": "barrel",
    "Q": "crate",
    "-": "fence",
    "!": "fence_post",
    "m": "mushrooms",
    "z": "fern",
    "X": "stone_head",
    "V": "vent",
    "u": "bones",
    "0": "jungle_pillar",
    "1": "tide_pillar",
    "2": "ember_pillar",
    "3": "fort_pillar",
    "^": "spikes",
    "a": "bollard",
    "i": "rope",
    "W": "tide_pool",
}
# The tiles of a ground used most (the plain one) to least.
VARIANT_WEIGHTS = (10, 4, 4, 2)


class Raw(str):
    """Text written into the scene as it is (ExtResource(...), Color(...))."""


def value(v):
    if isinstance(v, Raw):
        return str(v)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, tuple):
        return "Vector2(%s, %s)" % (_num(v[0]), _num(v[1]))
    if isinstance(v, list):
        return "PackedStringArray(%s)" % ", ".join(value(s) for s in v)
    return '"%s"' % str(v).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def _num(x):
    return str(int(x)) if float(x).is_integer() else repr(float(x))


def name_value(v):
    """A StringName: &"text"."""
    return Raw('&"%s"' % v)


class Room:
    """What a room plan's build(room) adds things to."""

    def __init__(self, plan_name, tiles):
        self.plan = plan_name
        self.tiles = tiles
        self.ext = []
        self.subs = []
        self.nodes = []
        self.entries = []
        self.exits = []
        self.props = {}
        self.node_name = ""
        self.cells = {}
        self.res("res://src/world/room.gd", "Script")
        self.res("res://assets/tilesets/overworld/islands_top.tres", "TileSet")
        self.res("res://src/world/room_exit.gd", "Script")

    # --- The plan's tools ---------------------------------------------------

    def res(self, path, kind=None):
        """A file the room uses: returns ExtResource("id") for a property."""
        for e in self.ext:
            if e["path"] == path:
                return Raw('ExtResource("%s")' % e["id"])
        if kind is None:
            kind = {".tscn": "PackedScene", ".gd": "Script", ".png": "Texture2D",
                    ".ogg": "AudioStream", ".tres": "Resource"}[os.path.splitext(path)[1]]
        stem = os.path.splitext(os.path.basename(path))[0]
        rid = "%d_%s" % (len(self.ext) + 1, stem)
        self.ext.append({"path": path, "type": kind, "id": rid})
        return Raw('ExtResource("%s")' % rid)

    @staticmethod
    def name_value(text):
        """A StringName for a property, such as &"tamsin_met"."""
        return name_value(text)

    @staticmethod
    def raw(text):
        """Text put in the scene as it is, such as Color(1, 0.5, 0, 1)."""
        return Raw(text)

    @staticmethod
    def at(tx, ty):
        """The middle of the tile at column tx, row ty, in pixels."""
        return (tx * TILE + TILE / 2, ty * TILE + TILE / 2)

    def entry(self, name, tx, ty):
        self.entries.append((name, self.at(tx, ty)))

    def exit(self, name, tx, ty, w, h, target, target_entry):
        """An exit covering w x h tiles from column tx, row ty, to the entry
        target_entry of the room target (res:// path)."""
        pos = (tx * TILE + w * TILE / 2, ty * TILE + h * TILE / 2)
        sub = "RectangleShape2D_%s" % name
        self.subs.append((sub, "RectangleShape2D", {"size": (w * TILE, h * TILE)}))
        self.exits.append((name, pos, sub, target, target_entry))

    def add(self, scene, name, tx, ty, parent="Actors", **props):
        """An instance of scene (res:// path) at the middle of tile (tx, ty)."""
        self.nodes.append({"name": name, "parent": parent, "instance": self.res(scene),
                           "props": dict({"position": self.at(tx, ty)}, **props)})

    def node(self, name, kind, parent=".", **props):
        """A plain node of a built-in kind (Sprite2D, Node...)."""
        self.nodes.append({"name": name, "parent": parent, "type": kind, "props": props})

    def map(self, text, legend=None):
        rows = text.strip("\n").split("\n")
        if len(set(len(r) for r in rows)) > 1:
            print("%s: the rows of the map are not all as long" % self.plan)
        keys = dict(LEGEND, **(legend or {}))
        names = {}
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch == " ":
                    continue
                if ch not in keys:
                    raise SystemExit("%s: no tile for %r at column %d, row %d" % (
                        self.plan, ch, x, y))
                names[(x, y)] = keys[ch]
        for (x, y), name in names.items():
            self.cells[(x, y)] = self._tile_for(name, x, y, names)

    # --- Turning names into tiles -------------------------------------------

    def _tile_for(self, name, x, y, names):
        tiles = self.tiles["tiles"]
        if name in self.tiles["grounds"]:
            return tiles["%s_%d" % (name, self._variant(x, y))]["cell"]
        if name in tiles:
            return tiles[name]["cell"]
        options = [n[len(name) + 1:] for n in tiles if n.startswith(name + "_")]
        if not options:
            raise SystemExit("%s: no tile called %s" % (self.plan, name))
        counts = {}
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                n = names.get((x + dx, y + dy))
                if n in options:
                    counts[n] = counts.get(n, 0) + (2 if dx == 0 or dy == 0 else 1)
                elif n == "planks_v" and "planks" in options:
                    counts["planks"] = counts.get("planks", 0) + 1
        ground = max(counts, key=counts.get) if counts else options[0]
        return tiles["%s_%s" % (name, ground)]["cell"]

    @staticmethod
    def _variant(x, y):
        roll = (x * 73856093 ^ y * 19349663) % sum(VARIANT_WEIGHTS)
        for i, w in enumerate(VARIANT_WEIGHTS):
            if roll < w:
                return i
            roll -= w
        return 0

    # --- Writing the scene --------------------------------------------------

    def tile_data(self):
        out = bytearray(struct.pack("<H", 0))
        for (x, y), (c, r) in sorted(self.cells.items(), key=lambda k: (k[0][1], k[0][0])):
            out += struct.pack("<hhHHHH", x, y, 0, c, r, 0)
        return base64.b64encode(bytes(out)).decode()

    def scene(self):
        lines = ["[gd_scene format=4]", ""]
        for e in self.ext:
            lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (e["type"], e["path"],
                                                                         e["id"]))
        lines.append("")
        for sub, kind, props in self.subs:
            lines.append('[sub_resource type="%s" id="%s"]' % (kind, sub))
            for k, v in props.items():
                lines.append("%s = %s" % (k, value(v)))
            lines.append("")
        lines.append('[node name="%s" type="Node2D"]' % self.node_name)
        lines.append('script = ExtResource("1_room")')
        for k, v in self.props.items():
            lines.append("%s = %s" % (k, value(v)))
        lines += ["", '[node name="Tiles" type="TileMapLayer" parent="."]',
                  'tile_map_data = PackedByteArray("%s")' % self.tile_data(),
                  'tile_set = ExtResource("2_islands_top")', ""]
        for n in self.nodes:
            if n["parent"] == ".":
                lines += self._node(n)
        lines += ['[node name="Entries" type="Node2D" parent="."]', ""]
        for name, pos in self.entries:
            lines += ['[node name="%s" type="Marker2D" parent="Entries"]' % name,
                      "position = %s" % value(pos), ""]
        lines += ['[node name="Exits" type="Node2D" parent="."]', ""]
        for name, pos, sub, target, target_entry in self.exits:
            lines += ['[node name="%s" type="Area2D" parent="Exits"]' % name,
                      "position = %s" % value(pos),
                      "collision_layer = 64", "collision_mask = 2",
                      'script = ExtResource("3_room_exit")',
                      'target_room = "%s"' % target,
                      'target_entry = &"%s"' % target_entry, "",
                      '[node name="CollisionShape2D" type="CollisionShape2D" parent="Exits/%s"]'
                      % name, 'shape = SubResource("%s")' % sub, ""]
        lines += ['[node name="Actors" type="Node2D" parent="."]', "y_sort_enabled = true", ""]
        for n in self.nodes:
            if n["parent"] != ".":
                lines += self._node(n)
        return "\n".join(lines).rstrip("\n") + "\n"

    @staticmethod
    def _node(n):
        if "instance" in n:
            head = '[node name="%s" parent="%s" instance=%s]' % (n["name"], n["parent"],
                                                                  n["instance"])
        else:
            head = '[node name="%s" type="%s" parent="%s"]' % (n["name"], n["type"], n["parent"])
        return [head] + ["%s = %s" % (k, value(v)) for k, v in n["props"].items()] + [""]


def build(plan_name, tiles):
    path = os.path.join(HERE, plan_name + ".py")
    spec = importlib.util.spec_from_file_location("plan_" + plan_name, path)
    plan = importlib.util.module_from_spec(spec)
    sys.modules["build_rooms"] = sys.modules[__name__]
    spec.loader.exec_module(plan)
    room = Room(plan_name, tiles)
    room.node_name = plan.NODE
    plan.build(room)
    out = os.path.join(ROOT, plan.FILE)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w") as f:
        f.write(room.scene())
    print("built", plan.FILE, "(%d tiles)" % len(room.cells))


def main():
    with open(os.path.join(HERE, "island_tiles.json")) as f:
        tiles = json.load(f)
    names = sys.argv[1:] or sorted(
        n[:-3] for n in os.listdir(HERE)
        if n.endswith(".py") and n != os.path.basename(__file__))
    for name in names:
        build(name, tiles)


if __name__ == "__main__":
    main()
