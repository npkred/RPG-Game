"""Ember Isle: the smoking volcano south-east of Hearth Isle (docs/STORY.md).

The boat from Sunhaven's third pier lands on a little beach of sand under the
black basalt, where Sooty Pell, an old prospector, keeps a camp by the
waystone. A river of lava runs across the island: the stone bridge in the
middle crosses it. South of it the path climbs into the crater, where the
Ember Temple's door stands between two lava pools. West of the path a lake
of lava hides a chest on its far islet: the streams between the islets are
one tile wide, so a dash crosses each (a dashing hero is not hurt). The
basalt cliff in the east has a cracked wall that a bomb opens, with a chest
in the hollow behind it, and a piece of heart sits on a rock in the lava
pool below the cliff, two tiles off shore: only the longer dash of the wind
boots (from the Ember Temple) reaches it.
"""

FILE = "src/world/overworld/ember_isle_top.tscn"
NODE = "EmberIsleTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
PICK = "res://src/entities/pickups/"
NPC = "res://src/entities/npcs/villager.tscn"
TOWN = "res://src/world/overworld/sunhaven_top.tscn"
HALL = "res://src/world/dungeons/ember_temple_01_hall_top.tscn"

MAP = """
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~a||~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~wwww||wwww~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~wwwwwwww||wwwwwwww~~~~~~~~~~~~~~~
~~~~~~~~~~~~wwwwwwwwwww||wwwwwwwwwww~~~~~~~~~~~~
~~~~~~~~~~wwwwwww..............wwwwwww~~~~~~~~~~
~~~~~~~~~wwwww...s...........d..s.wwwww~~~~~~~~~
~~~~~~~wwwww......d.................wwwww~~~~~~~
~~~~~~wwwwb.....u....................bwwww~~~~~~
~~~~~wwwwbbbbbb..................bbbb@bwwww~~~~~
~~~~wwwwbbbbbbObbbbbbbbbbbbbbbbbbbbbbbbbwwww~~~~
~~~~wwwbbbbb@bbbbbbVbbbbbbbbbbbbbObbbbbbbwww~~~~
~~~wwwbbbObbbbbbbbbbbbbbbbbbbVbbbbbbbbbbbbwww~~~
~~~wwbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb@bbww~~~
~~wwwLLLLLLLLLLLLLLLLLLIILLLLLLLLLLLLLLLLLLwww~~
~~wwwLLLLLLLLLLLLLLLLLLIILLLLLLLLLLLLLLLLLLwww~~
~~wwbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbBBBBBBBBbww~~
~~wwbbObbbbVbbbbbbbbbbbbbbbbbbbbbVbBbbbbbbBbww~~
~wwwbbLLLLLLLbbbbbbbbbbbbbbb@bbbbbbBbbbbbbBbwww~
~~wwLLLLLLLLLLLbbObbbbbbbbbbbbubbbbBbbbubbBbww~~
~~wwLLLLLLLLLLLbbbbbbbbbbbbbbbbObbbBbbbbbbBbww~~
~~wwLLLLLLLLLLLbbbbbbVbbbbbbbbbbbbbBbbbbbbBbww~~
~~wwLbbbLbbLbbLbbbbbbbbbbbbObbbbbbbBBBbBBBBwww~~
~~~wLbbbLbbLbbLbbbbbbbbbbbbbbbbbbbbBBBbBBBBww~~~
~~~wLbbbLbbLbbLbbbbbbbbbbbbbbbbbbbLLLLLbbbbww~~~
~~~~LbbbLLLLLLLbbbB@BBbbbbBBBBbbbbLLLLLbbbww~~~~
~~~~LLLLLLLLLLLuBBBBBBbbbbBBBBBBbbLLbLLbbwww~~~~
~~~~~LLLLLLLLLBBBBBBBBbbbbBBBBBBBBLLLLLbwww~~~~~
~~~~~~LLLLLLLBBBBBBBbbbbbbbbBBBBBBLLLLLwww~~~~~~
~~~~~~~wwwbbBBBBBBLbbbbbbbbbbLBBBBBBbbwww~~~~~~~
~~~~~~~~~wwwBBBBBLLbbbbbbbbbbLLBBBBBwww~~~~~~~~~
~~~~~~~~~~wwwwBBBBBEEEEeeEEEEBBBBBwwww~~~~~~~~~~
~~~~~~~~~~~~wwBBBBBEEEEeeEEEEBBBBBww~~~~~~~~~~~~
~~~~~~~~~~~~~~~BBBBEEEEeeEEEEBBBB~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~EEEEeeEEEE~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~EEEEeeEEEE~~~~~~~~~~~~~~~~~~~
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "EMBER ISLE",
        "water_kind": "lagoon",
        "background_color": room.raw("Color(0.16, 0.12, 0.2, 1)"),
        "music": room.res("res://assets/audio/music/fields_theme.ogg"),
        "outdoors": True,
        "birds": 2,
    }
    room.entry("Boat", 23.5, 3)
    room.entry("Temple", 23.5, 33)
    room.entry("Waystone", 28, 9)
    room.exit("ToTemple", 23, 35, 2, 1, HALL, "North")
    _finds(room)
    _creatures(room)


def _finds(room):
    n = room.name_value
    room.add(OBJ + "row_boat.tscn", "BoatHome", 0, 0, position=(808, 96),
             picture=room.res("res://assets/sprites/objects/row_boat.png"),
             target_room=TOWN, target_entry=n("Pier3"))
    room.add(OBJ + "waystone.tscn", "Waystone", 27, 8, stone_id=n("ember_isle"))
    room.add(OBJ + "hint_sign.tscn", "Sign", 21, 6,
             message="EMBER ISLE. LAVA BURNS, BUT A DASH\nCARRIES YOU OVER A THIN STREAM.")
    room.add(NPC, "SootyPell", 0, 0, position=(592, 272), speaker_name="SOOTY PELL",
             picture=room.res("res://assets/sprites/npcs/miner.png"),
             dialogue_file="res://data/dialogue/sooty_pell.json", sets_flag=n("pell_met"))
    # The islet in the lava lake, a dash from the next one.
    room.add(OBJ + "chest.tscn", "LakeChest", 6, 23, chest_id=n("ember_lake"),
             item_id=n("potion"))
    # The hollow in the east cliff, behind a wall that only a bomb breaks.
    room.add(OBJ + "cracked_wall.tscn", "HollowWall", 0, 0, position=(1232, 736),
             wall_id=n("ember_hollow_wall"),
             picture=room.res("res://assets/sprites/objects/cracked_basalt.png"),
             rubble_color=room.raw("Color(0.35, 0.3, 0.42, 1)"))
    room.add(OBJ + "chest.tscn", "HollowChest", 39, 18, chest_id=n("ember_hollow"),
             item_id=n("coins"), amount=50)
    # The rock in the lava pool, two tiles off shore.
    room.add(PICK + "heart_piece.tscn", "HeartPiece", 36, 26, pickup_id=n("ember_piece"))
    room.add(OBJ + "dig_spot.tscn", "DigSpot", 33, 7, pickup_id=n("dug_ember"), amount=20)


def _creatures(room):
    for i, (x, y) in enumerate([(14, 18), (28, 20), (19, 22), (30, 11), (10, 10)]):
        room.add(FOE + "ember_slime.tscn", "Slime%d" % (i + 1), x, y)
    for i, (x, y) in enumerate([(20, 17), (32, 22), (16, 12)]):
        room.add(FOE + "cinder_bat.tscn", "Bat%d" % (i + 1), x, y)
