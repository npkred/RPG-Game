"""The Tide Temple, room 2: the deep hall (docs/STORY.md, Coral Isle).

Behind the cracked wall of the hall. A channel of deep water splits the room,
with one bridge of floor across it. The old stone block must be pushed over
the bridge and into the rune socket in the north-east: that opens the gate
in the hall. The big bomb bag waits in an alcove behind another cracked
wall in the south-east.
"""

FILE = "src/world/dungeons/tide_temple_02_deep_top.tscn"
NODE = "TideTemple02DeepTop"
OBJ = "res://src/entities/objects/"
FOE = "res://src/entities/enemies/"
HALL = "res://src/world/dungeons/tide_temple_01_hall_top.tscn"

MAP = """
TTTTTTTTTTTTTTTTTTTTTT
Ttttttttt~~ttttttttttT
Tttttttttr~ttttttttttT
Ttt1ttttt~~ttttttttttT
Ttttttttt~~ttttttttttT
Ttttttttt~~ttttttttttT
Ttttttttt~~ttttttttttT
tttttttttttttttttttttT
tttttttttttttt1ttttttT
Ttttttttt~~ttttttttttT
Ttttttttt~~ttttttTTTTT
Ttttttttt~~ttttttttttT
Ttt1ttttt~rttttttttttT
Ttttttttt~~tt^t^tTtttT
Ttttttttt~~ttttttTtttT
TTTTTTTTTTTTTTTTTTTTTT
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "TIDE TEMPLE",
        "water_kind": "sea",
        "background_color": room.raw("Color(0.04, 0.08, 0.14, 1)"),
        "music": room.res("res://assets/audio/music/cave_theme.ogg"),
        "ambience": 1,
    }
    room.entry("West", 1.5, 7.5)
    room.exit("ToHall", 0, 7, 1, 2, HALL, "East")
    n = room.name_value
    room.add(OBJ + "push_block.tscn", "Block", 6, 8, block_id=n("tide_block"))
    # A socket's position is the top middle of its tile.
    room.add(OBJ + "block_socket.tscn", "Socket", 0, 0, position=(528, 128),
             socket_id=n("tide_socket"),
             message="A DEEP RUMBLE... SOMEWHERE IN THE\nTEMPLE, A GATE SHUTS DOWN.")
    room.add(OBJ + "hint_sign.tscn", "Sign", 13, 2,
             message="A RUNE SOCKET. THE OLD BLOCK OF\nTHE TEMPLE BELONGS IN IT.")
    room.add(OBJ + "cracked_wall.tscn", "AlcoveWall", 0, 0, position=(560, 416),
             wall_id=n("tide_alcove_wall"),
             picture=room.res("res://assets/sprites/objects/cracked_tide_wall.png"),
             rubble_color=room.raw("Color(0.35, 0.7, 0.95, 1)"))
    room.add(OBJ + "chest.tscn", "BombBagChest", 19, 13, chest_id=n("tide_bomb_bag"),
             item_id=n("bomb_bag"))
    room.add(FOE + "shellback.tscn", "Shellback", 15, 6)
    room.add(FOE + "jellyfish.tscn", "Jelly1", 5, 12)
    room.add(FOE + "jellyfish.tscn", "Jelly2", 14, 11)
