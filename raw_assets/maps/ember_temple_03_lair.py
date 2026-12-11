"""The Ember Temple, room 3: Cinderhulk's lair (docs/STORY.md, Ember Isle).

The heart of the temple, where the Ember Sun Shard fell. Cinderhulk, a giant
of basalt with lava for blood, sleeps here on one knee. Its fist sends rings
of fire waves rolling over the floor: the four pillars stop them. The door
shuts behind the hero until it is beaten (src/world/room.gd).
"""

FILE = "src/world/dungeons/ember_temple_03_lair_top.tscn"
NODE = "EmberTemple03LairTop"
HALL = "res://src/world/dungeons/ember_temple_01_hall_top.tscn"

MAP = """
EEEEEEEEEEeeEEEEEEEEEE
ELLeeeeeeeeeeeeeeeeLLE
ELLeeeeeeeeeeeeeeeeLLE
EeeeeeeeeeeeeeeeeeeeeE
Eeeee2eeeeeeeeee2eeeeE
EeeeeeeeeeeeeeeeeeeeeE
EeeeeeeeeeeeeeeeeeeeeE
EeeeeeeeeeeeeeeeeeeeeE
EeeeeeeeeeeeeeeeeeeeeE
EeeeeeeeeeeeeeeeeeeeeE
EeeeeeeeeeeeeeeeeeeeeE
Eeeee2eeeeeeeeee2eeeeE
EeeeeeeeeeeeeeeeeeeeeE
ELLeeeeeeeeeeeeeeeeLLE
ELLeeeeeeeeeeeeeeeeLLE
EEEEEEEEEEEEEEEEEEEEEE
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "EMBER TEMPLE",
        "background_color": room.raw("Color(0.1, 0.04, 0.06, 1)"),
        "music": room.res("res://assets/audio/music/boss_theme.ogg"),
        "ambience": 1,
    }
    room.entry("North", 10.5, 1.5)
    room.exit("ToHall", 10, 0, 2, 1, HALL, "South")
    room.add("res://src/entities/bosses/cinderhulk.tscn", "Cinderhulk", 10.5, 8)
