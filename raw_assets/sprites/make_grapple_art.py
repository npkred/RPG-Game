"""Draws the corsair grapple: its icon, the hook seen flying, and the
mooring post it catches on (src/entities/player/hero_grapple.gd,
src/entities/objects/grapple_post.gd). Dark outline, lit from the top left,
like the other items.

Writes into <project folder> (normally "."), overwriting the old pictures:

  assets/ui/icons/icon_grapple.png         10 x 10: a three-pronged iron hook
                                           with its rope (HUD, ITEMS page,
                                           Controls menu).
  assets/sprites/items/grapple_hook.png    10 x 8: the hook as it flies,
                                           prongs to the right (the game
                                           turns it the way it flies).
  assets/sprites/objects/grapple_post.png  20 x 40: a stout wooden mooring
                                           post with a rope wound round it and
                                           an iron ring near the top, standing
                                           on a little stone footing.
  assets/sprites/items/long_chain.png      16 x 14: the long chain from the
                                           Smugglers' Grotto, a coil of iron
                                           links with the hook on top (it
                                           lies in the hoard chamber).
Needs Python 3 with Pillow. From the project folder:
    python3 raw_assets/sprites/make_grapple_art.py .
Add a second path (a folder) to also save enlarged previews there.
"""

import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import GREY, SAND, WOOD  # noqa: E402

OUTLINE = (20, 14, 18, 255)
IRON = [(58, 62, 84, 255), (98, 106, 136, 255), (150, 160, 190, 255), (214, 222, 240, 255)]
ROPE = [(150, 112, 66, 255), (204, 164, 102, 255), (238, 210, 150, 255)]


def rgba(c):
    return c if len(c) == 4 else (c[0], c[1], c[2], 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), rgba(color))


def outline(img):
    """A dark line round every filled shape (four neighbours)."""
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in [(0, -1), (0, 1), (-1, 0), (1, 0)]:
                qx, qy = x + dx, y + dy
                if 0 <= qx < img.width and 0 <= qy < img.height and src.getpixel((qx, qy))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break


ICON = [
    "..........",
    "....LM.R..",
    "....LMRr..",
    "....LM.R..",
    ".L..LM..M.",
    ".L..LM..M.",
    ".LL.LM.MD.",
    "..LLLMMD..",
    "....LD....",
    "..........",
]


def draw_icon():
    colors = {"L": IRON[3], "M": IRON[2], "D": IRON[1], "R": ROPE[2], "r": ROPE[0]}
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    for y, row in enumerate(ICON):
        for x, letter in enumerate(row):
            if letter in colors:
                put(img, x, y, colors[letter])
    outline(img)
    return img


def draw_hook():
    img = Image.new("RGBA", (10, 8), (0, 0, 0, 0))
    # The shank along the middle, lit on top.
    for x in range(1, 7):
        put(img, x, 3, IRON[2] if x < 5 else IRON[3])
        put(img, x, 4, IRON[1])
    put(img, 0, 3, ROPE[1])
    put(img, 0, 4, ROPE[0])
    # The point.
    put(img, 7, 3, IRON[3])
    put(img, 7, 4, IRON[2])
    put(img, 8, 3, IRON[2])
    # Two prongs curling back, up and down.
    for x, y in [(6, 2), (5, 1), (4, 1)]:
        put(img, x, y, IRON[2])
    for x, y in [(6, 5), (5, 6), (4, 6)]:
        put(img, x, y, IRON[1])
    put(img, 3, 1, IRON[3])
    put(img, 3, 6, IRON[0])
    outline(img)
    return img


def draw_post():
    w, h = 20, 40
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # The stone footing at the bottom.
    for y in range(33, 39):
        for x in range(3, 17):
            if (y == 33 or y == 38) and x in (3, 16):
                continue
            shade = GREY[2] if y < 35 else GREY[1]
            if x > 12:
                shade = GREY[1] if y < 35 else GREY[0]
            put(img, x, y, shade)
    for x in range(4, 12):
        put(img, x, 33, GREY[3])
    # The post: a round log, lit on the left, dark on the right.
    for y in range(4, 35):
        for x in range(5, 15):
            if x < 7:
                shade = WOOD[3]
            elif x < 11:
                shade = WOOD[2]
            elif x < 13:
                shade = WOOD[1]
            else:
                shade = WOOD[0]
            put(img, x, y, shade)
    # The grain: a few dark lines down the log.
    for y in range(6, 33, 5):
        put(img, 8, y, WOOD[1])
        put(img, 8, y + 1, WOOD[1])
        put(img, 11, y + 2, WOOD[0])
    # The cut top, seen from above: rings.
    for x in range(6, 14):
        put(img, x, 3, SAND[2])
        put(img, x, 4, SAND[1])
    for x in range(7, 13):
        put(img, x, 2, SAND[3])
    put(img, 9, 3, SAND[1])
    put(img, 10, 3, SAND[1])
    # The rope wound round the middle.
    for y in (20, 22, 24):
        for x in range(5, 15):
            put(img, x, y, ROPE[2] if x < 8 else ROPE[1] if x < 12 else ROPE[0])
    for y in (21, 23):
        for x in range(5, 15):
            put(img, x, y, ROPE[1] if x < 10 else ROPE[0])
    # The iron band and its ring near the top: the hook catches here.
    for x in range(5, 15):
        put(img, x, 8, IRON[2] if x < 9 else IRON[1])
        put(img, x, 9, IRON[1] if x < 9 else IRON[0])
    for x, y in [(14, 7), (15, 6), (16, 6), (17, 7), (17, 8), (17, 9), (16, 10), (15, 10)]:
        put(img, x, y, IRON[2] if y < 8 else IRON[1])
    put(img, 16, 7, (0, 0, 0, 0))
    put(img, 15, 6, IRON[3])
    outline(img)
    return img


def draw_chain():
    """A coil of iron links, seen from above and a little in front, with a
    hook resting on top."""
    import math
    w, h = 16, 14
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # Three loops of the coil, the lowest the widest; the links alternate
    # light and dark so they read as links, not as a ring.
    for cy, rx, ry in [(9.5, 6.5, 3.2), (8.0, 5.2, 2.6), (6.6, 3.8, 2.0)]:
        steps = 64
        for i in range(steps):
            a = 2 * math.pi * i / steps
            x = int(round(7.5 + rx * math.cos(a)))
            y = int(round(cy + ry * math.sin(a)))
            link = (i // 4) % 2
            front = math.sin(a) > 0
            if front:
                color = IRON[3] if link == 0 else IRON[1]
            else:
                color = IRON[2] if link == 0 else IRON[0]
            put(img, x, y, color)
    # The hook on top of the coil, prongs up.
    for x, y in [(7, 5), (7, 4), (7, 3), (7, 2)]:
        put(img, x, y, IRON[2])
    for x, y in [(6, 2), (5, 1), (8, 2), (9, 1)]:
        put(img, x, y, IRON[3])
    put(img, 7, 1, IRON[3])
    outline(img)
    return img


def main():
    root = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
    pictures = {
        "assets/ui/icons/icon_grapple.png": draw_icon(),
        "assets/sprites/items/grapple_hook.png": draw_hook(),
        "assets/sprites/objects/grapple_post.png": draw_post(),
        "assets/sprites/items/long_chain.png": draw_chain(),
    }
    for path, img in pictures.items():
        img.save(root + path)
        print("Wrote " + path)
        if len(sys.argv) > 2:
            name = os.path.basename(path)
            img.resize((img.width * 8, img.height * 8), Image.NEAREST).save(
                os.path.join(sys.argv[2], name))


if __name__ == "__main__":
    main()
