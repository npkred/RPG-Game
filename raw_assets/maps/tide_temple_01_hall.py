"""The Tide Temple, room 1: the hall (docs/STORY.md, Coral Isle).

The door from the reef opens into a hall of blue stone round a deep pool.
Its south door, down to King Pincer's lair, is shut by a gate of temple
magic that waits for a stone block to sink into the rune socket deeper in.
The way deeper is a cracked wall in the east: the chest in the west alcove
holds the bombs that break it.
"""

FILE = "src/world/dungeons/tide_temple_01_hall_top.tscn"
NODE = "TideTemple01HallTop"
CORAL = "res://src/world/overworld/coral_isle_top.tscn"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
TEMPLE = "res://src/world/dungeons/"
DEEP = TEMPLE + "tide_temple_02_deep_top.tscn"
LAIR = TEMPLE + "tide_temple_03_lair_top.tscn"

MAP = """
TTTTTTTTTTTTttTTTTTTTTTTTT
TttttttttttttttttttttttttT
TttttttttttttttttttttttttT
Ttt1tttttttttttttttttt1ttT
TttttttttttttttttttttttttT
TttttttttttttttttttttttttT
TTTTTtttwcwwwwwwkwtttttttT
Ttttttttww~~~~~~wwtttttttT
Ttttttttww~~~~~~wvtttttttt
Ttttttttvw~~~~~~wwtttttttt
Ttttttttww~~~~~~wwtttttttT
TTTTTtttwkwwwwwwcwtttttttT
TttttttttttttttttttttttttT
TttttttttttttttttttttttttT
Ttt1tttttttttttttttttt1ttT
TttttttttttttttttttttttttT
TttttttttttttttttttttttttT
TTTTTTTTTTTTttTTTTTTTTTTTT
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "TIDE TEMPLE",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.04, 0.08, 0.14, 1)"),
        "music": room.res("res://assets/audio/music/cave_theme.ogg"),
        "ambience": 1,
    }
    room.entry("North", 12.5, 1.5)
    room.entry("East", 23.5, 8.5)
    room.entry("South", 12.5, 15.5)
    room.exit("ToIsle", 12, 0, 2, 1, CORAL, "Temple")
    room.exit("ToDeep", 25, 8, 1, 2, DEEP, "West")
    room.exit("ToLair", 12, 17, 2, 1, LAIR, "North")
    n = room.name_value
    room.add(OBJ + "chest.tscn", "BombChest", 2, 8, chest_id=n("tide_bombs"),
             item_id=n("bombs"), amount=6)
    # A wall's position is the bottom middle of its picture.
    room.add(OBJ + "cracked_wall.tscn", "EastWall", 0, 0, position=(816, 320),
             wall_id=n("tide_hall_wall"),
             picture=room.res("res://assets/sprites/objects/cracked_tide_wall.png"),
             rubble_color=room.raw("Color(0.35, 0.7, 0.95, 1)"))
    room.add(OBJ + "energy_gate.tscn", "Gate", 0, 0, position=(416, 576),
             gate_id=n("tide_gate"), opened_by=room.raw('Array[StringName]([&"tide_socket"])'),
             label="TIDE GATE", size=(64, 32),
             hint="A WALL OF OLD MAGIC. DEEPER IN, A\nSTONE BLOCK MUST SINK INTO ITS SOCKET.")
    room.add(OBJ + "hint_sign.tscn", "Sign", 10, 2,
             message="THE TIDE TEMPLE. ITS OLD WALLS ARE\nCRACKED. A BOMB WOULD OPEN THEM.")
    room.add(FOE + "sand_crab.tscn", "Crab1", 6, 3)
    room.add(FOE + "sand_crab.tscn", "Crab2", 19, 13)
    room.add(FOE + "shellback.tscn", "Shellback", 19, 4)
    room.add(FOE + "jellyfish.tscn", "Jelly", 13, 13)
