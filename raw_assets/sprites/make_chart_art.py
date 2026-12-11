"""Draws Captain Vex's chart, the quest item Vex drops on the keep of
Blackgale Fort (src/entities/bosses/captain_vex.gd). Dark outline, lit from
the top left, like the other items.

Writes into <project folder> (normally "."), overwriting the old picture:

  assets/sprites/items/corsair_chart.png  20 x 16: an unrolled sheet of old
                                          parchment, curled at both ends,
                                          with a blue coast, a dotted path
                                          and a red X.
Needs Python 3 with Pillow. From the project folder:
    python3 raw_assets/sprites/make_chart_art.py .
Add a second path to also save an enlarged preview.
"""

import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import RED, SAND, SEA, WOOD  # noqa: E402

W = 20
H = 16
OUTLINE = (20, 14, 18, 255)


def rgba(c):
    return c if len(c) == 4 else (c[0], c[1], c[2], 255)


def put(img, x, y, color):
    if 0 <= x < W and 0 <= y < H:
        img.putpixel((x, y), rgba(color))


def main():
    root = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # The sheet: light parchment, a little darker towards the bottom right.
    for y in range(2, 14):
        for x in range(3, 17):
            shade = SAND[3] if x + y < 18 else SAND[2]
            put(img, x, y, shade)
    # The rolled ends: a roll on the left and one on the right, lit on top.
    for x0 in (1, 17):
        for y in range(1, 15):
            put(img, x0, y, SAND[2] if y < 5 else SAND[1])
            put(img, x0 + 1, y, SAND[3] if y < 5 else SAND[2])
        put(img, x0, 15, WOOD[1])
        put(img, x0 + 1, 15, WOOD[1])
    # A coast in blue along the top left, and the sea beyond it.
    for x, y in [(4, 3), (5, 3), (6, 3), (7, 3), (4, 4), (5, 4), (4, 5), (4, 6), (5, 6)]:
        put(img, x, y, SEA[3])
    for x, y in [(8, 3), (6, 4), (5, 5), (6, 5), (5, 7), (4, 7)]:
        put(img, x, y, SEA[2])
    # A little island in the bottom right, where the X is.
    for x, y in [(12, 10), (13, 10), (14, 10), (12, 11), (13, 11), (14, 11), (13, 12)]:
        put(img, x, y, SAND[1])
    # The dotted path from the coast to the island.
    for x, y in [(7, 6), (8, 7), (9, 8), (10, 8), (11, 9)]:
        put(img, x, y, WOOD[2])
    # The red X.
    for d in range(-1, 2):
        put(img, 13 + d, 10 + d, RED[2])
        put(img, 13 + d, 10 - d, RED[2])
    put(img, 13, 10, RED[1])
    # The outline round the whole sheet.
    src = img.copy()
    for y in range(H):
        for x in range(W):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in [(0, -1), (0, 1), (-1, 0), (1, 0)]:
                q = (x + dx, y + dy)
                if 0 <= q[0] < W and 0 <= q[1] < H and src.getpixel(q)[3]:
                    img.putpixel((x, y), OUTLINE)
                    break
    img.save(root + "assets/sprites/items/corsair_chart.png")
    print("Wrote assets/sprites/items/corsair_chart.png")
    if len(sys.argv) > 2:
        img.resize((W * 8, H * 8), Image.NEAREST).save(sys.argv[2])


if __name__ == "__main__":
    main()
