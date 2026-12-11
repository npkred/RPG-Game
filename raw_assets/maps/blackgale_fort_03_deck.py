"""Blackgale Fort, room 3: the top of the keep (docs/STORY.md, chapter 6).

The roof of the keep, open to the storm, where Captain Vex waits: a wide
square of stone with four pillars and a few barrels, the rain lashing down.
See src/entities/bosses/captain_vex.gd for how Vex fights.
"""

FILE = "src/world/dungeons/blackgale_fort_03_deck_top.tscn"
NODE = "BlackgaleFort03DeckTop"
YARD = "res://src/world/dungeons/blackgale_fort_01_yard_top.tscn"

MAP = """
FFFFFFFFFFFFFFFFFFFFFF
FqqffffffffffffffffQqF
FQfffffffffffffffffffF
FffffffffffffffffffffF
Fffff3ffffffffff3ffffF
FffffffffffffffffffffF
FffffffffffffffffffffF
FffffffffffffffffffffF
FffffffffffffffffffffF
FffffffffffffffffffffF
FffffffffffffffffffffF
Fffff3ffffffffff3ffffF
FffffffffffffffffffffF
FfffffffffffffffffffQF
FqffffffffffffffffffqF
FFFFFFFFFFffFFFFFFFFFF
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "THE KEEP",
        "background_color": room.raw("Color(0.08, 0.09, 0.15, 1)"),
        "music": room.res("res://assets/audio/music/boss_theme.ogg"),
        "outdoors": True,
        "stormy": True,
    }
    room.entry("South", 10.5, 13.5)
    room.exit("ToYard", 10, 15, 2, 1, YARD, "North")
    room.add("res://src/entities/bosses/captain_vex.tscn", "CaptainVex", 10.5, 5)
