"""Draws the pictures for the Whispering Woods: two forest trees and the
alien burrower that tunnels under the forest floor.

Run from the project folder:  python3 raw_assets/sprites/make_woods_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/forest_oak.png       80 x 112, a broad oak
  assets/sprites/objects/forest_pine.png      64 x 112, a tall pine
  assets/sprites/enemies/alien_burrower.png   4 frames of 52 x 60 side by side:
                                              a dirt mound (buried), the head
                                              poking out, up, up and spitting

The bottom middle of every picture is where it stands on the ground.
"""

import math
import random
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (14, 22, 16, 255)
LEAF_DARK = (30, 74, 44, 255)
LEAF = (48, 110, 58, 255)
LEAF_LIGHT = (84, 150, 70, 255)
LEAF_TOP = (136, 190, 92, 255)
PINE_DARK = (20, 58, 46, 255)
PINE = (34, 88, 64, 255)
PINE_LIGHT = (62, 126, 86, 255)
BARK_DARK = (62, 40, 28, 255)
BARK = (100, 68, 44, 255)
BARK_LIGHT = (140, 100, 64, 255)
DIRT_DARK = (70, 46, 30, 255)
DIRT = (112, 78, 50, 255)
DIRT_LIGHT = (150, 112, 72, 255)
WORM_DARK = (70, 36, 96, 255)
WORM = (112, 62, 140, 255)
WORM_LIGHT = (156, 104, 184, 255)
BELLY = (186, 150, 120, 255)
GLOW = (130, 255, 140, 255)
GLOW_DARK = (60, 180, 90, 255)
FANG = (236, 228, 210, 255)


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


def blob(img, cx, cy, rx, ry, colors, light_from=(-0.7, -0.7)):
    """A leafy blob: lit from the top left, darker to the bottom right."""
    dark, mid, light, top = colors
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x - cx) / rx, (y - cy) / ry
            if dx * dx + dy * dy > 1.0:
                continue
            lit = dx * light_from[0] + dy * light_from[1]
            color = top if lit > 0.75 else light if lit > 0.25 else mid if lit > -0.45 else dark
            put(img, x, y, color)


def leaf_speckle(img, rng, area, colors, count):
    x0, y0, x1, y1 = area
    for _ in range(count):
        x, y = rng.randint(x0, x1), rng.randint(y0, y1)
        if img.getpixel((x, y))[3] and img.getpixel((x, y)) != OUTLINE:
            put(img, x, y, rng.choice(colors))


def trunk(img, cx, top, bottom, width):
    for y in range(top, bottom + 1):
        # A little wider at the roots.
        flare = max(0, y - (bottom - 6)) // 2
        half = width // 2 + flare
        for x in range(cx - half, cx + half + 1):
            rel = (x - (cx - half)) / max(1, 2 * half)
            put(img, x, y, BARK_LIGHT if rel < 0.25 else BARK if rel < 0.7 else BARK_DARK)
    # Bark lines.
    for x, y0, y1 in [(cx - 1, top + 4, top + 12), (cx + 2, top + 10, top + 20),
                      (cx - 2, top + 18, bottom - 4)]:
        for y in range(y0, min(y1, bottom)):
            put(img, x, y, BARK_DARK)


def draw_oak():
    rng = random.Random(21)
    img = Image.new("RGBA", (80, 112), (0, 0, 0, 0))
    trunk(img, 40, 60, 109, 12)
    colors = (LEAF_DARK, LEAF, LEAF_LIGHT, LEAF_TOP)
    # The crown: big blobs at the back, smaller ones in front.
    for cx, cy, rx, ry in [(40, 38, 33, 28), (22, 44, 17, 15), (58, 44, 17, 15),
                           (30, 22, 17, 15), (52, 24, 16, 14), (40, 14, 15, 12),
                           (40, 56, 20, 10)]:
        blob(img, cx, cy, rx, ry, colors)
    # Leaf clusters drawn over the crown, so it does not look like one ball.
    for cx, cy in [(24, 30), (44, 24), (56, 36), (34, 46), (16, 46), (62, 50), (46, 52)]:
        blob(img, cx, cy, 8, 6, colors)
    leaf_speckle(img, rng, (8, 4, 72, 66), [LEAF_DARK, LEAF_LIGHT], 160)
    # A knot hole in the trunk.
    for x, y in [(38, 82), (39, 82), (38, 83), (39, 83)]:
        put(img, x, y, BARK_DARK)
    outline(img)
    return img


def draw_pine():
    rng = random.Random(22)
    img = Image.new("RGBA", (64, 112), (0, 0, 0, 0))
    trunk(img, 32, 86, 109, 8)
    # Five layers of branches, from the bottom (widest) to the top.
    for i, (top, bottom, half) in enumerate([(62, 92, 30), (46, 76, 25), (30, 60, 20),
                                             (16, 44, 15), (4, 28, 9)]):
        for y in range(top, bottom + 1):
            t = (y - top) / max(1, bottom - top)
            w = int(half * (0.25 + 0.75 * t))
            # A ragged lower edge.
            if y > bottom - 3 and (y * 7 + i) % 3 == 0:
                w -= 2
            for x in range(32 - w, 32 + w + 1):
                rel = (x - (32 - w)) / max(1, 2 * w)
                color = PINE_LIGHT if rel < 0.3 else PINE if rel < 0.7 else PINE_DARK
                if y > bottom - 2:
                    color = PINE_DARK
                put(img, x, y, color)
    leaf_speckle(img, rng, (4, 4, 60, 92), [PINE_DARK, PINE_LIGHT, LEAF_LIGHT], 120)
    outline(img)
    return img


def dirt_ring(img, cx, base, rx, ry, rng):
    for y in range(base - ry - 1, base + 2):
        for x in range(cx - rx - 1, cx + rx + 2):
            dx, dy = (x - cx) / rx, (y - base) / ry
            if dx * dx + dy * dy > 1.0:
                continue
            color = DIRT_LIGHT if dy < -0.5 else DIRT if dy < 0.3 else DIRT_DARK
            if rng.random() < 0.12:
                color = DIRT_DARK
            put(img, x, y, color)


def worm(img, cx, base, height, mouth_open):
    """The burrower's body standing out of the ground, head at the top."""
    head_cy = base - height + 10
    # Body segments, wider at the bottom.
    for i in range(height - 10):
        y = base - i
        half = 9 - i // 10
        for x in range(cx - half, cx + half + 1):
            rel = (x - (cx - half)) / max(1, 2 * half)
            color = WORM_LIGHT if rel < 0.25 else WORM if rel < 0.7 else WORM_DARK
            if (i % 7) == 0:
                color = WORM_DARK
            put(img, x, y, color)
        # A pale belly stripe down the front.
        for x in range(cx - 2, cx + 2):
            if i % 7:
                put(img, x, y, BELLY)
    # The head: a rounded shell with a ridge.
    for y in range(head_cy - 10, head_cy + 9):
        for x in range(cx - 13, cx + 14):
            dx, dy = (x - cx) / 13.0, (y - head_cy) / 10.0
            if dx * dx + dy * dy <= 1.0:
                lit = -dx * 0.7 - dy * 0.7
                put(img, x, y, WORM_LIGHT if lit > 0.4 else WORM if lit > -0.4 else WORM_DARK)
    for x in range(cx - 1, cx + 1):
        for y in range(head_cy - 10, head_cy - 6):
            put(img, x, y, WORM_DARK)
    # Three glowing eyes.
    for x, y in [(cx - 7, head_cy - 4), (cx - 1, head_cy - 5), (cx + 5, head_cy - 4)]:
        for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
            put(img, x + dx, y + dy, GLOW if dy == 0 else GLOW_DARK)
    # Mandibles and the mouth.
    mouth_y = head_cy + 3
    if mouth_open:
        for y in range(mouth_y, mouth_y + 6):
            for x in range(cx - 5, cx + 5):
                put(img, x, y, GLOW if abs(x - cx + 0.5) < 2.5 and y < mouth_y + 4 else GLOW_DARK)
        for x, y in [(cx - 7, mouth_y + 1), (cx - 7, mouth_y + 2), (cx - 6, mouth_y + 3),
                     (cx - 6, mouth_y + 4), (cx + 6, mouth_y + 1), (cx + 6, mouth_y + 2),
                     (cx + 5, mouth_y + 3), (cx + 5, mouth_y + 4)]:
            put(img, x, y, FANG)
    else:
        for x in range(cx - 4, cx + 4):
            put(img, x, mouth_y + 1, WORM_DARK)
        for x, y in [(cx - 5, mouth_y + 2), (cx - 4, mouth_y + 3), (cx - 4, mouth_y + 4),
                     (cx + 4, mouth_y + 2), (cx + 3, mouth_y + 3), (cx + 3, mouth_y + 4)]:
            put(img, x, y, FANG)


def draw_burrower(frame):
    rng = random.Random(30 + frame)
    img = Image.new("RGBA", (52, 60), (0, 0, 0, 0))
    base = 56
    if frame == 0:
        # Buried: a heap of fresh dirt with a crack, nothing else to see.
        dirt_ring(img, 26, base, 15, 8, rng)
        for x, y in [(20, 51), (21, 50), (22, 50), (23, 51), (28, 49), (29, 50), (30, 50)]:
            put(img, x, y, DIRT_DARK)
    elif frame == 1:
        worm(img, 26, base - 2, 26, False)
        dirt_ring(img, 26, base, 17, 6, rng)
    else:
        worm(img, 26, base - 2, 48, frame == 3)
        dirt_ring(img, 26, base, 17, 5, rng)
    outline(img)
    return img


def main():
    draw_oak().save(ROOT + "assets/sprites/objects/forest_oak.png")
    draw_pine().save(ROOT + "assets/sprites/objects/forest_pine.png")
    sheet = Image.new("RGBA", (208, 60), (0, 0, 0, 0))
    for frame in range(4):
        sheet.paste(draw_burrower(frame), (frame * 52, 0))
    sheet.save(ROOT + "assets/sprites/enemies/alien_burrower.png")
    print("Wrote forest_oak.png, forest_pine.png and alien_burrower.png")


if __name__ == "__main__":
    main()
