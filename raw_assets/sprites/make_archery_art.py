"""Draws Rowan's archery targets and his quiver.

Run from the project folder:  python3 raw_assets/sprites/make_archery_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/archery_target.png  2 frames of 32 x 48 side by side:
                                             the target waiting, then the
                                             target hit, with an arrow in it
  assets/ui/icons/icon_quiver.png            10 x 10, the hunter's quiver

A round straw target with painted rings stands on a wooden easel. Its feet
are at the bottom middle of each frame.
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 32, 48
OUTLINE = (24, 16, 14, 255)
WOOD_DARK = (88, 52, 30, 255)
WOOD = (132, 82, 46, 255)
WOOD_LIGHT = (174, 116, 64, 255)
STRAW_DARK = (176, 136, 64, 255)
STRAW = (220, 184, 96, 255)
STRAW_LIGHT = (244, 220, 140, 255)
RED = (196, 48, 40, 255)
RED_DARK = (140, 30, 30, 255)
WHITE = (236, 230, 214, 255)
GOLD = (250, 200, 60, 255)
ARROW_SHAFT = (150, 104, 60, 255)
FEATHER = (230, 236, 240, 255)
FEATHER_DARK = (160, 172, 190, 255)
LEATHER_DARK = (96, 56, 34, 255)
LEATHER = (144, 88, 48, 255)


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


def line(img, x0, y0, x1, y1, color):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        put(img, round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps), color)


def draw_easel(img):
    # Two legs splayed out, and a third leg behind.
    for dx in (0, 1):
        line(img, 9 + dx, H - 2, 13 + dx, 22, WOOD)
        line(img, 22 + dx, H - 2, 18 + dx, 22, WOOD_DARK)
    line(img, 16, H - 6, 16, 26, WOOD_DARK)
    # A crossbar that holds the target.
    for x in range(8, 25):
        put(img, x, 34, WOOD_LIGHT)
        put(img, x, 35, WOOD_DARK)


def draw_target(img, hit):
    cx, cy, r = 16, 18, 12
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d > r + 0.3:
                continue
            if d > r - 2:
                color = STRAW_DARK if (x + y) % 3 else STRAW
            elif d > 8:
                color = WHITE
            elif d > 5.5:
                color = RED if x < cx + 3 else RED_DARK
            elif d > 3:
                color = WHITE
            else:
                color = GOLD
            put(img, x, y, color)
    # Straw sticking out of the rim.
    for x, y in [(5, 14), (4, 19), (27, 12), (28, 20), (10, 6), (22, 29)]:
        put(img, x, y, STRAW_LIGHT)
    if hit:
        # An arrow stuck near the middle, its feathers sticking out.
        line(img, 16, 18, 25, 9, OUTLINE)
        line(img, 17, 18, 26, 9, ARROW_SHAFT)
        for x, y in [(25, 6), (26, 7), (27, 8), (28, 9), (24, 7), (25, 8), (28, 10), (29, 10)]:
            put(img, x, y, FEATHER)
        for x, y in [(24, 6), (26, 6), (29, 9), (29, 11), (27, 9)]:
            put(img, x, y, FEATHER_DARK)
        # The target glows a little brighter round the hit.
        for x, y in [(15, 17), (16, 16), (17, 17), (16, 19), (15, 19), (17, 16)]:
            put(img, x, y, STRAW_LIGHT)


def draw_frame(hit):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw_easel(img)
    draw_target(img, hit)
    outline(img)
    return img


def draw_quiver_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    colors = {
        "O": OUTLINE,
        "L": LEATHER,
        "l": LEATHER_DARK,
        "F": FEATHER,
        "f": FEATHER_DARK,
        "R": RED,
        "W": ARROW_SHAFT,
    }
    picture = [
        ".F.F.F....",
        ".fFfFfF...",
        "..W.W.W...",
        ".OOOOOOO..",
        ".OLLLLlO..",
        ".ORRRRRO..",
        ".OLLLLlO..",
        ".OLLLLlO..",
        "..OLLlO...",
        "...OOO....",
    ]
    for y, row in enumerate(picture):
        for x, ch in enumerate(row):
            if ch in colors:
                put(img, x, y, colors[ch])
    return img


def main():
    sheet = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    for i in range(2):
        sheet.paste(draw_frame(i == 1), (i * W, 0))
    sheet.save(ROOT + "assets/sprites/objects/archery_target.png")
    draw_quiver_icon().save(ROOT + "assets/ui/icons/icon_quiver.png")
    print("Wrote archery_target.png, icon_quiver.png")


if __name__ == "__main__":
    main()
