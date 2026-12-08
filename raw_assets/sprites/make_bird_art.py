"""Draws the little birds that peck about in the outdoor areas.

Run from the project folder:  python3 raw_assets/sprites/make_bird_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/effects/birds.png  40 x 24: frames of 8 x 8, five across
                                    (standing, hopping, pecking, flying with
                                    the wings up, flying with the wings down),
                                    one row for each kind of bird (a sparrow,
                                    a robin, a bluebird)

The birds face right; the game flips them to face left. Their feet are on
the bottom row of each frame. src/effects/birds.gd draws them.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
SIZE = 8

# o outline, b back, w wing, c chest, k beak, e eye, l legs.
FRAMES = [
    [  # standing
        "....ooo.",
        "...obbeo",
        "...obbbk",
        ".oowbbco",
        "owwwbcco",
        ".owwccco",
        "..ooooo.",
        "...l.l..",
    ],
    [  # hopping: the feet off the ground
        "....ooo.",
        "...obbeo",
        "...obbbk",
        ".oowbbco",
        "owwwbcco",
        ".owwccco",
        "..ooooo.",
        "........",
    ],
    [  # pecking: the head down
        "........",
        "........",
        "..oooo..",
        ".owwbboo",
        "owwwbbbe",
        ".owwccok",
        "..oooooo",
        "...l.l..",
    ],
    [  # flying, the wings up
        "o.....o.",
        "wo...ow.",
        ".wo.ow..",
        "..wwobeo",
        ".owbbbbk",
        "owwbccco",
        ".ooooooo",
        "........",
    ],
    [  # flying, the wings down
        "........",
        "....oooo",
        "...obbeo",
        ".oowbbbk",
        "owwwbcco",
        "ow.wooo.",
        "o..wo...",
        "...o....",
    ],
]

KINDS = [
    # a sparrow, a robin and a bluebird
    {"b": (150, 108, 68), "w": (98, 68, 44), "c": (222, 202, 168), "k": (80, 62, 46)},
    {"b": (112, 92, 82), "w": (80, 62, 56), "c": (232, 112, 58), "k": (240, 190, 70)},
    {"b": (78, 128, 212), "w": (48, 84, 160), "c": (238, 228, 214), "k": (46, 44, 54)},
]
COMMON = {"o": (30, 22, 26), "e": (12, 8, 14), "l": (214, 146, 78)}


def main():
    img = Image.new("RGBA", (SIZE * len(FRAMES), SIZE * len(KINDS)), (0, 0, 0, 0))
    for row, colours in enumerate(KINDS):
        for column, frame in enumerate(FRAMES):
            for y, line in enumerate(frame):
                for x, ch in enumerate(line):
                    if ch == ".":
                        continue
                    colour = colours.get(ch) or COMMON[ch]
                    img.putpixel((column * SIZE + x, row * SIZE + y), colour + (255,))
    img.save(ROOT + "assets/sprites/effects/birds.png")
    print("Wrote birds.png")


if __name__ == "__main__":
    main()
