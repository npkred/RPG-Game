"""The Smugglers' Grotto, room 2: the hoard (an optional grapple dungeon).

Past the sea gate a landing looks out over a flooded cavern. A post on the
landing reaches a post on the west islet; from there the hook reaches the
hoard island, where two tough corsairs guard the smugglers' long chain.
With it the grapple reaches half as far again (12 tiles), far enough to
reach the strongbox on the east islet, which no shorter hook can.
"""

FILE = "src/world/dungeons/smugglers_grotto_02_hoard_top.tscn"
NODE = "SmugglersGrotto02HoardTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
CAVE = "res://src/world/dungeons/smugglers_grotto_01_cave_top.tscn"

MAP = """
RRRRRRRRRRRRRRRRRRRRRRRRRR
RRRR~~~~Qq...qQ~~~~~~RRRRR
RRR~~~~~.......~~~~~~~~~RR
RR~~~~~~.......~~~~~~~~~RR
R~~~~~~~.......~~~~~~~~~~R
R~~~~~~~~~~~~~~~~~~~~~~~~R
R~....~~~~~~~~~~~~~~~~~~~R
R~....w~~~~~~~~~~~~~~~~~~R
R~....~~~~~~~~~~~~~~~~~~~R
R~q...~~~~~~~~~~~~~~~..d~R
R~~~~~~~~~~~~~~~~~~~~...~R
R~~~~~~~~~~~~~~~~~~~~...~R
R~~~~~~~~~~~~~~~~~~~~~~~~R
R~~~~~~~~~~~~~~~~~~~~~~~~R
R~~::::::::::~~~~~~~~~~~~R
RR~::::::::::~~~~~~~~~~~RR
RRRQq:::::::Q~~~~~~~~~RRRR
RRRRRRR::RRRRRRRRRRRRRRRRR
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "THE HOARD",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.05, 0.06, 0.1, 1)"),
        "music": room.res("res://assets/audio/music/cave_theme.ogg"),
        "ambience": 1,
    }
    room.entry("South", 7.5, 15.5)
    room.exit("ToCave", 7, 17, 2, 1, CAVE, "North")
    n = room.name_value
    post = OBJ + "grapple_post.tscn"
    for name, x, y in [("LandingPost", 7, 14), ("WestPost", 4, 7), ("HoardPost", 11, 4)]:
        room.add(post, name, x, y)
    # Only the long chain reaches the strongbox post, from the hoard island.
    room.add(post, "StrongboxPost", 22, 10, long_chain=True)
    room.add(OBJ + "hint_sign.tscn", "Sign", 10, 15,
             message="THE HOARD. LONG-CHAIN HOOKS ONLY\nPAST THIS POINT! (SIGNED: THE BOSUN)")
    room.add("res://src/entities/pickups/quest_item.tscn", "LongChain", 11, 2,
             item_flag=n("long_chain"),
             picture=room.res("res://assets/sprites/items/long_chain.png"),
             message="THE LONG CHAIN! THE GRAPPLE NOW\nREACHES HALF AS FAR AGAIN.")
    room.add(OBJ + "chest.tscn", "StrongboxChest", 22, 9, chest_id=n("grotto_strongbox"),
             item_id=n("coins"), amount=200)
    room.add(OBJ + "chest.tscn", "HoardChest", 9, 2, chest_id=n("grotto_hoard"),
             item_id=n("coins"), amount=50)
    for i, (x, y) in enumerate([(9, 3), (13, 3)]):
        room.add(FOE + "corsair.tscn", "Corsair%d" % (i + 1), x, y, always_elite=True)
    room.add(FOE + "corsair_gunner.tscn", "Gunner", 3, 8)
