"""Draws the rowing boat tied up at the docks of the Starfall Isles.

Run from anywhere:  python3 raw_assets/sprites/make_boat_art.py
Needs Pillow. Writes assets/sprites/objects/row_boat.png: two 48 x 72
pictures side by side, the boat seen from above with its bow to the south,
rocking a little on the water (src/entities/objects/row_boat.gd shows them
in turn, centred on the boat's position).

Every colour is one of the shared palette (raw_assets/palette/).
"""

import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import INK, RED, SEA, WOOD, YELLOW  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "sprites", "objects"))
W, H = 48, 72


def hull_half_width(y, top, bottom):
    """Half the width of the hull at row y: a blunt stern at the top and a
    pointed bow at the bottom."""
    t = (y - top) / (bottom - top)
    if t < 0 or t > 1:
        return -1
    if t < 0.12:
        return 12 + t / 0.12 * 5
    if t < 0.55:
        return 17
    return 17 * math.cos((t - 0.55) / 0.45 * math.pi / 2) ** 0.8


def draw(frame):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    cx = W // 2
    top, bottom = 6 + frame, 66 + frame
    # Ripples round the hull.
    for y in range(H):
        hw = hull_half_width(y, top - 3, bottom + 4)
        if hw < 0:
            continue
        for x in (int(cx - hw - 2), int(cx + hw + 1)):
            if 0 <= x < W and (y + frame * 3) % 7 < 4:
                px[x, y] = SEA[5]
    # Shadow on the water, then the hull.
    for y in range(H):
        hw = hull_half_width(y - 3, top, bottom)
        for x in range(W):
            if hw >= 0 and abs(x + 0.5 - cx - 2) <= hw:
                px[x, y] = SEA[1]
    for y in range(H):
        hw = hull_half_width(y, top, bottom)
        if hw < 0:
            continue
        for x in range(W):
            d = abs(x + 0.5 - cx)
            if d > hw:
                continue
            if d > hw - 1.5:
                c = INK[0]
            elif d > hw - 4:
                # The gunwale: lit on the left, red paint below it.
                c = WOOD[3] if x < cx else WOOD[2]
            elif d > hw - 5.5:
                c = RED[1] if x < cx else RED[0]
            else:
                # Planks on the floor, running bow to stern.
                c = WOOD[1] if (x - cx) % 5 == 0 else WOOD[2]
                if (y - top) % 13 == 0 and (x - cx) % 5 != 0:
                    c = WOOD[1]
            px[x, y] = c
    # Two seats across the boat, and the bow's stem.
    for sy in (top + 18, top + 36):
        hw = int(hull_half_width(sy, top, bottom)) - 2
        for x in range(cx - hw, cx + hw + 1):
            px[x, sy] = WOOD[3]
            px[x, sy + 1] = WOOD[3]
            px[x, sy + 2] = WOOD[0]
    for y in range(bottom - 9, bottom - 1):
        px[cx, y] = WOOD[3]
    # The oars rest along the seats, blades out over the water.
    for side in (-1, 1):
        for i in range(26):
            x = cx + side * (6 + i // 3)
            y = top + 14 + i
            if 0 <= x < W and 0 <= y < H:
                px[x, y] = WOOD[3] if side < 0 else WOOD[2]
        bx = cx + side * 15
        for dy in range(5):
            for dx in range(-1, 2):
                x, y = bx + dx + side, top + 38 + dy
                if 0 <= x < W:
                    px[x, y] = YELLOW[0] if dx < 1 else WOOD[2]
    # The mooring rope from the bow ring.
    px[cx, top + 1] = YELLOW[1]
    for i in range(5):
        px[cx + (i % 2), top - 1 - i] = WOOD[3]
    return img


def main():
    sheet = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    for f in range(2):
        sheet.paste(draw(f), (W * f, 0))
    path = os.path.join(OUT, "row_boat.png")
    sheet.save(path)
    print("wrote", path)


if __name__ == "__main__":
    main()
