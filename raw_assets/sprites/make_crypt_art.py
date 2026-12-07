"""Draws the things of the Sunken Crypt: the brazier and the lantern.

Run from the project folder:  python3 raw_assets/sprites/make_crypt_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/brazier.png  4 frames of 32 x 48 side by side: cold,
                                      then three frames of a flickering flame
  assets/ui/icons/icon_lantern.png    10 x 10, the lantern

The foot of the brazier is at the bottom middle of each frame.
"""

import random
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 32, 48
OUTLINE = (16, 14, 22, 255)
STONE_DARK = (64, 66, 84, 255)
STONE = (104, 108, 126, 255)
STONE_LIGHT = (148, 152, 168, 255)
IRON_DARK = (40, 36, 44, 255)
IRON = (74, 66, 72, 255)
IRON_LIGHT = (112, 100, 100, 255)
COAL = (30, 26, 30, 255)
COAL_LIGHT = (58, 50, 52, 255)
EMBER = (200, 70, 30, 255)
FLAME_RED = (226, 82, 40, 255)
FLAME_ORANGE = (250, 150, 50, 255)
FLAME_YELLOW = (255, 220, 100, 255)
FLAME_WHITE = (255, 248, 220, 255)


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


def shade(x, left, right, light, mid, dark):
    """Lit from the left: a light edge, a shaded right side."""
    side = (x - left) / max(1, right - left)
    if side < 0.22:
        return light
    if side > 0.72:
        return dark
    return mid


def draw_stand(img):
    mid = W // 2
    # A square stone foot...
    for y in range(H - 8, H - 1):
        for x in range(mid - 9, mid + 9):
            put(img, x, y, shade(x, mid - 9, mid + 8, STONE_LIGHT, STONE, STONE_DARK))
    for x in range(mid - 9, mid + 9):
        put(img, x, H - 8, STONE_LIGHT if x < mid + 5 else STONE)
    # ...a thinner pillar...
    for y in range(H - 22, H - 8):
        for x in range(mid - 5, mid + 5):
            put(img, x, y, shade(x, mid - 5, mid + 4, STONE_LIGHT, STONE, STONE_DARK))
    for x, y in [(mid - 2, H - 18), (mid - 1, H - 17), (mid + 2, H - 13), (mid - 3, H - 11)]:
        put(img, x, y, STONE_DARK)
    # ...and an iron bowl on top.
    for y in range(H - 30, H - 21):
        row = y - (H - 30)
        half = 12 - max(0, row - 3)
        for x in range(mid - half, mid + half):
            put(img, x, y, shade(x, mid - half, mid + half - 1, IRON_LIGHT, IRON, IRON_DARK))
    for x in range(mid - 12, mid + 12):
        put(img, x, H - 30, IRON_LIGHT if x % 3 else IRON)
    # Rivets round the bowl.
    for x in range(mid - 9, mid + 10, 4):
        put(img, x, H - 27, IRON_LIGHT)


def draw_coals(img, glowing, rng):
    mid = W // 2
    for x in range(mid - 10, mid + 10):
        top = H - 32 + (0 if abs(x - mid) < 7 else 1)
        for y in range(top, H - 29):
            color = COAL_LIGHT if rng.random() < 0.3 else COAL
            if glowing and rng.random() < 0.35:
                color = EMBER
            put(img, x, y, color)


def draw_flame(img, frame):
    """Three tongues of fire whose tips sway from frame to frame."""
    mid = W // 2
    base = H - 32
    sway = [0, 1, -1][frame]
    tongues = [(-5, 11 + (frame == 2) * 2), (0, 18 - frame * 2), (5, 12 + (frame == 1) * 3)]
    for i, (offset, height) in enumerate(tongues):
        lean = sway * (1 if i != 1 else -1)
        for step in range(height):
            t = step / height
            width = max(1, int(round((1.0 - t) * (5 if i == 1 else 4))))
            cx = mid + offset + int(round(lean * t * 2))
            y = base - step
            for x in range(cx - width, cx + width + 1):
                edge = abs(x - cx) / (width + 0.5)
                if t > 0.75 or edge > 0.7:
                    color = FLAME_RED
                elif t > 0.45 or edge > 0.45:
                    color = FLAME_ORANGE
                elif t > 0.2:
                    color = FLAME_YELLOW
                else:
                    color = FLAME_WHITE
                if img.getpixel((x, y))[3] == 0 or color in (FLAME_YELLOW, FLAME_WHITE):
                    put(img, x, y, color)
    # A spark or two above the fire.
    for x, y in [[(mid - 3, base - 22), (mid + 4, base - 19)],
                 [(mid + 2, base - 24), (mid - 5, base - 17)],
                 [(mid - 1, base - 23), (mid + 6, base - 20)]][frame]:
        put(img, x, y, FLAME_YELLOW)


def draw_brazier(frame):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rng = random.Random(90 + frame)
    draw_stand(img)
    draw_coals(img, frame > 0, rng)
    outline(img)
    if frame > 0:
        draw_flame(img, frame - 1)
    return img


def draw_lantern_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    colors = {
        "O": OUTLINE,
        "I": IRON_LIGHT,
        "i": IRON,
        "Y": FLAME_YELLOW,
        "W": FLAME_WHITE,
        "R": FLAME_ORANGE,
    }
    picture = [
        "...OOOO...",
        "...O..O...",
        "..OOOOOO..",
        "..OiIIiO..",
        ".OIRYYRIO.",
        ".OIYWWYIO.",
        ".OIRYYRIO.",
        "..OiIIiO..",
        "..OOOOOO..",
        "..........",
    ]
    for y, row in enumerate(picture):
        for x, ch in enumerate(row):
            if ch in colors:
                put(img, x, y, colors[ch])
    return img


def main():
    sheet = Image.new("RGBA", (W * 4, H), (0, 0, 0, 0))
    for i in range(4):
        sheet.paste(draw_brazier(i), (i * W, 0))
    sheet.save(ROOT + "assets/sprites/objects/brazier.png")
    draw_lantern_icon().save(ROOT + "assets/ui/icons/icon_lantern.png")
    print("Wrote brazier.png, icon_lantern.png")


if __name__ == "__main__":
    main()
