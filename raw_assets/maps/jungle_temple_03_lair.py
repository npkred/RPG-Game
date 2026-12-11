"""The Jungle Temple, room 3: Thornmaw's lair (docs/STORY.md, Verdant Isle).

The heart of the temple, where the Jungle Sun Shard fell. Thornmaw, a giant
snapjaw plant, has rooted itself here; its roots tunnel under the floor.
The door shuts behind the hero until it is beaten (src/world/room.gd).
"""

FILE = "src/world/dungeons/jungle_temple_03_lair_top.tscn"
NODE = "JungleTemple03LairTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
TEMPLE = "res://src/world/dungeons/"
HALL = TEMPLE + "jungle_temple_01_hall_top.tscn"
BOW_ROOM = TEMPLE + "jungle_temple_02_bow_top.tscn"
LAIR = TEMPLE + "jungle_temple_03_lair_top.tscn"

MAP = """
JJJJJJJJJJJJJJJJJJJJJJ
J0jjjjjjj0jj0jjjjjjj0J
JjjjjjjjjjjjjjjjjjjjjJ
Jjj0jjjjjjjjjjjjjj0jjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
Jjj0jjjjjjjjjjjjjj0jjJ
JjjjjjjjjjjjjjjjjjjjjJ
JjjjjjjjjjjjjjjjjjjjjJ
JJJJJJJJJJjjJJJJJJJJJJ
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "JUNGLE TEMPLE",
        "background_color": room.raw("Color(0.06, 0.09, 0.06, 1)"),
        "music": room.res("res://assets/audio/music/boss_theme.ogg"),
        "ambience": 2,
    }
    room.entry("South", 10.5, 13.5)
    room.exit("ToHall", 10, 15, 2, 1, HALL, "North")
    room.add("res://src/entities/bosses/thornmaw.tscn", "Thornmaw", 10.5, 6)
