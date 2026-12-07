"""Draws the platforms of the Old Mine, Doran's lucky pickaxe and his charm.

Run from the project folder:  python3 raw_assets/sprites/make_mine_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/mine_lift.png        64 x 16, a wooden lift platform
                                              with iron bands and a chain ring
                                              at each end
  assets/sprites/objects/crumbling_plank.png  32 x 16, a rotten, cracked plank
  assets/sprites/items/lucky_pickaxe.png      20 x 18, Doran's pickaxe with a
                                              gold band (a quest item)
  assets/ui/icons/icon_lucky_charm.png        10 x 10, a gold nugget on a red
                                              cord (his reward)

The top edge of the two platforms is the surface the hero stands on.
"""

import random
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (20, 14, 12, 255)
WOOD_DARK = (88, 54, 32, 255)
WOOD = (132, 86, 50, 255)
WOOD_LIGHT = (176, 124, 76, 255)
ROT_DARK = (64, 52, 40, 255)
ROT = (98, 82, 60, 255)
ROT_LIGHT = (134, 116, 86, 255)
IRON_DARK = (56, 60, 72, 255)
IRON = (104, 110, 126, 255)
IRON_LIGHT = (168, 176, 192, 255)
MOSS = (86, 120, 60, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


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


def planks(img, x0, x1, y0, y1, colors, rng, board=8):
    """Boards side by side, lit along the top, with grain and nail heads."""
    dark, mid, light = colors
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            color = light if y == y0 else dark if y >= y1 - 1 else mid
            if (x - x0) % board == 0:
                color = dark
            elif rng.random() < 0.08:
                color = dark
            put(img, x, y, color)


def draw_lift():
    rng = random.Random(81)
    img = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    planks(img, 1, 62, 1, 8, (WOOD_DARK, WOOD, WOOD_LIGHT), rng)
    # Two iron bands across the boards, and the frame under them.
    for bx in (8, 54):
        for y in range(1, 9):
            put(img, bx, y, IRON_LIGHT if y == 1 else IRON)
            put(img, bx + 1, y, IRON_DARK)
    for x in range(3, 61):
        put(img, x, 9, IRON_DARK)
        put(img, x, 10, IRON)
    # Braces down to a hook under the middle, and a ring at each end.
    for i in range(5):
        put(img, 20 + i * 2, 11 + i // 2, IRON_DARK)
        put(img, 43 - i * 2, 11 + i // 2, IRON_DARK)
    for x, y in [(30, 13), (31, 13), (32, 13), (33, 13), (31, 14), (32, 14)]:
        put(img, x, y, IRON)
    for cx in (3, 60):
        for dx, dy in [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]:
            put(img, cx + dx, 12 + dy, IRON_LIGHT if dy < 0 else IRON)
    # Nail heads.
    for x in range(4, 62, 8):
        put(img, x, 3, IRON_LIGHT)
        put(img, x, 6, IRON_DARK)
    outline(img)
    return img


def draw_plank():
    rng = random.Random(82)
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    planks(img, 1, 30, 1, 9, (ROT_DARK, ROT, ROT_LIGHT), rng, board=10)
    # A jagged crack through the middle, and splinters hanging below.
    crack = [(15, 1), (15, 2), (16, 3), (16, 4), (15, 5), (15, 6), (16, 7), (16, 8), (17, 9)]
    for x, y in crack:
        put(img, x, y, OUTLINE)
    for x, y in [(6, 4), (7, 5), (24, 3), (25, 4), (25, 5)]:
        put(img, x, y, ROT_DARK)
    for x, length in [(4, 3), (11, 2), (21, 4), (27, 2)]:
        for y in range(10, 10 + length):
            put(img, x, y, ROT_DARK if y % 2 else ROT)
    # Moss creeping over the ends.
    for x, y in [(1, 1), (2, 1), (3, 1), (1, 2), (29, 1), (30, 1), (30, 2)]:
        put(img, x, y, MOSS)
    outline(img)
    return img


def draw_pickaxe():
    img = Image.new("RGBA", (20, 18), (0, 0, 0, 0))
    # The handle, from the bottom left up to the head.
    for i in range(13):
        x, y = 2 + i, 16 - i
        put(img, x, y, WOOD_LIGHT)
        put(img, x + 1, y, WOOD)
        put(img, x + 1, y + 1, WOOD_DARK)
    # A gold band near the head.
    for x, y in [(11, 7), (12, 7), (12, 6), (13, 6), (11, 8), (13, 7)]:
        put(img, x, y, (236, 190, 60, 255))
    # The iron head: a curved bar across the top of the handle.
    for i in range(-7, 7):
        x = 13 + i
        y = 2 + (i * i) // 12
        put(img, x, y, IRON_LIGHT if i < 0 else IRON)
        put(img, x, y + 1, IRON_DARK)
    outline(img)
    return img


def draw_charm():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    cord = (190, 50, 60, 255)
    for x, y in [(2, 0), (3, 1), (4, 2), (7, 0), (6, 1), (5, 2)]:
        put(img, x, y, cord)
    gold = {"G": (236, 190, 60, 255), "g": (184, 130, 22, 255), "W": (255, 240, 170, 255)}
    nugget = ["..GG..", ".GWGg.", "GGGGgg", "GGGggg", ".Gggg.", "..gg.."]
    for y, row in enumerate(nugget):
        for x, ch in enumerate(row):
            if ch in gold:
                put(img, 2 + x, 3 + y, gold[ch])
    outline(img)
    return img


def main():
    draw_lift().save(ROOT + "assets/sprites/objects/mine_lift.png")
    draw_plank().save(ROOT + "assets/sprites/objects/crumbling_plank.png")
    draw_pickaxe().save(ROOT + "assets/sprites/items/lucky_pickaxe.png")
    draw_charm().save(ROOT + "assets/ui/icons/icon_lucky_charm.png")
    print("Wrote mine_lift.png, crumbling_plank.png, lucky_pickaxe.png, icon_lucky_charm.png")


if __name__ == "__main__":
    main()
