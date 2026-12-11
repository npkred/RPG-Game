"""The Eye of the Storm: the end of the story (docs/STORY.md, chapter 7).

Once Captain Vex is beaten, a boat at the end of the Blackgale jetty rows out
into the heart of the storm. It lands at a short jetty on the south side of
a ring of sand and rock, an island no bigger than a village green (wider
than it is long, so that the fight stays on the screen). In the middle of
the ring the sea turns round and round in a shallow whirlpool:
Thalassor the Tidewyrm sleeps under it and rises when the hero comes near.
See src/entities/bosses/thalassor.gd for how it fights. Rocks on the ring
give cover from its water orbs; pots hide hearts.

Once the storm is broken (storm_broken) the sea here is calm: the room gets
a new name and music (the RoomChange node "Calm"), and the rain stops.
"""

FILE = "src/world/overworld/eye_of_the_storm_top.tscn"
NODE = "EyeOfTheStormTop"
OBJ = "res://src/entities/objects/"
ROCK = "res://src/world/overworld/blackgale_rock_top.tscn"

MAP = """
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~RRRRRR~~~~RRRRRRR~~~~~
~~~~RRRRR.o..RRRRRR....RRRR~~~
~~~RR..u..................RR~~
~~R..................s.....R~~
~R...o..................o...R~
~R.........wwwwwwww.........R~
~R.......wwwwwwwwwwww.......R~
~R.......wwwwwwwwwwww.....u.R~
~R.......wwwwwwwwwwww.......R~
~w.........wwwwwwww.........w~
~w..o....................o..w~
~ww.........s..............ww~
~~www.............d......www~~
~~~~wwwwwwwwww||wwwwwwwwww~~~~
~~~~~~~wwwwwww||wwwwww~~~~~~~~
~~~~~~~~~~~~~a||~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
"""


def build(room):
    room.map(MAP)
    room.props = {
        "display_name": "THE EYE OF THE STORM",
        "water_kind": "deep",
        "background_color": room.raw("Color(0.08, 0.1, 0.18, 1)"),
        "music": room.res("res://assets/audio/music/final_boss_theme.ogg"),
        "outdoors": True,
        "stormy": True,
    }
    room.node("Calm", "Node", script=room.res("res://src/world/room_change.gd"),
              new_name="THE CALM EYE",
              new_music=room.res("res://assets/audio/music/beach_theme.ogg"))
    room.entry("Boat", 14.5, 16)
    n = room.name_value
    room.add(OBJ + "row_boat.tscn", "BoatHome", 0, 0, position=(520, 528),
             picture=room.res("res://assets/sprites/objects/row_boat.png"),
             target_room=ROCK, target_entry=n("Storm"))
    room.add(OBJ + "hint_sign.tscn", "Sign", 12, 13,
             message="NO SHIP COMES BACK FROM THE EYE.\nTURN AROUND, SAILOR.",
             later_if=n("storm_broken"),
             later_message="SOMEONE HAS SCRATCHED OUT THE OLD WORDS:\n"
             "THE EYE IS CALM. HYDRA BROKE THE STORM.")
    for i, (x, y) in enumerate([(3, 6), (26, 6), (3, 10), (26, 10)]):
        room.add(OBJ + "pot.tscn", "Pot%d" % (i + 1), x, y, heart_chance=0.6)
    room.add("res://src/entities/bosses/thalassor.tscn", "Thalassor", 14.5, 8)
