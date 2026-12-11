"""Coral Isle: the island of white sand and reefs south of Hearth Isle (docs/STORY.md).

The boat from Sunhaven lands at a little pier on the north beach, where Old
Nerys, a hermit of the reef, keeps watch. South of the beach a warm lagoon
full of coral and jellyfish runs down to the Tide Temple, half sunk in the
reef: wade out to its door. A rock to the west has a cracked wall that a
bomb opens, with a chest in the grotto behind it; stepping stones in the
east lead to an islet with another chest. Bring Nerys a moonray (a reef fish
that bites at night once the Great Lighthouse shines) and Nerys gives Hydra a
piece of heart. The corsairs buried their hoard on the islet, under the X of
Captain Vex's chart: once Hydra has the chart, the dog can dig it up. Out in
the deep water north-east of the beach a sandbar holds a piece of heart: the
corsair grapple pulls the hero over from the post at the corner of the beach.
"""

FILE = "src/world/overworld/coral_isle_top.tscn"
NODE = "CoralIsleTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
NPC = "res://src/entities/npcs/villager.tscn"
TREE = OBJ + "forest_tree.tscn"
TOWN = "res://src/world/overworld/sunhaven_top.tscn"
HALL = "res://src/world/dungeons/tide_temple_01_hall_top.tscn"

MAP = """
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~a||~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~ww||ww~~~~~~~~~~~~~~~''''~~
~~~~~~~~~~~~~~wwwwwwwww||wwwwwwwww~~~~~~~~'s''~~
~~~ww~~~~~~~wwwwwwwwwww||wwwwwwwwwww~~~~~~~~~~~~
~~w''w~~~~ww''''''''''''''''''''''''ww~~~~~~~~~~
~~w''wwww''''s''''''''''''''''s''''''''~~~~~~~~~
~~~ww~~w''''''''''''S'''''o''''''''g''''w~~~~~~~
~~~~~RRRRRRRR'''g''''''''''''''''''''''''w~~~~~~
~~~~~R''''''R''''''''''''''''''W'''''s''''~~~~~~
~~~~~R''''''R'''''''''''''''''''''''''''*'w~~~~~
~~~~wR''''''R''''''''''''''''''''S'''''''www~~~~
~~~~wR''''''R'W'''d''''''''''''''''''''''wrw~~~~
~~~~wR''''''R'''''''''''''''g''''''''''g'www~~~~
~~~~wRRR''RRR'''''''''''''''''''''''d''''www~~~~
~~~~ww''''''wwwwwwwwwwwwwwwwwwwwwwww'''''www~~~~
~~~~wr''''''owwwwwvwwwwwwwwwwwvwwwww''S''www~~~~
~~~~ww''''''wwcckwwwwwwwwwwwwwwwwwww'''''w~~~~~~
~~~~ww''s'''wwwwwwwwwwwwwwwwwwccwwww'''''w~''''~
~~~~ww''''''wwwvwwwwcwwwwwvwwwwwkwww'''''nn'S''~
~~~~ww''''g'vwwwwwwwwwwwwwwwwwwwwwvw'''''w~''''~
~~~~ww''''''wwwwwcwwwwvwwwwwwwwwwwwwwwwwww~''''~
~~~~ww''''''wcwwwwwwwwwwwwwwcwwwwcwwwwwwww~~~~~~
~~~~~ww''''wwwwwwwwkwwwwwvwwwkwwwwwwwwwwwww~~~~~
~~~~~~w''''wwwwwwwwwwwwwwwwwwwwwwwwwwwwwww~~~~~~
~~~~~~wwwwwwwwwwwTTT1tttttt1TTTwwwwwwwwwww~~~~~~
~~~~~~~wwwwwwwwwwTTTttttttttTTTwwwwwwwrww~~~~~~~
~~~~~~~~~rwwwwwwwTTTTTTttTTTTTTwwwwwwww~~~~~~~~~
~~~~~~~~~~wwwwwwwTTTTTTttTTTTTTwwwwwww~~~~~~~~~~
~~~~~~~~~~~~wwwwwTTTTTTttTTTTTTwwwww~~~~~~~~~~~~
~~~~~~~~~~~~~~wwwTTTTTTttTTTTTTwww~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~TTTTTTttTTTTTT~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~TTTTTTttTTTTTT~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~TTTTTTttTTTTTT~~~~~~~~~~~~~~~~~
"""

# Palms on the sand (tile positions of the trunks).
PALMS = [(11, 7), (17, 6), (33, 6), (38, 8), (15, 13), (32, 13), (8, 19), (38, 18), (45, 21)]


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "CORAL ISLE",
        "water_kind": "reef",
        "background_color": room.raw("Color(0.18, 0.56, 0.85, 1)"),
        "music": room.res("res://assets/audio/music/fields_theme.ogg"),
        "outdoors": True,
        "birds": 4,
    }
    room.entry("Boat", 23.5, 2)
    room.entry("Temple", 23.5, 31)
    room.entry("Waystone", 28, 9)
    room.exit("ToTemple", 23, 33, 2, 1, HALL, "North")
    palm = room.res("res://assets/sprites/objects/island_palm.png")
    palm_2 = room.res("res://assets/sprites/objects/island_palm_2.png")
    for i, (x, y) in enumerate(PALMS):
        room.add(TREE, "Palm%d" % (i + 1), x, y, picture=palm if i % 2 == 0 else palm_2)
    _finds(room)
    _creatures(room)


def _finds(room):
    n = room.name_value
    room.add(OBJ + "row_boat.tscn", "BoatHome", 0, 0, position=(808, 96),
             picture=room.res("res://assets/sprites/objects/row_boat.png"),
             target_room=TOWN, target_entry=n("Pier2"))
    room.add(OBJ + "waystone.tscn", "Waystone", 27, 8, stone_id=n("coral_isle"))
    room.add(OBJ + "hint_sign.tscn", "Sign", 21, 6,
             message="CORAL ISLE. THE TIDE TEMPLE SLEEPS IN\nTHE REEF TO THE SOUTH. WADE OUT!")
    room.add(NPC, "OldNerys", 0, 0, position=(592, 272), speaker_name="OLD NERYS",
             picture=room.res("res://assets/sprites/npcs/elder.png"),
             dialogue_file="res://data/dialogue/old_nerys.json", sets_flag=n("nerys_met"),
             gift_if=n("caught_moonray"), gift_item=n("heart_piece"), gift_id=n("nerys_piece"))
    # The grotto in the west rock, behind a wall that only a bomb breaks.
    room.add(OBJ + "cracked_wall.tscn", "GrottoWall", 0, 0, position=(288, 480),
             wall_id=n("coral_grotto_wall"),
             picture=room.res("res://assets/sprites/objects/cracked_cliff.png"),
             rubble_color=room.raw("Color(0.75, 0.77, 0.84, 1)"))
    room.add(OBJ + "chest.tscn", "GrottoChest", 8, 10, chest_id=n("coral_grotto"),
             item_id=n("lucky_charm"))
    room.add(OBJ + "chest.tscn", "IsletChest", 45, 19, chest_id=n("coral_islet"),
             item_id=n("golden_hook"))
    room.add(OBJ + "dig_spot.tscn", "DigSpot", 38, 15, pickup_id=n("dug_coral"), amount=20)
    # The corsairs' hoard on the islet, under the X of Captain Vex's chart:
    # the dog smells it only once Hydra has the chart.
    room.add(OBJ + "dig_spot.tscn", "HoardSpot", 44, 20, pickup_id=n("dug_hoard"),
             item_id=n("scout_eye"), amount=1, coins=150, needs=n("vex_chart"),
             message="THE CORSAIRS' HOARD! 150 COINS, AND\nA SCOUT'S SPYGLASS: YOUR MAP NOW\n"
             "MARKS WHERE PIECES OF HEART AND\nSECRETS STILL HIDE.")
    # The sandbar off the north-west tip, through the shallows.
    room.add("res://src/entities/pickups/heart_piece.tscn", "HeartPiece", 3, 5,
             pickup_id=n("coral_piece"))
    # A second sandbar, out in the deep water north-east of the beach: only
    # the corsair grapple reaches it, from the post at the corner of the beach.
    room.add(OBJ + "grapple_post.tscn", "BeachPost", 38, 6)
    room.add(OBJ + "grapple_post.tscn", "SandbarPost", 42, 3)
    room.add("res://src/entities/pickups/heart_piece.tscn", "SandbarPiece", 44, 2,
             pickup_id=n("sandbar_piece"))


def _creatures(room):
    for i, (x, y) in enumerate([(15, 10), (30, 11), (9, 17), (38, 12)]):
        room.add(FOE + "sand_crab.tscn", "Crab%d" % (i + 1), x, y)
    for i, (x, y) in enumerate([(16, 19), (24, 18), (31, 21), (20, 22)]):
        room.add(FOE + "jellyfish.tscn", "Jelly%d" % (i + 1), x, y)
    room.add(FOE + "shellback.tscn", "Shellback", 25, 12)
    for i, (x, y) in enumerate([(14, 6), (35, 10)]):
        room.add(FOE + "gull.tscn", "Gull%d" % (i + 1), x, y)
