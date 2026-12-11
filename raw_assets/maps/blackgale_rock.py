"""Blackgale Rock: the corsairs' island, under a storm that never ends
(docs/STORY.md, chapter 6).

Once the Great Lighthouse shines again, the boat at the end of the fourth pier
in Sunhaven rows out here. It lands at a jetty on the south beach. A stone
road runs north to the gate of Blackgale Fort; cannons beside the road fire
across it. The corsairs camp behind a palisade in the west, and the cliff in
the east has a cracked wall with a cove behind it. North of the east beach a
cannon guards a sandspit, Gunners' Point, with a piece of heart at its tip.
Off the north-west shore lies the islet of an old wreck, with another piece
of heart: the corsair grapple (from Bosun Wren in the fort) pulls the hero
over from the post on the shore. Behind the islet a sea gate in the fort's
wall opens into the Smugglers' Grotto (smugglers_grotto_01_cave.py), an
optional cave crossed with the grapple. Corsairs and their gunners keep
watch. It always rains here (Stormy), until
the storm breaks at the end of the story. Once Captain Vex is beaten, a second
boat at the end of the jetty rows out to the Eye of the Storm
(eye_of_the_storm.py).
"""

FILE = "src/world/overworld/blackgale_rock_top.tscn"
NODE = "BlackgaleRockTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
NPC = "res://src/entities/npcs/villager.tscn"
TOWN = "res://src/world/overworld/sunhaven_top.tscn"
YARD = "res://src/world/dungeons/blackgale_fort_01_yard_top.tscn"
EYE = "res://src/world/overworld/eye_of_the_storm_top.tscn"
GROTTO = "res://src/world/dungeons/smugglers_grotto_01_cave_top.tscn"

MAP = """
~~~~~~~~~~~~FFFFFFFFFFFffFFFFFFFFFFF~~~~~~~~~~~~
~~~~~~~.....ffFFFFFFFFFffFFFFFFFFFFF~~w...w~~~~~
~~~~~~~d..q.ffFFFFFFFFFffFFFFFFFFFFF~~w...w~~~~~
~~~~~~~~~~~~FFFFFFFFFFFffFFFFFFFFFFF~~~~.~~~~~~~
~~~~~~~~~~~~FFFFFFFFFFFffFFFFFFFFFFF~~~~.~~~~~~~
~~~~~~~~~~~~FFFFFFFFFFFffFFFFFFFFFFF~~~~.~~~~~~~
~~~~wwwwwwRRFFFFFFFFFFFffFFFFFFFFFFFRRww.ww~~~~~
~~~ww:::::RRFFFFFFFFFFFffFFFFFFFFFFFRR::::www~~~
~~~w::::::RR:::::::::::==:::::::::::RR::::::w~~~
~~wwwo:::::::::::::::::==:::::,:::::::,:::,www~~
~~w:::::::::::::,:::o::==::::::::":::::::::::w~~
~~www::::::::::::::::::==:,:::::o:::::::::::ww~~
~~www::::::::::::::::::==::::::::::::::::::::w~~
~~w::::::,:::::,:::::::==:::,::::o::::::::::ww~~
~~wwPPPPPPPPPPPP::o::::==:::::::::RRRRRRRRRR:w~~
~~w:P::::::::::Po::::::==:::::::::RR::::::RRww~~
~~w:P:QQq::o:Q:P:::::::==:::::::::RR::::::RRw~~~
~~wwP:::::::::qP:::::::==:::::::::RR::::::RRww~~
~~~wP::::::::::P:::::::==::,::::::RR::::::RR:w~~
~~~~Pq:::,:::::::::::::==:::::::::RR::::::RR:w~~
~~wwP:,:::::,::::::::":==::::::,::RR:,::::RR:w~~
~~w:P::::::::::Po,::,::==:::::::::RRRR::RRRR:w~~
~~w:P:Qq::::QQ:P::,::::==::::::::::::::::::::w~~
~~wwP::::::::::P::::,o:==::::::::::::::::::::w~~
~~~wPPPPPPPPPPPP:::::::==::::::::::"::::::::ww~~
~~ww:::::::::::::::::::==:,::::::::::::::::ww~~~
~~w::::::::::::::":::::==::::::::::::::::::ww~~~
~~w....................==...................ww~~
~~ww...................==....................w~~
~~w....................==...................ww~~
~~ww...................==...................w~~~
~~~www.................||...................w~~~
~~~~~w.................||.................www~~~
~~~~~wwwwwwwwwwwwwwwwww||wwwwwwwwwwwwwwwwww~~~~~
~~~~~~~~~~~~~~~~~~~~~~a||~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "BLACKGALE ROCK",
        "water_kind": "deep",
        "background_color": room.raw("Color(0.1, 0.12, 0.2, 1)"),
        "music": room.res("res://assets/audio/music/mothership_theme.ogg"),
        "outdoors": True,
        "stormy": True,
    }
    room.entry("Boat", 23.5, 33)
    room.entry("Fort", 23.5, 9)
    room.entry("Waystone", 27, 28)
    room.entry("Storm", 23.5, 34)
    room.exit("ToFort", 23, 0, 2, 1, YARD, "South")
    room.entry("Grotto", 11, 1.5)
    room.exit("ToGrotto", 13, 1, 1, 2, GROTTO, "West")
    _finds(room)
    _creatures(room)


def _finds(room):
    n = room.name_value
    room.add(OBJ + "row_boat.tscn", "BoatHome", 0, 0, position=(808, 1072),
             picture=room.res("res://assets/sprites/objects/row_boat.png"),
             target_room=TOWN, target_entry=n("Pier4"))
    room.add(OBJ + "row_boat.tscn", "BoatStorm", 0, 0, position=(768, 1136),
             picture=room.res("res://assets/sprites/objects/row_boat.png"),
             shown_if=n("captain_vex"), target_room=EYE, target_entry=n("Boat"))
    room.add(OBJ + "waystone.tscn", "Waystone", 27, 27, stone_id=n("blackgale_rock"))
    room.add(OBJ + "hint_sign.tscn", "Sign", 21, 29,
             message="BLACKGALE ROCK. KEEP OUT!\n(SIGNED: THE STORM CORSAIRS)")
    room.add(OBJ + "chest.tscn", "CampChest", 10, 21, chest_id=n("blackgale_camp"),
             item_id=n("bombs"), amount=5)
    room.add(OBJ + "cracked_wall.tscn", "CoveWall", 0, 0, position=(1248, 704),
             wall_id=n("blackgale_cove_wall"),
             picture=room.res("res://assets/sprites/objects/cracked_cliff.png"),
             rubble_color=room.raw("Color(0.75, 0.77, 0.84, 1)"))
    room.add(OBJ + "chest.tscn", "CoveChest", 38, 16, chest_id=n("blackgale_cove"),
             item_id=n("coins"), amount=100)
    # Gunners' Point: a sandspit north of the east beach, with the corsairs'
    # loot at its tip and a cannon that fires straight down the spit. Bat its
    # shots back with the sword (or let the shield take them) to get there.
    room.add(OBJ + "cannon.tscn", "CannonPoint", 0, 0, position=(1296, 64),
             aim=room.raw("Vector2(0, 1)"), interval=1.3, reach=260.0)
    room.add("res://src/entities/pickups/heart_piece.tscn", "HeartPiece", 41, 1,
             pickup_id=n("blackgale_piece"))
    room.add(OBJ + "hint_sign.tscn", "PointSign", 42, 8,
             message="GUNNERS' POINT. OUR LOOT IS SAFE OUT\nTHERE: NOBODY GETS PAST OUR GUN!\n"
             "(SIGNED: THE STORM CORSAIRS)")
    # The wreck islet off the north-west shore: the corsair grapple pulls the
    # hero over from the post on the shore to the post on the islet.
    room.add(OBJ + "grapple_post.tscn", "ShorePost", 6, 7)
    room.add(OBJ + "grapple_post.tscn", "WreckPost", 8, 1)
    room.add("res://src/entities/pickups/heart_piece.tscn", "WreckPiece", 10, 1,
             pickup_id=n("wreck_piece"))
    room.add(OBJ + "hint_sign.tscn", "GateSign", 9, 2,
             message="SEA GATE. CREW ONLY!\n(SIGNED: THE STORM CORSAIRS)")
    cannon = OBJ + "cannon.tscn"
    room.add(cannon, "CannonNorth", 21, 12, aim=room.raw("Vector2(1, 0)"), delay=0.0)
    room.add(cannon, "CannonMiddle", 26, 15, aim=room.raw("Vector2(-1, 0)"), delay=0.8)
    room.add(cannon, "CannonSouth", 21, 18, aim=room.raw("Vector2(1, 0)"), delay=1.6)


def _creatures(room):
    for i, (x, y) in enumerate([(8, 18), (12, 20), (30, 24)]):
        room.add(FOE + "corsair.tscn", "Corsair%d" % (i + 1), x, y)
    for i, (x, y) in enumerate([(30, 10), (14, 10)]):
        room.add(FOE + "corsair_gunner.tscn", "Gunner%d" % (i + 1), x, y)
