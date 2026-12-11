"""The Smugglers' Grotto, room 1: the sea cave (an optional grapple dungeon).

A sea gate behind the wreck islet off Blackgale Rock opens into a cave of
deep water and rocky islets, where the storm corsairs once landed their
smuggled loot. Mooring posts on the islets let the corsair grapple pull the
hero across: from the jetty to the middle islet, then north to the rock with
the key chest, or south to a sandbank, and on to the east islet and the
landing. A small sandbar with coins on it has no post: the hook fetches
them. A locked gate in the passage north of the landing needs the key; the
hoard lies beyond it (smugglers_grotto_02_hoard.py).
"""

FILE = "src/world/dungeons/smugglers_grotto_01_cave_top.tscn"
NODE = "SmugglersGrotto01CaveTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
ROCK = "res://src/world/overworld/blackgale_rock_top.tscn"
HOARD = "res://src/world/dungeons/smugglers_grotto_02_hoard_top.tscn"

MAP = """
RRRRRRRRRRRRRRRRRRRRRRRRRRRR::RRRR
RRRRRR~~~~~~~~~~~~~~~~~~~~RR::RRRR
RRRR~~~~~~q....Q~~~~~~~...RR::RRRR
RRR~~~~~~~......~~~~~~~...RR::RRRR
RR~~~~~~~~......~~~~~~~...RR::RRRR
R~~~~~~~~~......~~~~~~~~~~RR::RRRR
R~~~~~~~~~~~~~~~~~~~~~~~~~RR::RRRR
R~~~~~~~~~~~~~~~~.~~~~~~~~RR::RRRR
Rq.~~~~~~~....~~~~~~...d~~::::::RR
R..ww~~~~~....~~~~~w....~~:::::::R
...___~~~w....w~~~~~....~~:::::::R
...___~~~~....~~~~~~....~~:::::::R
R..ww~~~~~...d~~~~~~~~~~~~::::::qR
RQq~~~~~~~~~~~~~~~~~~~~~~~:::::QRR
R~~~~~~~~~~~~~~.....~~~~~~~~~~~~~R
R~~~~~~~~~~~~~~.....~~~~~~~~~~~~~R
R~~~~~~~~~~~~~~.....~~~~~~~~~~~~~R
RR~~~~~~~~~~~~~.....~~~~~~~~~~~~~R
RRR~~~~~~~~~~~~q...Q~~~~~~~~~~~~RR
RRRRR~~~~~~~~~~~~~~~~~~~~~~~~~~RRR
RRRRRRR~~~~~RR~~~~~~RRR~~~~~~RRRRR
RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "SMUGGLERS' GROTTO",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.05, 0.06, 0.1, 1)"),
        "music": room.res("res://assets/audio/music/cave_theme.ogg"),
        "ambience": 1,
    }
    room.entry("West", 1.5, 10.5)
    room.entry("North", 28.5, 2)
    room.exit("ToRock", 0, 10, 1, 2, ROCK, "Grotto")
    room.exit("ToHoard", 28, 0, 2, 1, HOARD, "South")
    n = room.name_value
    post = OBJ + "grapple_post.tscn"
    for name, x, y in [("JettyPost", 5, 10), ("MiddlePost", 11, 10), ("NorthPost", 12, 5),
                       ("SouthPost", 16, 15), ("EastPost", 21, 10), ("LandingPost", 27, 10),
                       ("CornerPost", 24, 4)]:
        room.add(post, name, x, y)
    room.add(OBJ + "hint_sign.tscn", "Sign", 2, 9,
             message="SMUGGLERS' GROTTO. CREW ONLY!\nHOOK FROM POST TO POST, AND MIND\n"
             "THE DEEP WATER.")
    room.add(OBJ + "chest.tscn", "KeyChest", 12, 2, chest_id=n("grotto_key"),
             item_id=n("key"))
    room.add(OBJ + "chest.tscn", "BombChest", 24, 2, chest_id=n("grotto_bombs"),
             item_id=n("bombs"), amount=5)
    # The sandbar has no post: only the hook can fetch the coins on it.
    room.add("res://src/entities/pickups/coin_pickup.tscn", "SandbarCoins", 17, 7, value=5)
    room.add(OBJ + "pot.tscn", "Pot", 10, 8)
    # The gate fills the passage north of the landing (bottom middle).
    room.add(OBJ + "locked_gate.tscn", "HoardGate", 0, 0, position=(928, 192),
             gate_id=n("grotto_gate"),
             locked_message="A LOCKED SEA GATE. THE SMUGGLERS\nKEEP ITS KEY ON THE NORTH ROCK.")
    for i, (x, y) in enumerate([(14, 4), (22, 9), (30, 11)]):
        room.add(FOE + "corsair.tscn", "Corsair%d" % (i + 1), x, y)
    for i, (x, y) in enumerate([(18, 17), (25, 3)]):
        room.add(FOE + "corsair_gunner.tscn", "Gunner%d" % (i + 1), x, y)
