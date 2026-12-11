"""The Jungle Temple, room 1: the hall (docs/STORY.md, Verdant Isle).

The doorway from the jungle opens into a hall of old stone. Its north door,
to Thornmaw's lair, is shut by a gate of temple magic that two power
crystals feed: they stand in alcoves to the west and east, behind spikes,
where only an arrow can reach them. The bow lies in the chamber through the
east door.
"""

FILE = "src/world/dungeons/jungle_temple_01_hall_top.tscn"
NODE = "JungleTemple01HallTop"
JUNGLE = "res://src/world/overworld/verdant_isle_top.tscn"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
TEMPLE = "res://src/world/dungeons/"
HALL = TEMPLE + "jungle_temple_01_hall_top.tscn"
BOW_ROOM = TEMPLE + "jungle_temple_02_bow_top.tscn"
LAIR = TEMPLE + "jungle_temple_03_lair_top.tscn"

MAP = """
JJJJJJJJJJJJjjJJJJJJJJJJJJ
Jjjjjjjjjjj0jj0jjjjjjjjjjJ
JJJJJjjjjjjjjjjjjjjjjJJJJJ
Jjjjj^jjjjjjjjjjjjjj^jjjjJ
Jjjjj^jj0jjjjjjjj0jj^jjjjJ
Jjjjj^jjjjjjjjjjjjjj^jjjjJ
JJJJJjjjjjjjjjjjjjjjjJJJJJ
JjjjjjjjjjjjjjjjjjjjjjjjjJ
Jjjjjjjjjjjjjjjjjjjjjjjjjj
Jjjjjjjjj^^^jj^^^jjjjjjjjj
JjjjjjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjjjjjJ
Jjjjjjjj0jjjjjjjj0jjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjjjjjJ
Jj0jjjjjjjjjjjjjjjjjjjj0jJ
JjjjjjjjjjjjjjjjjjjjjjjjjJ
JJJJJJJJJJJJjjJJJJJJJJJJJJ
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "JUNGLE TEMPLE",
        "background_color": room.raw("Color(0.06, 0.09, 0.06, 1)"),
        "music": room.res("res://assets/audio/music/shrine_theme.ogg"),
        "ambience": 2,
    }
    room.entry("South", 12.5, 15.5)
    room.entry("East", 23.5, 8.5)
    room.entry("North", 12.5, 1.5)
    room.exit("ToJungle", 12, 17, 2, 1, JUNGLE, "Temple")
    room.exit("ToBowRoom", 25, 8, 1, 2, BOW_ROOM, "West")
    room.exit("ToLair", 12, 0, 2, 1, LAIR, "South")
    n = room.name_value
    room.add(OBJ + "crystal_barrier.tscn", "CrystalWest", 0, 0, position=(80, 160),
             barrier_id=n("jungle_crystal_west"))
    room.add(OBJ + "crystal_barrier.tscn", "CrystalEast", 0, 0, position=(752, 160),
             barrier_id=n("jungle_crystal_east"))
    room.add(OBJ + "energy_gate.tscn", "Gate", 0, 0, position=(416, 32),
             gate_id=n("jungle_gate"), opened_by=room.raw(
                 'Array[StringName]([&"jungle_crystal_west", &"jungle_crystal_east"])'),
             label="TEMPLE GATE", size=(64, 32),
             hint="A WALL OF OLD MAGIC. TWO CRYSTALS\nIN THE ALCOVES FEED IT.")
    room.add(OBJ + "hint_sign.tscn", "Sign", 10, 15,
             message="THE TEMPLE OF THE JUNGLE. ONLY THE\nARROW OF A HUNTER BREAKS ITS CRYSTALS.")
    room.add(FOE + "snapjaw.tscn", "Snapjaw1", 6, 11)
    room.add(FOE + "snapjaw.tscn", "Snapjaw2", 19, 11)
    room.add(FOE + "jungle_toad.tscn", "Toad1", 12, 6)
