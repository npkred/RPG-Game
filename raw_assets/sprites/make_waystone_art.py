"""Draws the waystone: an old standing stone with a carved rune.

Run from the project folder:  python3 raw_assets/sprites/make_waystone_art.py
Needs Pillow. Writes assets/sprites/objects/waystone.png (64 x 48): two
pictures of 32 x 48 side by side, the stone asleep (a dark rune) and awake
(the rune and the cracks round it glow). The foot of the stone is at the
bottom middle of each picture.
"""

import random
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 32, 48
OUTLINE = (18, 16, 26, 255)
STONE_DARK = (70, 74, 96, 255)
STONE = (112, 118, 140, 255)
STONE_LIGHT = (156, 164, 184, 255)
STONE_SHINE = (196, 204, 218, 255)
MOSS_DARK = (52, 92, 48, 255)
MOSS = (86, 136, 62, 255)
RUNE_DARK = (40, 42, 60, 255)
GLOW = (120, 255, 230, 255)
GLOW_SOFT = (70, 190, 190, 255)
GLOW_WHITE = (230, 255, 250, 255)

# The rune, carved into the middle of the stone: a ring with a dot and three
# strokes, like an eye. "#" is carved, "o" is the bright middle when awake.
RUNE = [
    "..###..",
    ".#...#.",
    "#..o..#",
    "#.ooo.#",
    "#..o..#",
    ".#...#.",
    "..###..",
    "...#...",
    "..#.#..",
    ".#...#.",
]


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


def half_width(y):
    """How far the stone reaches left and right of the middle at height y:
    narrow and rounded at the top, wider at the foot."""
    top = 4
    if y < top:
        return -1
    if y < top + 4:
        return [3, 5, 6, 7][y - top]
    return min(11, 7 + (y - top - 4) // 8)


def draw(awake):
    rng = random.Random(55)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    mid = W // 2
    for y in range(H - 1):
        hw = half_width(y)
        if hw < 0:
            continue
        for x in range(mid - hw, mid + hw):
            # Lit from the top left: light edge, shaded right side.
            side = (x - (mid - hw)) / max(1, 2 * hw - 1)
            color = STONE
            if side < 0.2:
                color = STONE_LIGHT
            elif side > 0.75:
                color = STONE_DARK
            if rng.random() < 0.07:
                color = STONE_DARK if color != STONE_DARK else STONE
            put(img, x, y, color)
        # A highlight running down the left face.
        put(img, mid - hw + 1, y, STONE_SHINE if y % 5 else STONE_LIGHT)
    # Cracks and chips.
    for x, y in [(9, 30), (10, 31), (10, 32), (11, 33), (21, 12), (22, 13), (22, 14),
                 (20, 38), (21, 39), (8, 41), (24, 26), (23, 27)]:
        put(img, x, y, STONE_DARK)
    # Moss creeping up from the foot.
    for x in range(mid - 11, mid + 11):
        height = rng.choice([1, 2, 2, 3, 4]) if x < mid + 4 else rng.choice([1, 1, 2])
        for i in range(height):
            put(img, x, H - 2 - i, MOSS if i == height - 1 else MOSS_DARK)
    for x, y in [(7, 40), (8, 39), (7, 39), (9, 43), (24, 42)]:
        put(img, x, y, MOSS)
    # The rune.
    rx, ry = mid - 3, 14
    for j, row in enumerate(RUNE):
        for i, ch in enumerate(row):
            x, y = rx + i, ry + j
            if ch == "#":
                put(img, x, y, GLOW if awake else RUNE_DARK)
            elif ch == "o":
                put(img, x, y, GLOW_WHITE if awake else STONE)
    if awake:
        # Light spilling out of the carving onto the stone round it.
        for j in range(-1, len(RUNE) + 1):
            for i in range(-1, 8):
                x, y = rx + i, ry + j
                if img.getpixel((x, y)) in (STONE, STONE_LIGHT, STONE_DARK):
                    near = any(
                        0 <= j + dj < len(RUNE) and 0 <= i + di < 7
                        and RUNE[j + dj][i + di] == "#"
                        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    )
                    if near:
                        put(img, x, y, GLOW_SOFT)
        # A glowing seam along the crack under the rune.
        for x, y in [(15, 25), (16, 26), (16, 27), (15, 28)]:
            put(img, x, y, GLOW_SOFT)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    sheet.paste(draw(False), (0, 0))
    sheet.paste(draw(True), (W, 0))
    sheet.save(ROOT + "assets/sprites/objects/waystone.png")
    print("Wrote assets/sprites/objects/waystone.png")


if __name__ == "__main__":
    main()
