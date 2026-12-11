"""Palm Shore: the sunny beach east of Sunhaven, on Hearth Isle (docs/STORY.md).

A grassy headland along the north, a path down through a gap in the cliff,
the beach with palms and rock pools, Maren's fishing jetty and the sea.
"""

FILE = "src/world/overworld/palm_shore_top.tscn"
NODE = "PalmShoreTop"
TOWN = "res://src/world/overworld/sunhaven_top.tscn"
TREE = "res://src/entities/objects/forest_tree.tscn"
PALMS = [(7, 11), (12, 15), (17, 10), (26, 12), (30, 16), (2, 15), (34, 10), (24, 2), (9, 2),
         (33, 4)]

MAP = """
RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
R,,*,,,"",,,,+,,,,*,,,,,,"",,,,,,,*,,,RR
R,,,,,,,"",,,,,,,,,,,,o,,,,,,,,,,,,,,,,R
R,,,,*,,,,,,,,,+,,,,,,,,,,,*,,,"",,,,,,R
=====,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,R
=====,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,R
R,,==,,,,"",,,,,,*,,,,,,+,,,,,,,,,,,,*,R
R,,==,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,R
CCC==CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
R.:::.g...g.....g.......g......g....gCCC
R..::.................................wR
R....::......W..........s.......d....wwR
R....s.::.........d.............W...wwrR
R.p.....::...........S..............wwwR
R..........:::.........W.......s...wwcwR
R...W.........::::::::.............wwwwR
R.d......s..........::....S.......wwwwrR
R..........................W.....wwwwwwR
~ww......s.............ss......wwwwwvwwR
~wwwww..............._wwwwwwwwwwwcwwwwwR
~wwcwwwww...........w_wwwwwwwwwwwwwwwwwR
~~~wwwwwwwww..wwwwwww_wwwwwwwwwkwwww~~~R
~~~~~~~wwwwwwwwwwwww___wwwwwwwwwww~~~~~R
~~r~~~~~~wwwwwwwwwww_a_wwwwwwww~~~~~~~~R
~~~~~~~~~~~~~wwwwwww___wwwwww~~~~~r~~~~R
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~R
"""


OBJ = "res://src/entities/objects/"
PICK = "res://src/entities/pickups/"
FOE = "res://src/entities/enemies/"
NPC = "res://src/entities/npcs/villager.tscn"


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
    room.entry("Town", 2, 4.5)
    room.entry("Waystone", 21, 6)
    room.exit("ToTown", 0, 4, 1, 2, TOWN, "Shore")
    palm = room.res("res://assets/sprites/objects/island_palm.png")
    palm_2 = room.res("res://assets/sprites/objects/island_palm_2.png")
    for i, (x, y) in enumerate(PALMS):
        room.add(TREE, "Palm%d" % (i + 1), x, y, picture=palm if i % 2 else palm_2)
    room.add(OBJ + "hint_sign.tscn", "Sign", 6, 6,
             message="PALM SHORE. DOWN THE PATH TO THE\nBEACH, AND MAREN'S FISHING JETTY.")
    _finds(room)
    _people(room)
    _creatures(room)


def _finds(room):
    n = room.name_value
    room.add(OBJ + "waystone.tscn", "Waystone", 20, 5, stone_id=n("palm_shore"))
    # The key to the storehouse next to the hero's cottage in Sunhaven.
    room.add(OBJ + "chest.tscn", "KeyChest", 36, 2, chest_id=n("shore_key"), item_id=n("key"))
    room.add(OBJ + "chest.tscn", "PotionChest", 2, 10, chest_id=n("shore_potion"),
             item_id=n("potion"))
    # On the little sandbar out in the shallows.
    room.add(PICK + "heart_piece.tscn", "HeartPiece", 12, 21, pickup_id=n("shore_piece"))
    room.add(OBJ + "dig_spot.tscn", "DigSpot", 6, 16, pickup_id=n("dug_shore"), amount=20)
    room.add(PICK + "star_shard.tscn", "StarShard", 28, 17, pickup_id=n("star_shard_shore"))
    room.add("res://src/entities/npcs/stray_dog.tscn", "StrayDog", 30, 6)


def _people(room):
    n = room.name_value
    room.add(NPC, "AnglerMaren", 19, 18, speaker_name="MAREN", buys_catch=True,
             picture=room.res("res://assets/sprites/npcs/angler.png"),
             talk=["AHOY! I AM MAREN. THE STORM HAS STIRRED UP THE SEA, BUT THE FISH "
                   "ARE STILL BITING.",
                   "HERE, TAKE MY SPARE ROD. FACE ANY WATER, A POND, THE SEA, AND PRESS "
                   "{attack} TO CAST. THE END OF MY JETTY IS A FINE SPOT.",
                   "WAIT FOR THE FLOAT TO GO UNDER, THEN PRESS AGAIN TO HOOK THE FISH. TO "
                   "REEL IT IN, PRESS WHEN THE MARKER IS IN THE GREEN.",
                   "YOUR CATCH GOES IN YOUR BAG. {bag} SHOWS WHAT IS IN IT. BRING IT TO "
                   "ME AND I WILL PAY FAIR COIN FOR EVERY FISH."],
             sets_flag=n("maren_asked"), gift_if=n("maren_asked"),
             gift_item=n("fishing_rod"), gift_id=n("maren_rod"), later_if=n("fishing_rod"),
             later_talk=["HOW ARE THEY BITING? BRING ME YOUR CATCH AND I WILL BUY IT. "
                         "EVERY ISLAND HAS ITS OWN FISH.",
                         "OLD BOOTS DO NOT COUNT. I HAVE PULLED OUT ENOUGH OF THOSE TO "
                         "OPEN A SHOE SHOP.",
                         "A TIP: FISH BITE BEST IN THE RAIN. EVEN THE GOLDEN CARP COMES UP "
                         "MORE OFTEN WHEN IT POURS.",
                         "THE CRABS ON THIS BEACH HAVE GONE GRUMPY SINCE THE STORM CAME. "
                         "MIND YOUR TOES."],
             last_if=n("caught_golden_carp"),
             last_talk=["THE GOLDEN CARP! YOU ACTUALLY CAUGHT IT!",
                        "KEEP THE ROD. YOU ARE A BETTER ANGLER THAN I WILL EVER BE."])
    room.add(OBJ + "fishing_spot.tscn", "FishingSpot", 21, 24)


def _creatures(room):
    for i, (x, y) in enumerate([(8, 12), (15, 13), (26, 15), (31, 11), (13, 18)]):
        room.add(FOE + "sand_crab.tscn", "SandCrab%d" % (i + 1), x, y)
    room.add(FOE + "gull.tscn", "Gull", 18, 11)
    room.add(FOE + "gull.tscn", "Gull2", 29, 13)
    # Hunts only at night (src/entities/enemies/prowler.gd).
    room.add(FOE + "shade_panther.tscn", "ShadePanther", 12, 5)
