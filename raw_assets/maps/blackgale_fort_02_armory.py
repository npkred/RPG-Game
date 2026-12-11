"""Blackgale Fort, room 2: the armory (docs/STORY.md, chapter 6).

A long gallery where cannons along the north wall fire down across the
floor: dodge from crate to crate, or bat a cannonball back with the sword to
wreck its cannon. A chest at the far end holds the hunter's quiver, another
the key to the cell in the south-east, where the corsairs keep Bosun Wren of
Captain Corwin's old crew. Freed, Wren hands over the corsairs' grapple
(which pulls the hero over water to mooring posts) and the captain's key,
which opens the keep. A cracked wall in the north-east hides the corsairs'
stash.
"""

FILE = "src/world/dungeons/blackgale_fort_02_armory_top.tscn"
NODE = "BlackgaleFort02ArmoryTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
NPC = "res://src/entities/npcs/villager.tscn"
YARD = "res://src/world/dungeons/blackgale_fort_01_yard_top.tscn"

MAP = """
FFFFFFFFFFFFFFFFFFFFFFFF
FfffffffffffffffffFffffF
FffffffffffQqffffffffffF
FffffffffffffffffffffffF
FfffffffffffffffffFffffF
FffffQqffffffQffffFFFFFF
FffffQfffffffQqffffffffF
fffffffffffffffffffffffF
fffffffffffffffffffffffF
FffffffffffffffffffffffF
FffffffffQffffffFFffFFFF
FffffffffQqfffffFffffffF
FfqQffffffffffffFffffffF
FffffffffffffffqFffffffF
FfffffffffffffffFffffffF
FFFFFFFFFFFFFFFFFFFFFFFF
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "THE ARMORY",
        "background_color": room.raw("Color(0.08, 0.09, 0.15, 1)"),
        "music": room.res("res://assets/audio/music/mothership_theme.ogg"),
    }
    room.entry("West", 1.5, 7.5)
    room.exit("ToYard", 0, 7, 1, 2, YARD, "East")
    n = room.name_value
    cannon = OBJ + "cannon.tscn"
    for i, (x, delay) in enumerate([(3, 0.0), (8, 0.8), (15, 1.6)]):
        room.add(cannon, "Cannon%d" % (i + 1), x, 1, aim=room.raw("Vector2(0, 1)"),
                 delay=delay, interval=2.4)
    room.add(OBJ + "chest.tscn", "QuiverChest", 21, 8, chest_id=n("fort_quiver"),
             item_id=n("quiver"))
    room.add(OBJ + "chest.tscn", "KeyChest", 21, 6, chest_id=n("fort_cell_key"),
             item_id=n("key"))
    room.add(OBJ + "locked_gate.tscn", "CellGate", 0, 0, position=(608, 352),
             gate_id=n("fort_cell_gate"),
             locked_message="A LOCKED CELL. SOMEBODY IS INSIDE!\nIT NEEDS A KEY.")
    room.add(NPC, "BosunWren", 0, 0, position=(608, 376), speaker_name="BOSUN WREN",
             picture=room.res("res://assets/sprites/npcs/bosun.png"),
             dialogue_file="res://data/dialogue/bosun_wren.json",
             gift_if=n("fort_cell_gate"), gift_item=n("grapple"),
             gift_id=n("wren_gift"), talk_reach=72.0)
    room.add(OBJ + "cracked_wall.tscn", "StashWall", 0, 0, position=(592, 128),
             wall_id=n("fort_stash_wall"),
             picture=room.res("res://assets/sprites/objects/cracked_fort_wall.png"),
             rubble_color=room.raw("Color(0.62, 0.66, 0.8, 1)"))
    room.add(OBJ + "chest.tscn", "StashChest", 21, 3, chest_id=n("fort_stash"),
             item_id=n("coins"), amount=100)
    room.add(OBJ + "hint_sign.tscn", "Sign", 2, 9,
             message="CANNONS! A SWORD CAN BAT A CANNONBALL\nBACK INTO THE CANNON THAT FIRED IT.")
    for i, (x, y) in enumerate([(11, 8), (17, 7)]):
        room.add(FOE + "corsair.tscn", "Corsair%d" % (i + 1), x, y)
    room.add(FOE + "corsair_gunner.tscn", "Gunner", 7, 13)
