"""The Ember Temple, room 2: the forge (docs/STORY.md, Ember Isle).

Three thin streams of lava run across the old forge. Each is a tile wide,
so a dash crosses it (a dashing hero is not hurt). The wind boots wait in a
chest at the far end: from then on the dash is ready sooner and goes
further, far enough to cross the hall's wide moat. A cracked wall in the
north-east corner hides a small alcove with coins; a bomb opens it.
"""

FILE = "src/world/dungeons/ember_temple_02_forge_top.tscn"
NODE = "EmberTemple02ForgeTop"
ISLE = "res://src/world/overworld/ember_isle_top.tscn"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
TEMPLE = "res://src/world/dungeons/"
HALL = TEMPLE + "ember_temple_01_hall_top.tscn"
FORGE = TEMPLE + "ember_temple_02_forge_top.tscn"
LAIR = TEMPLE + "ember_temple_03_lair_top.tscn"

MAP = """
EEEEEEEEEEEEEEEEEEEEEEEE
EeeeeeLeeeeLeeeeLeEeeeeE
EeeeeeLeeeeLeeeeLeEeeeeE
Eee2eeLeeeeLeeeeLeeeeeeE
EeeeeeLee2eLeeeeLeeEEEEE
EeeeeeLeeeeLeeeeLeeeeeeE
EeeeeeLeeeeLe^eeLeeeeeeE
eeeeeeLe^eeLee^eLeeeeeeE
eeeeeeLee^eLeeeeLeeeeeeE
EeeeeeLeeeeLeeeeLeeeeeeE
EeeeeeLeeeeLeeeeLeeeeeeE
EeeeeeLeeeeLee2eLeeeeeeE
Eee2eeLeeeeLeeeeLeee2eeE
EeeeeeLeeeeLeeeeLeeeeeeE
EeeeeeLeeeeLeeeeLeeeeeeE
EEEEEEEEEEEEEEEEEEEEEEEE
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "EMBER TEMPLE",
        "background_color": room.raw("Color(0.1, 0.04, 0.06, 1)"),
        "music": room.res("res://assets/audio/music/mine_theme.ogg"),
        "ambience": 1,
    }
    room.entry("West", 1.5, 7.5)
    room.exit("ToHall", 0, 7, 1, 2, HALL, "East")
    n = room.name_value
    room.add(OBJ + "chest.tscn", "BootsChest", 20, 8, chest_id=n("ember_boots_chest"),
             item_id=n("wind_boots"))
    room.add(OBJ + "cracked_wall.tscn", "AlcoveWall", 0, 0, position=(592, 128),
             wall_id=n("ember_alcove_wall"),
             picture=room.res("res://assets/sprites/objects/cracked_ember_wall.png"),
             rubble_color=room.raw("Color(0.75, 0.3, 0.25, 1)"))
    room.add("res://src/entities/pickups/heart_piece.tscn", "HeartPiece", 21, 2,
             pickup_id=n("forge_piece"))
    room.add(OBJ + "hint_sign.tscn", "Sign", 2, 5,
             message="LAVA BURNS ANY FOOT THAT TOUCHES IT.\nA DASH CARRIES YOU OVER A THIN STREAM.")
    room.add(FOE + "ember_slime.tscn", "Slime1", 9, 10)
    room.add(FOE + "ember_slime.tscn", "Slime2", 14, 4)
    room.add(FOE + "cinder_bat.tscn", "Bat1", 13, 12)
    room.add(FOE + "cinder_bat.tscn", "Bat2", 19, 10)
