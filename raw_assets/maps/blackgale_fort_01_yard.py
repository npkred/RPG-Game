"""Blackgale Fort, room 1: the yard (docs/STORY.md, chapter 6).

Through the gate of the fort lies a yard of grey stone, its corners piled
with crates and barrels. Cannons by the west wall fire across it, and
corsairs and gunners hold it. The keep, north, is shut by an iron gate whose
lock only the captain's key fits; the door in the east leads to the armory.
"""

FILE = "src/world/dungeons/blackgale_fort_01_yard_top.tscn"
NODE = "BlackgaleFort01YardTop"
ROCK = "res://src/world/overworld/blackgale_rock_top.tscn"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
FORT = "res://src/world/dungeons/"
ARMORY = FORT + "blackgale_fort_02_armory_top.tscn"
DECK = FORT + "blackgale_fort_03_deck_top.tscn"

MAP = """
FFFFFFFFFFFFffFFFFFFFFFFFF
FFFFFFFFFFFFffFFFFFFFFFFFF
FfqffffffffffffffffffffqfF
FffffffffffffffffQQqfffffF
Fffff3ffffffffffffff3ffffF
FffffffffffffffffffffffffF
FffffffffffffffffffffffffF
FffffffffffffffffffffffffF
Ffffffffffffffffffffffffff
Ffffffffffffffffffffffffff
FffffffffffffffffffffffffF
FffffffffffffffffffffffffF
FffffffffffffffffffffffffF
Fffff3ffffffffffffff3ffffF
FffffffQQqfffffffffffffqfF
FfQfffffffffffffffffffQffF
FffffffffffffffffffffffffF
FFFFFFFFFFFFffFFFFFFFFFFFF
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "BLACKGALE FORT",
        "background_color": room.raw("Color(0.08, 0.09, 0.15, 1)"),
        "music": room.res("res://assets/audio/music/mothership_theme.ogg"),
    }
    room.entry("South", 12.5, 15.5)
    room.entry("North", 12.5, 2.5)
    room.entry("East", 23.5, 8.5)
    room.exit("ToRock", 12, 17, 2, 1, ROCK, "Fort")
    room.exit("ToDeck", 12, 0, 2, 1, DECK, "South")
    room.exit("ToArmory", 25, 8, 1, 2, ARMORY, "West")
    n = room.name_value
    room.add(OBJ + "locked_gate.tscn", "KeepGate", 0, 0, position=(416, 64),
             gate_id=n("fort_keep_gate"), opened_by=n("captains_key"),
             open_message="THE CAPTAIN'S KEY TURNS IN THE LOCK!",
             locked_message="THE KEEP GATE. ITS LOCK IS SHAPED LIKE\nA SKULL: ONLY THE CAPTAIN'S KEY FITS.")
    room.add(OBJ + "hint_sign.tscn", "Sign", 10, 15,
             message="THE KEEP IS LOCKED. THE CAPTAIN KEEPS\nTHE KEY. THE ARMORY IS EAST.")
    cannon = OBJ + "cannon.tscn"
    room.add(cannon, "CannonNorth", 1, 6, aim=room.raw("Vector2(1, 0)"), delay=0.0)
    room.add(cannon, "CannonSouth", 1, 11, aim=room.raw("Vector2(1, 0)"), delay=1.2)
    for i, (x, y) in enumerate([(9, 8), (16, 10)]):
        room.add(FOE + "corsair.tscn", "Corsair%d" % (i + 1), x, y)
    for i, (x, y) in enumerate([(18, 2), (8, 13)]):
        room.add(FOE + "corsair_gunner.tscn", "Gunner%d" % (i + 1), x, y)
