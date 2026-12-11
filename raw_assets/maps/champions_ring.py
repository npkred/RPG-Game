"""The Champion's Ring: the Champion's Trial, after the end of the story.

Once the storm is broken (storm_broken), the sea round the Starfall Isles is
calm enough for a boat from the south beach of Sunhaven to row out to an old
ring of rock south-west of town. Inside it, a band of old stone tiles
runs round a floor of white sand and a shallow pool, with four pillars that
King Pincer's echo can crash into. Harbor guards once proved themselves here: the great gong at the north
end starts the Champion's Trial, five echoes of the bosses of the isles one
after another (src/entities/objects/champion_gong.gd). The ring is as large
as the Eye of the Storm, so every echo has the room it fought in.
"""

FILE = "src/world/overworld/champions_ring_top.tscn"
NODE = "ChampionsRingTop"
OBJ = "res://src/entities/objects/"
TOWN = "res://src/world/overworld/sunhaven_top.tscn"

MAP = """
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~RRRRRRRRRRRRRR~~~~~~~~
~~~~~RRR..s...........RRR~~~~~
~~~~R....tttttttttttt....R~~~~
~~RR...ttttt''''''ttttt...RR~~
~~R..t1t''''''''''''''t1t..R~~
~R..ttt'''''wwwwww'''''ttt..R~
~R..tt'''''wwwwwwww'''''tt..R~
~R..tt'''''wwwwwwww'''''tt..R~
~R..ttt'''''wwwwww'''''ttt..R~
~~R..t1t''''''''''''''t1t..R~~
~~RR...ttttt''''''ttttt...RR~~
~~~~R....tttttttttttt....R~~~~
~~~~~RRR...u......S...RRR~~~~~
~~~~~~~~RRRRR....RRRRR~~~~~~~~
~~~~~~~~~~wwww||wwww~~~~~~~~~~
~~~~~~~~~~~~~a||~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "THE CHAMPION'S RING",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.11, 0.3, 0.55, 1)"),
        "music": room.res("res://assets/audio/music/shrine_theme.ogg"),
        "outdoors": True,
    }
    room.entry("Boat", 14.5, 16)
    n = room.name_value
    room.add(OBJ + "row_boat.tscn", "BoatHome", 0, 0, position=(520, 528),
             picture=room.res("res://assets/sprites/objects/row_boat.png"),
             target_room=TOWN, target_entry=n("Ring"))
    room.add(OBJ + "champion_gong.tscn", "Gong", 14.5, 2)
    room.add(OBJ + "hint_sign.tscn", "Sign", 11, 2,
             message="THE CHAMPION'S RING. STRIKE THE GONG, AND\n"
             "THE BEASTS OF THE ISLES RISE TO FACE YOU.")
