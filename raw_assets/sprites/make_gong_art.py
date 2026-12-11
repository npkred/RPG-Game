"""Draws the great gong of the Champion's Trial
(src/entities/objects/champion_gong.gd), in the Champion's Ring. Dark
outline, lit from the top left, like the other objects.

Writes into <project folder> (normally "."), overwriting the old picture:

  assets/sprites/objects/champion_gong.png  128 x 72: two frames of 64 x 72.
                                            Two carved posts of driftwood
                                            with a crossbar, and a bronze
                                            gong hung from two ropes, a sun
                                            on its face. Frame 1: at rest.
                                            Frame 2: just struck, the gong
                                            swung a little and shining, with
                                            rings of sound round it. The
                                            posts stand on the bottom row.
Needs Python 3 with Pillow. From the project folder:
    python3 raw_assets/sprites/make_gong_art.py .
Add a second path to also save an enlarged preview.
"""

import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import GREY, ORANGE, RED, WOOD, YELLOW  # noqa: E402

W = 64
H = 72
OUTLINE = (20, 14, 18, 255)
BRONZE = [(110, 58, 30), (168, 96, 40), (214, 146, 58), (240, 196, 98), (255, 236, 170)]
ROPE = (196, 160, 104)
ROPE_DARK = (130, 98, 60)


def rgba(c):
    return c if len(c) == 4 else (c[0], c[1], c[2], 255)


def put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), rgba(c))


def rect(img, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, c)


def outline(img):
    """A dark line round everything drawn so far."""
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if src.getpixel((x, y))[3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height:
                    if src.getpixel((nx, ny))[3] != 0:
                        img.putpixel((x, y), OUTLINE)
                        break


def post(img, x0):
    """A carved post of driftwood 6 pixels wide, from the crossbar down."""
    for y in range(10, H - 1):
        for x in range(x0, x0 + 6):
            shade = WOOD[3] if x == x0 else (WOOD[1] if x == x0 + 5 else WOOD[2])
            # Grain: a darker streak now and then.
            if (y * 7 + x * 3) % 11 == 0:
                shade = WOOD[1]
            put(img, x, y, shade)
    # Carved bands near the top and the foot.
    for y in (16, 17, H - 8, H - 7):
        for x in range(x0, x0 + 6):
            put(img, x, y, WOOD[0] if y % 2 else WOOD[1])
    # A little sun carved on each post.
    for x in range(x0 + 1, x0 + 5):
        put(img, x, 26, YELLOW[0] if x in (x0 + 2, x0 + 3) else ORANGE[1])
    put(img, x0 + 2, 25, ORANGE[2])
    put(img, x0 + 3, 27, ORANGE[0])
    # The foot spreads a little.
    rect(img, x0 - 1, H - 4, x0 + 6, H - 2, WOOD[1])
    rect(img, x0 - 1, H - 4, x0 + 6, H - 4, WOOD[2])


def crossbar(img):
    rect(img, 3, 6, W - 4, 11, WOOD[2])
    rect(img, 3, 6, W - 4, 6, WOOD[3])
    rect(img, 3, 11, W - 4, 11, WOOD[1])
    # Its ends curl up like the prow of a boat.
    for x0, step in ((3, -1), (W - 4, 1)):
        put(img, x0 + step, 5, WOOD[2])
        put(img, x0 + 2 * step, 4, WOOD[3])
        put(img, x0 + step, 6, WOOD[2])
    # Red cloth wound round the middle.
    for x in range(28, 36):
        rect(img, x, 6, x, 11, RED[2] if x % 3 else RED[1])


def gong(img, cx, cy, shine):
    """The bronze disc, 32 pixels across: a dark rim, a groove, a raised boss
    in the middle and a sun of twelve rays round it."""
    r = 15.8
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d > r:
                continue
            # Lit from the top left: brighter that way, darker away from it.
            light = (-dx * 0.55 - dy * 0.8) / r
            level = 2.2 + light * 1.3 + shine
            if d > r - 2.2:
                # The rim, turned back: lit on the far side.
                level = 1.4 - light * 0.9 + shine * 0.6
            elif r - 6.2 < d <= r - 5.0:
                level -= 1.0
            put(img, x, y, BRONZE[max(0, min(4, int(round(level))))])
    ray = RED[0] if shine < 0.5 else ORANGE[0]
    for i in range(12):
        a = i * math.tau / 12 - math.pi / 2
        reach = 9.6 if i % 2 == 0 else 8.0
        t = 5.4
        while t <= reach:
            put(img, int(math.floor(cx + math.cos(a) * t)), int(math.floor(cy + math.sin(a) * t)), ray)
            t += 0.5
    for y in range(int(cy) - 6, int(cy) + 6):
        for x in range(int(cx) - 6, int(cx) + 6):
            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d <= 4.4:
                light = (-dx * 0.55 - dy * 0.8) / 4.4
                level = 2.3 + light * 1.6 + shine
                put(img, x, y, BRONZE[max(0, min(4, int(round(level))))])
            elif d <= 5.2:
                put(img, x, y, ray)
    put(img, int(cx) - 2, int(cy) - 2, BRONZE[4])
    put(img, int(cx) - 1, int(cy) - 3, BRONZE[4])


def frame(struck):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    post(img, 6)
    post(img, W - 12)
    crossbar(img)
    outline(img)
    # The gong hangs from two ropes; struck, it has swung a pixel or two.
    cx = W / 2 + (2 if struck else 0)
    cy = 32
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for x0 in (int(cx) - 8, int(cx) + 7):
        for y in range(12, 20):
            put(layer, x0, y, ROPE if y % 2 else ROPE_DARK)
    gong(layer, cx, cy, 0.8 if struck else 0.0)
    outline(layer)
    img.alpha_composite(layer)
    if struck:
        # Rings of sound on both sides.
        for radius, color in ((19.5, YELLOW[1]), (24.5, GREY[4])):
            for i in range(160):
                a = i * math.tau / 160
                # Only the arcs to the left and the right.
                if abs(math.cos(a)) < 0.6:
                    continue
                x = int(math.floor(cx + math.cos(a) * radius))
                y = int(math.floor(cy + math.sin(a) * radius))
                if 0 <= x < W and 0 <= y < H and img.getpixel((x, y))[3] == 0:
                    put(img, x, y, color)
    return img


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    sheet = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    sheet.paste(frame(False), (0, 0))
    sheet.paste(frame(True), (W, 0))
    path = os.path.join(root, "assets", "sprites", "objects", "champion_gong.png")
    sheet.save(path)
    print("wrote", path)
    if len(sys.argv) > 2:
        sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save(sys.argv[2])


if __name__ == "__main__":
    main()
