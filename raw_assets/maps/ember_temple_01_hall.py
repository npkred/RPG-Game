"""The Ember Temple, room 1: the hall (docs/STORY.md, Ember Isle).

The door from the crater opens into a hall of red stone. In its middle the
temple's old fire still burns in a brazier; an arrow shot through it catches
fire (src/entities/projectiles/arrow.gd). Across a moat of lava two tiles
wide, two cold braziers stand on rocks in pools of lava: light both with
burning arrows and the gate to the lair opens. Only the longer dash of the
wind boots (found in the forge, east) crosses the moat to that gate.
"""

FILE = "src/world/dungeons/ember_temple_01_hall_top.tscn"
NODE = "EmberTemple01HallTop"
ISLE = "res://src/world/overworld/ember_isle_top.tscn"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
TEMPLE = "res://src/world/dungeons/"
HALL = TEMPLE + "ember_temple_01_hall_top.tscn"
FORGE = TEMPLE + "ember_temple_02_forge_top.tscn"
LAIR = TEMPLE + "ember_temple_03_lair_top.tscn"

MAP = """
EEEEEEEEEEEEeeEEEEEEEEEEEE
EeeeeeeeeeeeeeeeeeeeeeeeeE
Ee2eeeeeeeeeeeeeeeeeeee2eE
EeeeeeeeeeeeeeeeeeeeeeeeeE
Eeeeeeeeeeeeeeeeeeeeeeeeee
Eeeeeeeeeeeeeeeeeeeeeeeeee
EeeeeeeeeeeeeeeeeeeeeeeeeE
Ee2eeeeeeeeeeeeeeeeeeee2eE
EeeeeeeeeeeeeeeeeeeeeeeeeE
ELLLLLLLLLLLLLLLLLLLLLLLLE
ELLLLLLLLLLLLLLLLLLLLLLLLE
ELLLLLLeeeeeeeeeeeeLLLLLLE
ELLLLLLeeeeeeeeeeeeLLLLLLE
ELLLeLLee^eeeeee^eeLLeLLLE
ELLLLLLeeeeeeeeeeeeLLLLLLE
ELLLLLLee^eeeeee^eeLLLLLLE
ELLLLLLeeeeeeeeeeeeLLLLLLE
EEEEEEEEEEEEeeEEEEEEEEEEEE
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "EMBER TEMPLE",
        "background_color": room.raw("Color(0.1, 0.04, 0.06, 1)"),
        "music": room.res("res://assets/audio/music/mine_theme.ogg"),
        "ambience": 1,
    }
    room.entry("North", 12.5, 1.5)
    room.entry("East", 23.5, 4.5)
    room.entry("South", 12.5, 15.5)
    room.exit("ToIsle", 12, 0, 2, 1, ISLE, "Temple")
    room.exit("ToForge", 25, 4, 1, 2, FORGE, "West")
    room.exit("ToLair", 12, 17, 2, 1, LAIR, "North")
    n = room.name_value
    brazier = OBJ + "brazier.tscn"
    room.add(brazier, "EternalFlame", 0, 0, position=(416, 176), always_lit=True)
    room.add(brazier, "BrazierWest", 4, 13, brazier_id=n("ember_brazier_west"),
             cold_message="A COLD BRAZIER, OUT OF REACH. AN ARROW\nSHOT THROUGH A FLAME COULD LIGHT IT.")
    room.add(brazier, "BrazierEast", 21, 13, brazier_id=n("ember_brazier_east"),
             cold_message="A COLD BRAZIER, OUT OF REACH. AN ARROW\nSHOT THROUGH A FLAME COULD LIGHT IT.")
    room.add(OBJ + "energy_gate.tscn", "Gate", 0, 0, position=(416, 576),
             gate_id=n("ember_gate"),
             opened_by=room.raw('Array[StringName]([&"ember_brazier_west", &"ember_brazier_east"])'),
             label="FIRE GATE", size=(64, 32), color=room.raw("Color(1, 0.55, 0.2, 1)"),
             hint="A WALL OF OLD FIRE MAGIC. LIGHT THE\nTWO COLD BRAZIERS TO OPEN IT.")
    room.add(OBJ + "hint_sign.tscn", "Sign", 10, 2,
             message="THE EMBER TEMPLE. ITS OLD FIRE STILL\nBURNS: SHOOT AN ARROW THROUGH IT!")
    room.add(FOE + "cinder_bat.tscn", "Bat1", 6, 4)
    room.add(FOE + "cinder_bat.tscn", "Bat2", 19, 6)
    room.add(FOE + "ember_slime.tscn", "Slime", 12, 13)
