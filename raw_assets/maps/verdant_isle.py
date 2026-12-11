"""Verdant Isle: the jungle island west of Hearth Isle (docs/STORY.md).

The boat from Sunhaven lands at a little pier on the south beach. A path
winds north through the jungle, over a stream on an old rope bridge, to the
steps of the Jungle Temple, whose doorway leads into its hall. Snapjaw
plants, burrowing vines and jungle toads live along the way. A glade to
the west, behind a wall of bushes, hides a chest. In the south-east a piece
of heart lies buried, where only the hero's dog can smell it. Another lies
on an islet in the jungle pond in the south-west: the corsair grapple pulls
the hero over from the post on the east bank.
"""

FILE = "src/world/overworld/verdant_isle_top.tscn"
NODE = "VerdantIsleTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
NPC = "res://src/entities/npcs/villager.tscn"
TREE = OBJ + "forest_tree.tscn"
TOWN = "res://src/world/overworld/sunhaven_top.tscn"
HALL = "res://src/world/dungeons/jungle_temple_01_hall_top.tscn"

MAP = """
################################################
#;;;;;;;;;;;;;JJJJJJJJJjjJJJJJJJJJ;;;;;;;*;;;;;#
#;;z;;;;;m;;;;JJJJJJJJJjjJJJJJJJJJ;;;;z;;*;;;;;#
#;;;;;;;;;;;;;JJJJJJJjjjjjjJJJJJJJ;;;;;;;*m;;;;#
#;;;;"";;;;;;;JJJJJJJjjjjjjJJJJJJJ;;;;;;;*;;;;;#
#;;;;"";;;;;;;JJJJJJJjjjjjjJJJJJJJ;;;;"";******#
#;;;;;;;;;;;;;;jjjjj0jjjjjj0jjjjj;;;;;"";;;;;z;#
#;;m;;;;;;;;;;;jjXjjjjjjjjjjjjXjj;;;;;;;;;;;;;;#
#;;;;;;;;;;;;;;jjjjjjjj==jjjjjjjj;;;;;;;;;;;;;;#
#######**#;;;;;;;;;;;;;==;;;;;;;;;;;;;;;;;;;;;;#
#;;;;;;;;#;;;z;;;;;;;;;==;;;;;;;;;"";;;;;;;;;;;#
#;;+;;;;;#;;;;;;;;;;;;;==;;;;;;;;;"";;;;;;X;;;;#
#;;X;;;;;*;;;;;*;;;;;;;==;;;;;z;;;;;*;;;;;;;;;;#
##########;;;;;;;;;;;;;==;;;;;;;;;;;;;;;;;;;;;;#
~wwwwwwwwwwwwwwwwwwwwwwIIwwwwwwwwwwwwwwwywwwwww~
~wwwlwwwwwwwwwwwywwwwwwIIwwwwwwwwwlwwwwwwwywwww~
#;;;;;;;;;;;;;;;;;;;;;;==;;;;;;;;;;;;;;;;;;;;;;#
#;ww~~~~~ww;"";;;;;;;;;==;;;;;;;;;;;;;;;;;;;;;;#
#;w~~~~~~~w;"";;;;;;;;;==;;;;;;;;;;;m;;;;;;;;;;#
#;w~~..~~~w;;;;;;;;;;;;==;;;;;;;;;;;;;;;;;"";;;#
#;w~~..~~~w;;;;;;;X;;;;==;;;;;;;;;;;;;;;;;"";;;#
#;w~~~~~~~w;;;;;;;;;;;;==;;;;;;;;z;;;;;;;;;;;;;#
#;ww~~~~~wwm;;;;;;;;;;;==;;;;;*;;;;;;;;;;;;;;;;#
#;;wwwwwww;;;;;;;;;;;;;==;;;;;;;;;;;;;;;;;;;;;;#
#,,,,,,,,,,,,,,,,,,,,,,==,,,,,,,,,,,,,,,,,,,,,,#
#..g.....s.......g.....==.......g.......s....g.#
#.......S..........d...==...........S..........#
#......................==...s..................#
~wwwwwwwwwwwwwwwwwwwwww||wwwwwwwwwwwwwwwwwwwwww~
~~~~wwwwwwwwwwwwwwwwwww||wwwwwwwwwwwwwwwwww~~~~~
~~~~~~~~~wwwwwwwwwwwwwa||wwwwwwwwwwwwwww~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
"""

# Broad jungle trees and palms (tile positions of the trunks).
TREES = [(4, 2), (10, 3), (3, 7), (11, 7), (36, 2), (42, 4), (38, 8), (45, 7), (13, 11),
         (30, 11), (38, 12), (44, 11), (16, 17), (29, 17), (40, 17), (35, 21), (44, 21),
         (19, 22)]
PALMS = [(3, 26), (13, 25), (33, 25), (44, 26)]


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "VERDANT ISLE",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.18, 0.56, 0.85, 1)"),
        "music": room.res("res://assets/audio/music/woods_theme.ogg"),
        "ambience": 6,
        "outdoors": True,
        "birds": 6,
    }
    room.entry("Boat", 23.5, 29)
    room.entry("Temple", 23.5, 5.5)
    room.entry("Waystone", 27, 25)
    room.exit("ToTemple", 23, 1, 2, 1, HALL, "South")
    jungle = room.res("res://assets/sprites/objects/jungle_tree.png")
    palm = room.res("res://assets/sprites/objects/island_palm.png")
    for i, (x, y) in enumerate(TREES):
        room.add(TREE, "Tree%d" % (i + 1), x, y, picture=jungle)
    for i, (x, y) in enumerate(PALMS):
        room.add(TREE, "Palm%d" % (i + 1), x, y, picture=palm)
    _finds(room)
    _creatures(room)


def _finds(room):
    n = room.name_value
    room.add(OBJ + "row_boat.tscn", "BoatHome", 0, 0, position=(808, 960),
             picture=room.res("res://assets/sprites/objects/row_boat.png"),
             target_room=TOWN, target_entry=n("Pier1"))
    room.add(OBJ + "waystone.tscn", "Waystone", 26, 24, stone_id=n("verdant_isle"))
    room.add(OBJ + "hint_sign.tscn", "Sign", 21, 25,
             message="VERDANT ISLE. THE OLD PATH RUNS NORTH\nTO THE JUNGLE TEMPLE.")
    # The glade behind the bushes in the north-west.
    room.add(OBJ + "chest.tscn", "GladeChest", 4, 11, chest_id=n("verdant_glade"),
             item_id=n("bow_upgrade"))
    # The grove behind the bushes in the north-east.
    room.add(OBJ + "chest.tscn", "Chest", 44, 2, chest_id=n("verdant_coins"),
             item_id=n("coins"), amount=25)
    room.add("res://src/entities/pickups/heart_piece.tscn", "HeartPiece", 45, 3,
             pickup_id=n("verdant_piece"))
    # The dog's best find: a piece of heart, buried long ago.
    room.add(OBJ + "dig_spot.tscn", "DigSpot", 40, 26, pickup_id=n("dug_verdant"),
             item_id=n("heart_piece"), amount=1)
    # The jungle pond in the south-west: an islet in deep water, reached
    # with the corsair grapple from the post on the east bank.
    room.add(OBJ + "grapple_post.tscn", "BankPost", 12, 20)
    room.add(OBJ + "grapple_post.tscn", "PondPost", 5, 19)
    room.add("res://src/entities/pickups/heart_piece.tscn", "PondPiece", 6, 20,
             pickup_id=n("pond_piece"))


def _creatures(room):
    for i, (x, y) in enumerate([(17, 19), (33, 18), (8, 10), (40, 10)]):
        room.add(FOE + "snapjaw.tscn", "Snapjaw%d" % (i + 1), x, y)
    for i, (x, y) in enumerate([(27, 21), (12, 6), (35, 5)]):
        room.add(FOE + "burrowing_vine.tscn", "Vine%d" % (i + 1), x, y)
    for i, (x, y) in enumerate([(14, 22), (37, 20), (28, 11)]):
        room.add(FOE + "jungle_toad.tscn", "Toad%d" % (i + 1), x, y)
    room.add(FOE + "shade_panther.tscn", "ShadePanther", 20, 12)
