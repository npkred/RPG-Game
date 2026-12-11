"""Palm Shore: the sunny beach east of Sunhaven, on Hearth Isle (docs/STORY.md).

A grassy headland along the north, a path down through a gap in the cliff,
the beach with palms and rock pools, Maren's fishing jetty and the sea.
"""

FILE = "src/world/overworld/palm_shore_top.tscn"
NODE = "PalmShoreTop"
TOWN = "res://src/world/overworld/village_top.tscn"
TREE = "res://src/entities/objects/forest_tree.tscn"
PALMS = [(7, 11), (12, 15), (17, 10), (26, 12), (30, 16), (2, 15), (34, 10), (24, 2), (9, 2),
         (33, 4)]

MAP = """
RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
R,,*,,,"",,,,+,,,,*,,,,,,"",,,,,,,*,,,RR
R,,,,,,,"",,,,,,,,,,,,o,,,,,,,,,,,,,,,,R
,,,,,*,,,,,,,,,+,,,,,,,,,,,*,,,"",,,,,,R
=====,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,R
=====,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,R
,,,==,,,,"",,,,,,*,,,,,,+,,,,,,,,,,,,*,R
,,,==,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,R
CCC==CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
..:::.g...g.....g.......g......g....gCCC
...::.................................wR
.....::......W..........s.......d....wwR
.....s.::.........d.............W...wwrR
..p.....::...........S..............wwwR
...........:::.........W.......s...wwcwR
....W.........::::::::.............wwwwR
..d......s..........::....S.......wwwwrR
...........................W.....wwwwwwR
www......s.............ss......wwwwwvwwR
wwwwww..............._wwwwwwwwwwwcwwwwwR
wwwcwwwww...........w_wwwwwwwwwwwwwwwwwR
~~~wwwwwwwww..wwwwwww_wwwwwwwwwkwwww~~~R
~~~~~~~wwwwwwwwwwwww___wwwwwwwwwww~~~~~R
~~r~~~~~~wwwwwwwwwww_a_wwwwwwww~~~~~~~~R
~~~~~~~~~~~~~wwwwwww___wwwwww~~~~~r~~~~R
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~R
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "PALM SHORE",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.18, 0.56, 0.85, 1)"),
        "music": room.res("res://assets/audio/music/beach_theme.ogg"),
        "outdoors": True,
        "birds": 5,
    }
    room.entry("Town", 3, 4)
    room.exit("ToTown", 0, 4, 1, 2, TOWN, "Beach")
    palm = room.res("res://assets/sprites/objects/island_palm.png")
    palm_2 = room.res("res://assets/sprites/objects/island_palm_2.png")
    for i, (x, y) in enumerate(PALMS):
        room.add(TREE, "Palm%d" % (i + 1), x, y, picture=palm if i % 2 else palm_2)
    room.add("res://src/entities/objects/hint_sign.tscn", "Sign", 6, 6,
             message="PALM SHORE. DOWN THE PATH TO THE\nBEACH, AND MAREN'S FISHING JETTY.")
