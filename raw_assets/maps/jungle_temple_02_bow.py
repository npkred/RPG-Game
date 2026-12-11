"""The Jungle Temple, room 2: the bow chamber (docs/STORY.md, Verdant Isle).

A stone block waits to be pushed onto the rune socket in the floor; once it
drops in, the gate of the nook in the north-east opens, and the chest there
holds the hunter's bow. Burrowing vines grow through the cracks.
"""

FILE = "src/world/dungeons/jungle_temple_02_bow_top.tscn"
NODE = "JungleTemple02BowTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
TEMPLE = "res://src/world/dungeons/"
HALL = TEMPLE + "jungle_temple_01_hall_top.tscn"
BOW_ROOM = TEMPLE + "jungle_temple_02_bow_top.tscn"
LAIR = TEMPLE + "jungle_temple_03_lair_top.tscn"

MAP = """
JJJJJJJJJJJJJJJJJJJJ
JjjjjjjjjjjjjJjjjjjJ
Jjj0jjjjjjjjjJjjjjjJ
JjjjjjjjjjjjjJjjjjjJ
JjjjjjjjjjjjjJJjjJJJ
jjjjjjjjjjjjjjjjjjjJ
jjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjJ
Jjjjj^^^^^^^jjjjjjjJ
Jjj0jjjjjj0jjjjjj0jJ
JjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjJ
JJJJJJJJJJJJJJJJJJJJ
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "JUNGLE TEMPLE",
        "background_color": room.raw("Color(0.06, 0.09, 0.06, 1)"),
        "music": room.res("res://assets/audio/music/shrine_theme.ogg"),
        "ambience": 2,
    }
    room.entry("West", 1.5, 5.5)
    room.exit("ToHall", 0, 5, 1, 2, HALL, "East")
    n = room.name_value
    room.add(OBJ + "push_block.tscn", "Block", 5, 7, block_id=n("jungle_block"))
    # A socket's position is the top middle of its tile.
    room.add(OBJ + "block_socket.tscn", "Socket", 0, 0, position=(304, 224),
             socket_id=n("jungle_socket"))
    room.add(OBJ + "energy_gate.tscn", "Gate", 0, 0, position=(512, 160),
             gate_id=n("jungle_nook_gate"),
             opened_by=room.raw('Array[StringName]([&"jungle_socket"])'),
             label="RUNE GATE", size=(64, 32),
             hint="THE RUNE GATE IS SHUT. THE SOCKET IN\nTHE FLOOR WANTS SOMETHING HEAVY.")
    room.add(OBJ + "chest.tscn", "BowChest", 16, 2, chest_id=n("jungle_bow_chest"),
             item_id=n("bow"))
    room.add(FOE + "burrowing_vine.tscn", "Vine1", 6, 3)
    room.add(FOE + "burrowing_vine.tscn", "Vine2", 9, 11)
