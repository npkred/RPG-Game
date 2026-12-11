"""Draws the fire wave that Cinderhulk's fist sends along the ground in the
Ember Temple: a low tongue of flame, 24 x 16, its foot on the bottom row.

Run from the project folder:  python3 raw_assets/sprites/make_ember_wave_art.py
Needs Python 3 with Pillow, and island_art.py next to this script (the
palette's colours by name). Writes assets/sprites/weapons/ground_wave.png
(used by src/entities/projectiles/ground_wave.tscn), overwriting it.
"""

import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import CLEAR, INK, ORANGE, RED, YELLOW  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
W, H = 24, 16


def wave():
    img = Image.new("RGBA", (W, H), CLEAR)
    px = img.load()
    # Flame heights along the wave: a low mound with tongues of flame.
    tongues = {4: 2, 7: 3, 11: 4, 12: 3, 16: 3, 19: 2}
    tops = {}
    for x in range(2, 22):
        centre = 1.0 - abs(x - 11.5) / 10.5
        lick = max(tongues.get(x, 0), tongues.get(x - 1, 0) - 2, tongues.get(x + 1, 0) - 2)
        tops[x] = max(14 - round(8 * centre ** 0.7) - lick, 1)
    for x, top in tops.items():
        for y in range(top, 15):
            depth = (y - top) / max(15 - top, 1)
            if depth < 0.2:
                colour = RED[2]
            elif depth < 0.45:
                colour = ORANGE[1]
            elif depth < 0.75:
                colour = ORANGE[2]
            else:
                colour = YELLOW[0]
            px[x, y] = colour
    # A white-hot heart low in the middle, and embers flying off the top.
    for x in range(9, 15):
        px[x, 13] = YELLOW[1]
    for x, y in ((5, 5), (18, 4), (9, 3), (14, 1)):
        px[x, y] = ORANGE[2]
    for x in range(1, 23):
        px[x, 15] = RED[1]
    outline(img)
    return img


def outline(img):
    """A dark line round everything drawn, inside the picture."""
    px = img.load()
    filled = {(x, y) for y in range(H) for x in range(W) if px[x, y][3] > 0}
    for y in range(H):
        for x in range(W):
            if (x, y) in filled:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) in filled and px[x + dx, y + dy] != INK[0]:
                    px[x, y] = INK[0]
                    break


def main():
    path = os.path.join(ROOT, "assets", "sprites", "weapons", "ground_wave.png")
    wave().save(path)
    print("Wrote", os.path.normpath(path))


if __name__ == "__main__":
    main()
