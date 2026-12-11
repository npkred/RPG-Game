"""The Tide Temple, room 3: King Pincer's lair (docs/STORY.md, Coral Isle).

The heart of the temple, where the Tide Sun Shard fell. King Pincer, a giant
crowned crab, guards it. Its shell turns every blade, but it charges
blindly: the four pillars are there to crash it into. The door shuts behind
the hero until it is beaten (src/world/room.gd).
"""

FILE = "src/world/dungeons/tide_temple_03_lair_top.tscn"
NODE = "TideTemple03LairTop"
HALL = "res://src/world/dungeons/tide_temple_01_hall_top.tscn"

MAP = """
TTTTTTTTTTttTTTTTTTTTT
TcwttttttttttttttttwwT
TwwttttttttttttttttwwT
TttttttttttttttttttttT
Tttt1tttttttttttt1tttT
TttttttttttttttttttttT
TttttttttttttttttttttT
TttttttttttttttttttttT
TttttttttttttttttttttT
TttttttttttttttttttttT
TttttttttttttttttttttT
Tttt1tttttttttttt1tttT
TttttttttttttttttttttT
TwwttttttttttttttttwwT
TwwttttttttttttttttwcT
TTTTTTTTTTTTTTTTTTTTTT
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "TIDE TEMPLE",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.04, 0.08, 0.14, 1)"),
        "music": room.res("res://assets/audio/music/boss_theme.ogg"),
        "ambience": 1,
    }
    room.entry("North", 10.5, 1.5)
    room.exit("ToHall", 10, 0, 2, 1, HALL, "South")
    room.add("res://src/entities/bosses/king_pincer.tscn", "KingPincer", 10.5, 8)
