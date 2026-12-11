"""Sunhaven: the harbor town on Hearth Isle, the hub of the Starfall Isles
(docs/STORY.md).

Market Row along the north street (the inn, the Salty Gull, the Lucky Star,
Tobin's store, Hearth & Home), Hydra's cottage and storehouse to the west
with the path up to the farm, Hedda's forge in its yard to the north-east,
the town square with the waystone and the bounty board, the docks along the
south shore and the Great Lighthouse out on its rocky point. Out in the
harbor, Gull Rock holds a piece of heart: the corsair grapple pulls the hero
over from the old mooring post in the shallows between the second and third
piers. The road east leads to Palm Shore.
"""

FILE = "src/world/overworld/sunhaven_top.tscn"
NODE = "SunhavenTop"
OBJ = "res://src/entities/objects/"
NPC = "res://src/entities/npcs/villager.tscn"
TREE = OBJ + "forest_tree.tscn"
FARM = "res://src/world/overworld/farm_top.tscn"
SHORE = "res://src/world/overworld/palm_shore_top.tscn"
VERDANT = "res://src/world/overworld/verdant_isle_top.tscn"
CORAL = "res://src/world/overworld/coral_isle_top.tscn"
EMBER = "res://src/world/overworld/ember_isle_top.tscn"
FORT = "res://src/world/overworld/blackgale_rock_top.tscn"
RING = "res://src/world/overworld/champions_ring_top.tscn"
INSIDE = "res://src/world/interiors/"

MAP = """
RRR==RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
R,,==,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h,,h::::::::Q::::R
R,,==,*,,,,,,,,,,,,,*,,,,,,,,,,,,,*,,,,,,,,,,,,,*,,,,,,,,,::qo:::::::::R
R,,==,,,,,,,,*,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,*,,:::::::::::q:R
R,,==,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,:::::::::::Q:R
R,,==,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,:::::::::::::R
R,,==,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,:::::::::::::R
R,,==,,,,,,,,,,,,,,,,*,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,:::::::::::::R
R,,==,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,:::::::::::::R
R,,==,,,,==,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,:::::::::::::R
R,,========================================================::::::::::::R
R,,========================================================::::::::::::R
R,,,,,,",,,,,,,,,,,,,,,,,,,,,,,,,,====,,,,,,,,,,,,,,,,,,,,:oq:::::::::qR
R,,,,,,,,,,,,,,,,,,,,,,,=========================,,,,,,,,,:::::::::::::R
R,,,,:::::,,,,,+,,,,,,,=x+x+x+x===========x+x+x+x=,,+,,,,,,,,,,,,,,,,,,R
R,,,,m:m:m,,,,,,,,,,,,,=,,,,,,,===========,,,,,,,=,,,,,,,,,,+,,,,,,,,,,R
R,,,,:::::,,,,,,,,,x,,,=*,,,,,*===========*,,,,,*=,,,,,,,,,,,,,,,,,,,,,R
R,,,,,,,,,,+,,,,,,,,,,,=================================================
R,,,,,,,,,,,,,,,,,,,,,,=x+x+x+x===========x+x+x+x=======================
R,,,,,,,",,,,,,,,,,,,,,=*,,,,,*===========*,,,,,*=,,,,,,,,==,,,,,,+,,,,R
R,,,,,,,,,,,,,,,,x,,,,,,=========================,,,,,",,,==,,,,,,,,,,,R
R,,,,.,,S,,,,.,,,,,,,.,,,,,,,.+,,,,==.,,x,,,,.,s,,,,,.,...==s..........R
R..S.............s..........g......==................s...,==o,,,,,,,,o,R
R....._Qq________________q___________________qq____......,==,,,,,,,,,,,~
Rw..ww___________________________________________Q_.www..,==x,,,,,,,,,,~
~wwwwwwwwwww||wwwwwwww||wwwwwwww||wwwwwwww||wwwwwwwwwww..,==,,,,,,,,+,,~
~wwwwwwwwwww||wwwwwwww||wwwwwwww||wwwwwwww||wwwwwwwwwww..+==,,,,,,,,,,,~
~wwwrwwwwwww||wwwwwwww||wwwwwwww||wwwwwwww||wwwwwwrwwww..,==,,,,,,,,,*,~
~wwwwwwwwwww||wwwwwwww||wwwwwwww||wwwwwwww||wwwwwwwwwww..,==,,,,,,,,,,,~
~wwwwwwwwwww||wwwwwwww||wwwwwwww||wwwwwwww||wwwwwwwwwww..,==,,,,,,,,,,,~
~wwwww~wwwwa||w~wwwwwa||~wwwwwwa||wwwwwwwa||wwwwwww~www..,==========,,,~
~ww~~~~~w~ww~~~~~w~ww~~~~~w~ww~~~~~w~ww~~~~~w~ww~~~~~w~..,==========,,,~
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~..,,,,,,,,,x,,,,~
~~r~~~~~~~~~~~~~~~~~~~~~~~~r~~~~~~~~~~~~~~~~~~~~~~~~~~~..,,,,+,,,,,,,,,~
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ro....o....o...o~
~~~~~~~~~~~~~~~~~r~~~~~~~~~...r~~~~~~~~~~~~~~~~~~~~~~~~wwwwwwwwwwwwwwww~
~~~~~~~~~~~~~~~~~~~~~~~~~~r..d~~~~~~~~r~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
"""

# Trees (pixel positions of the trunks): palms and broad jungle trees.
TREES = [(170, 112), (420, 104), (690, 120), (900, 96), (1140, 112), (1360, 100), (1580, 116),
         (1800, 104), (96, 480), (240, 616), (120, 704), (400, 560), (700, 440), (1630, 440),
         (700, 664), (1630, 664), (1760, 470), (1900, 470), (2150, 456), (1720, 696),
         (2210, 664), (560, 708), (1500, 712), (880, 512), (1424, 512)]
POTS = [(424, 300), (446, 306), (900, 304), (924, 300), (1128, 304), (1356, 300), (1380, 306),
        (1580, 304), (1800, 300), (1920, 252)]
# Buildings on Market Row: (node name, scene, interior, entry offset).
MARKET = [("Inn", "inn", "house_05_inn_top", 800, 0),
          ("Tavern", "tavern", "house_04_tavern_top", 1024, 0),
          ("Casino", "casino", "house_07_casino_top", 1248, 0),
          ("GeneralStore", "general_store", "house_03_store_top", 1472, -48),
          ("FurnitureShop", "furniture_shop", "house_08_furniture_top", 1696, -55)]
ENTRY_NAMES = {"Inn": "Inn", "Tavern": "Tavern", "Casino": "Casino", "GeneralStore": "Store",
               "FurnitureShop": "FurnitureShop"}
STREET = 320


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "SUNHAVEN",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.18, 0.56, 0.85, 1)"),
        "music": room.res("res://assets/audio/music/village_theme.ogg"),
        "ambience": 1,
        "outdoors": True,
        "birds": 6,
    }
    _ways(room)
    _buildings(room)
    _forge(room)
    _square(room)
    _harbor(room)
    _people(room)
    _greenery(room)


def _ways(room):
    room.entry("Start", 12, 12)
    room.entry("Farm", 3.5, 2)
    room.entry("Shore", 68, 17.5)
    room.entry("Waystone", 37, 17.5)
    room.entry("Docks", 35.5, 23)
    # The far ends of the piers, where the boats from the islands land.
    room.entry("Pier1", 12.75, 30)
    room.entry("Pier2", 22.75, 30)
    room.entry("Pier3", 32.75, 30)
    room.entry("Pier4", 42.75, 30)
    room.entry("Ring", 63, 34)
    room.entry("Cottage", 8.875, 10.8125)
    room.entry("Storehouse", 15.875, 10.8125)
    for name, _scene, _inside, x, dx in MARKET:
        room.entry(ENTRY_NAMES[name], (x + dx) / 32 - 0.5, 10.8125)
    room.exit("ToFarm", 3, 0, 2, 1, FARM, "South")
    room.exit("ToShore", 71, 17, 1, 2, SHORE, "Town")


def _buildings(room):
    room.add(OBJ + "house.tscn", "House", 0, 0, position=(320, STREET),
             interior_room=INSIDE + "house_01_cottage_top.tscn",
             interior_entry=room.name_value("Door"))
    room.add(OBJ + "storehouse.tscn", "Storehouse", 0, 0, position=(544, STREET),
             interior_room=INSIDE + "house_02_storehouse_top.tscn",
             interior_entry=room.name_value("Door"), locked=True,
             door_id=room.name_value("sunhaven_storehouse_door"))
    for name, scene, inside, x, _dx in MARKET:
        room.add(OBJ + scene + ".tscn", name, 0, 0, position=(x, STREET),
                 interior_room=INSIDE + inside + ".tscn",
                 interior_entry=room.name_value("Door"))
    room.add(OBJ + "lighthouse.tscn", "Lighthouse", 0, 0, position=(2048, 928))
    sign = OBJ + "hint_sign.tscn"
    room.add(sign, "WelcomeSign", 0, 0, position=(472, 416),
             message="WELCOME TO SUNHAVEN, HYDRA!\nKEEPER TAMSIN WAITS BY THE\n"
             "GREAT LIGHTHOUSE, SOUTH-EAST.",
             later_if=room.name_value("lighthouse_lit"),
             later_message="SUNHAVEN, HARBOR OF THE ISLES.\nTHE GREAT LIGHTHOUSE SHINES AGAIN!")
    room.add(sign, "FarmSign", 0, 0, position=(192, 304), message="NORTH: HYDRA'S FARM.")
    room.add(sign, "MarketSign", 0, 0, position=(672, 304),
             message="MARKET ROW: THE ROSE AND ANCHOR,\nTHE SALTY GULL, THE LUCKY STAR,\n"
             "TOBIN'S GOODS AND HEARTH & HOME.")
    room.add(sign, "DocksSign", 0, 0, position=(1088, 688),
             message="THE DOCKS. CAPTAIN CORWIN READIES\nA BOAT AT THE END OF A PIER WHEN\n"
             "THERE IS SOMEWHERE TO SAIL.")
    room.add(sign, "LighthouseSign", 0, 0, position=(1824, 640),
             message="THE GREAT LIGHTHOUSE. ITS LAMP,\nTHE SUNSTONE, KEEPS THE STORMS\n"
             "AWAY FROM THE ISLES.")
    room.add(sign, "ShoreSign", 0, 0, position=(2176, 512), message="EAST: PALM SHORE.")


def _forge(room):
    room.add(OBJ + "forge.tscn", "Forge", 0, 0, position=(2048, 224))
    shop = OBJ + "shop_item.tscn"
    n = room.name_value
    room.add(shop, "IronMail", 0, 0, position=(2024, 312), item_id=n("mail"), price=50,
             scrap_price=5, sold_id=n("mail_forged"))
    room.add(shop, "StarmetalMail", 0, 0, position=(2096, 312), item_id=n("mail"), price=120,
             scrap_price=15, sold_id=n("mail_tempered"), shown_if=n("mail"),
             picture=room.res("res://assets/ui/icons/icon_star_mail.png"))
    room.add(shop, "Shield", 0, 0, position=(2024, 360), item_id=n("shield"), price=40,
             sold_id=n("cottage_shield"))
    room.add(shop, "GoldenEdge", 0, 0, position=(2096, 360), item_id=n("sword_upgrade"),
             price=50, sold_id=n("cottage_golden_edge"))
    room.add(shop, "ScrapTrade", 0, 0, position=(2024, 312), item_id=n("coins"), amount=30,
             price=0, scrap_price=5, shown_if=n("mail_tempered"),
             tip_text="HEDDA PAYS COINS FOR THE SCRAP YOU BRING HER.")
    room.add(shop, "StarmetalEdge", 0, 0, position=(2096, 312), item_id=n("sword_upgrade"),
             price=150, scrap_price=20, sold_id=n("sword_tempered"),
             shown_if=n("mail_tempered"), also_shown_if=n("sword_upgrade"),
             picture=room.res("res://assets/ui/icons/icon_star_edge.png"))


def _square(room):
    room.add(OBJ + "waystone.tscn", "Waystone", 0, 0, position=(1168, 544),
             stone_id=room.name_value("sunhaven"))
    room.add(OBJ + "bounty_board.tscn", "BountyBoard", 0, 0, position=(1008, 448))
    n = room.name_value
    pick = "res://src/entities/pickups/"
    room.add(OBJ + "dig_spot.tscn", "DigSpot", 0, 0, position=(176, 640),
             pickup_id=n("dug_sunhaven"), amount=15)
    # At the far end of the lighthouse point.
    room.add(pick + "heart_piece.tscn", "HeartPiece", 0, 0, position=(2224, 1072),
             pickup_id=n("sunhaven_piece"))
    room.add(pick + "star_shard.tscn", "StarShard", 0, 0, position=(1856, 1040),
             pickup_id=n("star_shard_town"))
    # Gull Rock, out in the harbor: an old mooring post in the shallows
    # between the second and third piers, and one on the rock. Only the
    # corsair grapple gets the hero across.
    room.add(OBJ + "grapple_post.tscn", "HarborPost", 28, 31)
    room.add(OBJ + "grapple_post.tscn", "GullRockPost", 28, 35)
    room.add(pick + "heart_piece.tscn", "GullRockPiece", 27, 36, pickup_id=n("gull_rock_piece"))


def _harbor(room):
    # The boats at the ends of the piers row out to the other islands. Each
    # waits until the story sends Hydra there.
    n = room.name_value
    boat = room.res("res://assets/sprites/objects/row_boat.png")
    room.add(OBJ + "row_boat.tscn", "BoatVerdant", 0, 0, position=(464, 976), picture=boat,
             shown_if=n("tamsin_sword"), target_room=VERDANT, target_entry=n("Boat"))
    room.add(OBJ + "row_boat.tscn", "BoatCoral", 0, 0, position=(784, 976), picture=boat,
             shown_if=n("shard_jungle"), target_room=CORAL, target_entry=n("Boat"))
    room.add(OBJ + "row_boat.tscn", "BoatEmber", 0, 0, position=(1104, 976), picture=boat,
             shown_if=n("shard_tide"), target_room=EMBER, target_entry=n("Boat"))
    room.add(OBJ + "row_boat.tscn", "BoatFort", 0, 0, position=(1424, 976), picture=boat,
             shown_if=n("lighthouse_lit"), target_room=FORT, target_entry=n("Boat"))
    # Once the storm is broken, a boat on the south beach rows out to the
    # Champion's Ring.
    room.add(OBJ + "row_boat.tscn", "BoatRing", 0, 0, position=(2040, 1140), picture=boat,
             shown_if=n("storm_broken"), target_room=RING, target_entry=n("Boat"))


def _people(room):
    n = room.name_value
    pic = lambda name: room.res("res://assets/sprites/npcs/%s.png" % name)  # noqa: E731
    room.add(NPC, "KeeperTamsin", 0, 0, position=(2000, 976), speaker_name="KEEPER TAMSIN",
             picture=pic("keeper"), dialogue_file="res://data/dialogue/keeper_tamsin.json",
             sets_flag=n("tamsin_met"), gift_if=n("tamsin_met"), gift_item=n("sword"),
             gift_id=n("tamsin_sword"))
    room.add(NPC, "CaptainCorwin", 0, 0, position=(480, 768), speaker_name="CAPTAIN CORWIN",
             picture=pic("sailor"), dialogue_file="res://data/dialogue/corwin.json",
             gift_if=n("seasoned_angler"), gift_item=n("sturdy_line"), gift_id=n("corwin_line"))
    room.add(NPC, "HeddaSmith", 0, 0, position=(2112, 240), speaker_name="HEDDA THE SMITH",
             picture=pic("smith"), dialogue_file="res://data/dialogue/hedda.json")
    room.add("res://src/entities/npcs/fortune_teller.tscn", "OrlaSeer", 0, 0,
             position=(880, 600), dialogue_file="res://data/dialogue/orla_seer.json")
    room.add(NPC, "VesperStargazer", 0, 0, position=(2208, 800), speaker_name="VESPER",
             picture=pic("stargazer"), dialogue_file="res://data/dialogue/vesper.json",
             night_only=True, gift_if=n("star_shards_all"), gift_item=n("moon_pendant"),
             gift_id=n("stargazer_reward"))
    room.add(NPC, "BakerMira", 0, 0, position=(736, 424), speaker_name="MIRA THE BAKER",
             picture=pic("baker"),
             talk=["MORNING, HYDRA! WELL, IT WOULD BE MORNING IF THE SKY WERE NOT SO GREY.",
                   "THE LIGHTHOUSE WENT DARK LAST NIGHT, AND THE STORM CLOUDS ARE ALREADY "
                   "CREEPING BACK OVER THE SEA.",
                   "A TIP FROM A BAKER: A HUNGRY HERO FIGHTS BADLY. THE RED HEARTS THAT BEATEN "
                   "CREATURES DROP FIX THAT."],
             later_if=n("lighthouse_lit"),
             later_talk=["THE LIGHT IS BACK! I BAKED A SUN-SHAPED LOAF IN ITS HONOUR.",
                         "IT CAME OUT A LITTLE FLAT. LIKE A PANCAKE. A SUNNY PANCAKE."])
    room.add(NPC, "Pip", 0, 0, position=(1504, 600), speaker_name="PIP", picture=pic("child"),
             talk=["ARE YOU GOING AFTER THE CORSAIRS? I SAW THEIR BLACK SAILS! THEIR FLAG HAS "
                   "A LIGHTNING BOLT ON IT.",
                   "WHEN I GROW UP I'M GOING TO HAVE A SWORD TOO. AND A BOAT. AND A PARROT."],
             later_if=n("tamsin_sword"),
             later_talk=["THAT'S A REAL SWORD! CAN I HOLD IT? NO? OKAY.",
                         "HIT A CRAB FOR ME, THEN! A BIG ONE!"])
    room.add(NPC, "GuardOswin", 0, 0, position=(2112, 560), speaker_name="GUARD OSWIN",
             picture=pic("guard"),
             talk=["HALT! ...OH, HYDRA. THE ROAD EAST GOES TO PALM SHORE. THE CRABS THERE HAVE "
                   "GONE WILD SINCE THE LIGHT WENT OUT.",
                   "IF THEY CORNER YOU, DASH WITH {dash}. NOTHING CAN TOUCH YOU WHILE YOU DASH.",
                   "HOLD {attack} TO CHARGE A SPIN, THEN LET GO. GOOD FOR A CROWD."],
             later_if=n("bow"),
             later_talk=["A BOW! SHOOT WITH {shoot}.",
                         "THOSE SNAPJAW PLANTS SPIT SEEDS. SWING AT ONE JUST AS IT REACHES YOU "
                         "AND IT FLIES STRAIGHT BACK."])
    room.add(NPC, "FarmerBram", 0, 0, position=(224, 432), speaker_name="FARMER BRAM",
             picture=pic("farmer"),
             talk=["MORNING, NEIGHBOUR! YOUR FARM UP THE PATH IS READY FOR SEEDS.",
                   "TILL THE SOIL, PLANT, WATER IT EVERY DAY AND PICK WHAT GROWS. THE BIN BY "
                   "THE FIELD SHIPS YOUR CROPS FOR COINS.",
                   "RAIN WATERS EVERYTHING FOR YOU. ONE GOOD THING ABOUT A STORM!"])


def _greenery(room):
    tree = [room.res("res://assets/sprites/objects/island_palm.png"),
            room.res("res://assets/sprites/objects/island_palm_2.png"),
            room.res("res://assets/sprites/objects/jungle_tree.png")]
    for i, pos in enumerate(TREES):
        room.add(TREE, "Tree%d" % (i + 1), 0, 0, position=pos, picture=tree[i % 3])
    for i, pos in enumerate(POTS):
        room.add(OBJ + "pot.tscn", "Pot%d" % (i + 1), 0, 0, position=pos)
