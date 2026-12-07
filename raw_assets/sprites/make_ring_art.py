"""Draws the gong of the Proving Ring.

Run from the project folder:  python3 raw_assets/sprites/make_ring_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/objects/trial_gong.png  2 frames of 64 x 64 side by side:
                                         the gong at rest, then the gong just
                                         struck (the disc flashes bright)

A wooden frame on two stone feet holds a round bronze disc. The feet stand at
the bottom of each frame, in the middle.
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 64, 64
OUTLINE = (20, 14, 18, 255)
WOOD_DARK = (84, 48, 30, 255)
WOOD = (128, 78, 44, 255)
WOOD_LIGHT = (170, 112, 62, 255)
STONE_DARK = (70, 72, 88, 255)
STONE = (110, 114, 130, 255)
STONE_LIGHT = (150, 154, 170, 255)
ROPE = (196, 170, 116, 255)
ROPE_DARK = (140, 116, 74, 255)
BRONZE_DARK = (120, 70, 26, 255)
BRONZE = (184, 116, 40, 255)
BRONZE_LIGHT = (232, 170, 70, 255)
BRONZE_SHINE = (255, 232, 160, 255)
FLASH = (255, 250, 220, 255)
RED = (170, 40, 40, 255)
RED_DARK = (110, 24, 30, 255)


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


def wood(x, left, right):
    side = (x - left) / max(1, right - left)
    if side < 0.3:
        return WOOD_LIGHT
    if side > 0.7:
        return WOOD_DARK
    return WOOD


def draw_frame(img):
    # Two stone feet...
    for left in (5, 47):
        for y in range(H - 7, H - 1):
            for x in range(left, left + 12):
                color = STONE_LIGHT if x < left + 3 else STONE_DARK if x > left + 8 else STONE
                put(img, x, y, color)
        for x in range(left, left + 12):
            put(img, x, H - 7, STONE_LIGHT)
    # ...two posts...
    for left in (8, 50):
        for y in range(9, H - 7):
            for x in range(left, left + 6):
                put(img, x, y, wood(x, left, left + 5))
        for y in range(14, H - 10, 9):
            put(img, left + 2, y, WOOD_DARK)
            put(img, left + 3, y + 1, WOOD_DARK)
    # ...and a crossbar with carved ends that stick out past the posts.
    for y in range(6, 12):
        for x in range(3, W - 3):
            color = WOOD_LIGHT if y == 6 else WOOD_DARK if y >= 10 else WOOD
            put(img, x, y, color)
    for x in (3, 4, W - 5, W - 4):
        put(img, x, 5, WOOD)
        put(img, x, 12, WOOD_DARK)
    for x in range(10, W - 10, 7):
        put(img, x, 8, WOOD_DARK)
    # A red cloth hanging from the middle of the bar.
    for y in range(12, 17):
        for x in range(28, 36):
            if y == 16 and x % 2:
                continue
            put(img, x, y, RED if x < 33 else RED_DARK)


def draw_disc(img, flash):
    cx, cy, r = 32, 34, 15
    # The ropes from the bar to the rim.
    for (x0, y0), (x1, y1) in (((22, 12), (24, 23)), ((42, 12), (40, 23))):
        steps = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(steps + 1):
            x = round(x0 + (x1 - x0) * i / steps)
            y = round(y0 + (y1 - y0) * i / steps)
            put(img, x, y, ROPE if i % 3 else ROPE_DARK)
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d > r + 0.3:
                continue
            # Lit from the top left: a bright rim there, a dark rim opposite.
            lit = ((cx - x) + (cy - y)) / (2.0 * r)
            if d > r - 2:
                color = BRONZE_LIGHT if lit > 0.1 else BRONZE_DARK
            elif d < 4:
                color = BRONZE_SHINE if lit > 0.0 else BRONZE_LIGHT
            elif abs(d - 9) < 0.8:
                color = BRONZE_DARK
            else:
                color = BRONZE_LIGHT if lit > 0.45 else BRONZE
            if flash:
                color = FLASH if d < r - 4 or lit > 0.2 else BRONZE_SHINE
            put(img, x, y, color)
    if not flash:
        # A glint on the upper left.
        for x, y in [(24, 27), (25, 26), (26, 25), (25, 27)]:
            put(img, x, y, BRONZE_SHINE)


def draw_gong(flash):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw_frame(img)
    draw_disc(img, flash)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    for i in range(2):
        sheet.paste(draw_gong(i == 1), (i * W, 0))
    sheet.save(ROOT + "assets/sprites/objects/trial_gong.png")
    print("Wrote trial_gong.png")


if __name__ == "__main__":
    main()
