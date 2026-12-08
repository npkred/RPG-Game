"""Draws the bounty board of Meadow Village.

Run from the project folder:  python3 raw_assets/sprites/make_bounty_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/objects/bounty_board.png  48 x 56: a wooden notice board on
                                           two posts under a little shingle
                                           roof, with three notes pinned to it

The posts stand at the bottom of the picture, in the middle. The notes: a
written one, a "wanted" one with a sketch of an alien head crossed out in
red, and a small one with a gold coin.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 48, 56
OUTLINE = (20, 14, 18, 255)
WOOD_DARK = (84, 48, 30, 255)
WOOD = (128, 78, 44, 255)
WOOD_LIGHT = (170, 112, 62, 255)
ROOF_DARK = (92, 34, 34, 255)
ROOF = (138, 52, 46, 255)
ROOF_LIGHT = (180, 80, 64, 255)
PAPER_DARK = (196, 170, 120, 255)
PAPER = (232, 214, 170, 255)
PAPER_LIGHT = (250, 240, 210, 255)
INK = (70, 50, 46, 255)
RED = (190, 36, 40, 255)
RED_DARK = (120, 20, 28, 255)
GREEN = (110, 200, 60, 255)
GREEN_DARK = (50, 120, 36, 255)
GOLD = (240, 196, 70, 255)
GOLD_DARK = (176, 120, 30, 255)
GOLD_LIGHT = (255, 240, 170, 255)
PIN = (220, 220, 230, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, left, top, right, bottom, color):
    for y in range(top, bottom + 1):
        for x in range(left, right + 1):
            put(img, x, y, color)


def outline(img):
    """A dark ring round everything drawn so far."""
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src.getpixel((nx, ny))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break


def wood(x, left, right):
    side = (x - left) / max(1, right - left)
    if side < 0.3:
        return WOOD_LIGHT
    if side > 0.7:
        return WOOD_DARK
    return WOOD


def draw_posts(img):
    for left in (7, 36):
        for y in range(10, H - 1):
            for x in range(left, left + 5):
                put(img, x, y, wood(x, left, left + 4))
        for y in range(44, H - 2, 5):
            put(img, left + 2, y, WOOD_DARK)


def draw_roof(img):
    # Two slopes of shingles meeting over the middle.
    for y in range(2, 12):
        half = 8 + (y - 2) * 1.7
        for x in range(W):
            if abs(x - 23.5) > half:
                continue
            row = (y - 2) // 3
            color = ROOF_LIGHT if y % 3 == 0 else ROOF
            if (x + row * 2) % 5 == 0:
                color = ROOF_DARK
            if y == 11:
                color = ROOF_DARK
            put(img, x, y, color)
    # A ridge beam along the top.
    for x in range(16, 32):
        put(img, x, 2, WOOD_LIGHT)


def draw_board(img):
    rect(img, 3, 13, 44, 41, WOOD_DARK)
    for top in (14, 23, 32):
        for y in range(top, top + 8):
            for x in range(4, 44):
                color = WOOD_LIGHT if y == top else WOOD_DARK if y == top + 7 else WOOD
                put(img, x, y, color)
        # Knots and grain.
        for x in range(7 + top % 5, 42, 11):
            put(img, x, top + 3, WOOD_DARK)
            put(img, x + 1, top + 4, WOOD_DARK)
    # Nails at the corners of the frame.
    for x, y in ((5, 15), (42, 15), (5, 39), (42, 39)):
        put(img, x, y, PIN)


def paper(img, left, top, right, bottom):
    rect(img, left, top, right, bottom, PAPER)
    for x in range(left, right + 1):
        put(img, x, top, PAPER_LIGHT)
        put(img, x, bottom, PAPER_DARK)
    for y in range(top, bottom + 1):
        put(img, right, y, PAPER_DARK)
    # A dog-eared corner.
    put(img, right, bottom, WOOD)
    put(img, right - 1, bottom, PAPER_DARK)
    put(img, right, bottom - 1, PAPER_DARK)


def pin(img, x, y, color):
    put(img, x, y, color)
    put(img, x + 1, y, color)
    put(img, x, y + 1, RED_DARK if color == RED else WOOD_DARK)


def draw_notes(img):
    # A written note on the left.
    paper(img, 7, 17, 17, 31)
    for y in range(21, 30, 2):
        length = 7 if y != 27 else 4
        for x in range(9, 9 + length):
            if (x + y) % 4 != 0:
                put(img, x, y, INK)
    pin(img, 11, 18, RED)
    # The wanted note in the middle: an alien head, crossed out.
    paper(img, 19, 15, 31, 36)
    for x in range(21, 30):
        put(img, x, 18, INK)
    for y in range(21, 31):
        for x in range(21, 30):
            dx, dy = (x - 25) / 4.2, (y - 25.5) / 4.8
            if dx * dx + dy * dy <= 1.0:
                put(img, x, y, GREEN_DARK if dy > 0.45 or dx > 0.6 else GREEN)
    for x, y in ((23, 24), (27, 24)):
        put(img, x, y, INK)
        put(img, x, y + 1, INK)
    for i in range(10):
        put(img, 20 + i, 21 + i, RED)
        put(img, 21 + i, 21 + i, RED)
        put(img, 29 - i, 21 + i, RED)
        put(img, 30 - i, 21 + i, RED)
    for x in range(22, 29):
        put(img, x, 33, INK)
    pin(img, 24, 16, PIN)
    # A small note on the right with a gold coin: the reward.
    paper(img, 33, 19, 41, 30)
    for y in range(21, 28):
        for x in range(34, 41):
            dx, dy = x - 37, y - 24
            if dx * dx + dy * dy <= 7:
                put(img, x, y, GOLD_DARK if dx + dy > 1 else GOLD)
    put(img, 36, 23, GOLD_LIGHT)
    put(img, 37, 24, GOLD_DARK)
    for x in range(35, 40):
        put(img, x, 29, INK)
    pin(img, 37, 19, RED)


def main():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw_posts(img)
    draw_board(img)
    draw_roof(img)
    draw_notes(img)
    outline(img)
    img.save(ROOT + "assets/sprites/objects/bounty_board.png")
    print("Wrote bounty_board.png")


if __name__ == "__main__":
    main()
