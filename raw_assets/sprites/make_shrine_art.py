"""Draws the pieces of the old shrine puzzle: the stone block the hero pushes
and the rune socket it locks into.

Run from the project folder:  python3 raw_assets/sprites/make_shrine_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/push_block.png    32 x 40, a carved sandstone block: its
                                           top face (8 px) and its front (32 px)
  assets/sprites/objects/block_socket.png  2 frames of 32 x 32 side by side:
                                           an empty socket, then one with a
                                           block locked in
"""

import math
import random
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (24, 22, 30, 255)
STONE_DARK = (86, 88, 100, 255)
STONE = (124, 126, 138, 255)
STONE_LIGHT = (166, 168, 178, 255)
STONE_TOP = (188, 190, 198, 255)
MOSS = (88, 136, 64, 255)
MOSS_LIGHT = (130, 176, 84, 255)
RUNE = (110, 230, 255, 255)
RUNE_DIM = (60, 130, 170, 255)
HOLE = (20, 18, 26, 255)
RIM = (70, 70, 82, 255)
# The block is warm sandstone, so it stands out on the grey shrine floor.
SAND_DARK = (128, 92, 60, 255)
SAND = (176, 134, 88, 255)
SAND_LIGHT = (214, 176, 122, 255)
SAND_TOP = (236, 208, 156, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rune(img, ox, oy, color):
    """A small carved rune: a diamond with a line through it, 9 px wide."""
    for i in range(5):
        put(img, ox + 4 - i, oy + i, color)
        put(img, ox + 4 + i, oy + i, color)
        put(img, ox + 4 - i, oy + 8 - i, color)
        put(img, ox + 4 + i, oy + 8 - i, color)
    for y in range(2, 7):
        put(img, ox + 4, oy + y, color)


def draw_block():
    rng = random.Random(3)
    img = Image.new("RGBA", (32, 40), (0, 0, 0, 0))
    for y in range(40):
        for x in range(32):
            edge = x in (0, 31) or y in (0, 39)
            if edge:
                put(img, x, y, OUTLINE)
            elif y < 8:
                put(img, x, y, SAND_TOP if y > 1 else SAND_LIGHT)
            elif y == 8:
                put(img, x, y, OUTLINE)
            else:
                # Front face, lit from the left, with a little speckle.
                color = SAND_LIGHT if x < 4 else SAND_DARK if x > 27 or y > 35 else SAND
                if rng.random() < 0.06:
                    color = SAND_DARK
                put(img, x, y, color)
    # A carved frame and a rune on the front.
    for x in range(5, 27):
        put(img, x, 12, SAND_DARK)
        put(img, x, 34, SAND_LIGHT)
    for y in range(12, 35):
        put(img, 5, y, SAND_DARK)
        put(img, 26, y, SAND_LIGHT)
    rune(img, 11, 18, RUNE)
    # Moss creeping over the top edge and down the left side.
    for x, y in [(2, 2), (3, 2), (4, 3), (3, 3), (2, 4), (24, 6), (25, 6), (26, 5), (1, 9),
                 (1, 10), (2, 10), (1, 11), (1, 20), (1, 21), (2, 21)]:
        put(img, x, y, MOSS)
    for x, y in [(3, 1), (25, 5), (2, 9)]:
        put(img, x, y, MOSS_LIGHT)
    return img


def draw_socket(filled):
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    for y in range(32):
        for x in range(32):
            d = max(abs(x - 15.5), abs(y - 15.5))
            if d > 15:
                continue
            if d > 14:
                put(img, x, y, OUTLINE)
            elif d > 11:
                # A worn stone rim, lighter on the top-left.
                put(img, x, y, STONE_LIGHT if x + y < 31 else RIM)
            elif d > 10:
                put(img, x, y, OUTLINE)
            elif filled:
                put(img, x, y, SAND_TOP if y < 22 else SAND)
            else:
                # A dark pit, a little lighter at the far edge.
                put(img, x, y, (34, 30, 44, 255) if y < 8 else HOLE)
    # Glowing runes in the four corners of the rim.
    for cx, cy in [(2, 2), (28, 2), (2, 28), (28, 28)]:
        for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
            put(img, cx + dx, cy + dy, RUNE if filled else RUNE_DIM)
    if filled:
        rune(img, 11, 11, RUNE)
    return img


def main():
    draw_block().save(ROOT + "assets/sprites/objects/push_block.png")
    sheet = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    sheet.paste(draw_socket(False), (0, 0))
    sheet.paste(draw_socket(True), (32, 0))
    sheet.save(ROOT + "assets/sprites/objects/block_socket.png")
    print("Wrote push_block.png and block_socket.png")


if __name__ == "__main__":
    main()
