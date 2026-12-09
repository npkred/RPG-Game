"""Draws the creatures of the Alien Hatchery and its reward.

Run from the project folder:  python3 raw_assets/sprites/make_hatchery_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/enemies/alien_egg.png        3 frames of 36 x 44 side by side:
                                              resting, swelling (its veins
                                              glow), and cracking open
  assets/sprites/enemies/alien_hatchling.png  2 frames of 28 x 22: a small
                                              one-eyed alien, legs in two poses
  assets/ui/icons/icon_wind_boots.png         10 x 10, the wind boots

The feet (or the foot of the egg) are at the bottom middle of each frame.
The colours follow the first alien walker (green and one-eyed, since replaced
by the crystal walker): teal skin, a black outline, one eye.
"""

import math
import random
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (12, 10, 18, 255)
SKIN_DARK = (46, 120, 100, 255)
SKIN = (90, 180, 150, 255)
SKIN_LIGHT = (150, 222, 190, 255)
SPOT = (60, 140, 116, 255)
VEIN = (60, 90, 120, 255)
GLOW = (120, 255, 230, 255)
GLOW_WHITE = (230, 255, 248, 255)
GOO_DARK = (70, 30, 90, 255)
GOO = (120, 60, 150, 255)
GOO_LIGHT = (176, 110, 200, 255)
EYE_WHITE = (250, 250, 250, 255)
PUPIL = (10, 10, 14, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def outline(img, box=None):
    """A dark ring round everything drawn so far (inside box, if given)."""
    x0, y0, x1, y1 = box or (0, 0, img.width, img.height)
    src = img.copy()
    for y in range(y0, y1):
        for x in range(x0, x1):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if x0 <= nx < x1 and y0 <= ny < y1 and src.getpixel((nx, ny))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break


def draw_egg(frame):
    """frame 0 resting, 1 swelling, 2 cracking."""
    w, h = 36, 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rng = random.Random(70)
    cx = w / 2 - 0.5
    swell = 1.0 if frame == 1 else 0.0
    rx, ry = 11.5 + swell, 16.5 + swell * 0.5
    cy = h - 4 - ry
    # A puddle of goo round the foot.
    for y in range(h - 7, h - 1):
        for x in range(w):
            d = ((x - cx) / 16.5) ** 2 + ((y - (h - 4)) / 3.2) ** 2
            if d <= 1.0:
                put(img, x, y, GOO_LIGHT if d < 0.25 and x < cx else GOO if d < 0.7 else GOO_DARK)
    # The egg: narrower at the top.
    for y in range(h):
        for x in range(w):
            dy = (y - cy) / ry
            squeeze = 1.0 - 0.18 * max(0.0, -dy)
            dx = (x - cx) / (rx * squeeze)
            d = dx * dx + dy * dy
            if d > 1.0:
                continue
            shade = dx * 0.8 + dy * 0.6
            color = SKIN_LIGHT if shade < -0.55 else SKIN if shade < 0.35 else SKIN_DARK
            put(img, x, y, color)
    # Spots on the shell.
    for _ in range(9):
        sx = int(cx + rng.uniform(-7, 7))
        sy = int(cy + rng.uniform(-11, 11))
        for ox, oy in ((0, 0), (1, 0), (0, 1)):
            if img.getpixel((sx + ox, sy + oy)) in (SKIN, SKIN_LIGHT):
                put(img, sx + ox, sy + oy, SPOT)
    # Veins running up from the foot, glowing when it swells or cracks.
    vein = GLOW if frame else VEIN
    for start, lean in ((cx - 6, 0.25), (cx + 1, -0.1), (cx + 6, -0.3)):
        x = start
        for y in range(int(cy + ry) - 1, int(cy - 4), -1):
            x += lean * 0.6 + math.sin(y * 0.7) * 0.4
            if img.getpixel((int(round(x)), y)) in (SKIN, SKIN_LIGHT, SKIN_DARK, SPOT):
                put(img, int(round(x)), y, vein)
    if frame == 2:
        # A jagged crack across the top, light pouring out of it.
        crack = [(-8, -6), (-5, -10), (-3, -6), (0, -12), (3, -7), (5, -11), (8, -6)]
        for i in range(len(crack) - 1):
            (ax, ay), (bx, by) = crack[i], crack[i + 1]
            steps = max(abs(bx - ax), abs(by - ay))
            for s in range(steps + 1):
                x = int(round(cx + ax + (bx - ax) * s / steps))
                y = int(round(cy + ay + (by - ay) * s / steps))
                put(img, x, y, OUTLINE)
                put(img, x, y + 1, GLOW_WHITE)
                put(img, x, y + 2, GLOW)
    outline(img)
    return img


def draw_hatchling(frame):
    w, h = 28, 22
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cx = w // 2
    # Little legs, three a side, in two poses.
    for side in (-1, 1):
        for i, base in enumerate((-5, 0, 5)):
            kick = (1 if (i + frame) % 2 else -1) * side
            x0 = cx + base // 2 + side * 3
            for step in range(5):
                x = x0 + side * step + (kick if step > 2 else 0)
                y = h - 6 + step // 2 + (1 if step == 4 else 0)
                put(img, x, y, SKIN_DARK)
    # The body: a round blob.
    bx, by, brx, bry = cx - 0.5, h - 10, 8.5, 7.0
    for y in range(h):
        for x in range(w):
            dx, dy = (x - bx) / brx, (y - by) / bry
            d = dx * dx + dy * dy
            if d <= 1.0:
                shade = dx * 0.7 + dy * 0.7
                put(img, x, y, SKIN_LIGHT if shade < -0.5 else SKIN if shade < 0.4 else SKIN_DARK)
    # Two feelers.
    for side in (-1, 1):
        for step in range(4):
            put(img, int(cx + side * (3 + step)), int(by - bry - step + (frame if side > 0 else 0)),
                SKIN)
    # The big eye.
    ex, ey = int(cx), int(by - 1)
    for y in range(ey - 3, ey + 4):
        for x in range(ex - 3, ex + 4):
            d = (x - ex) ** 2 + (y - ey) ** 2
            if d <= 10:
                put(img, x, y, EYE_WHITE)
    for x, y in ((ex, ey), (ex + 1, ey), (ex, ey + 1), (ex + 1, ey + 1)):
        put(img, x, y, PUPIL)
    outline(img)
    return img


def draw_boots_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    colors = {
        "O": OUTLINE,
        "B": (70, 160, 200, 255),
        "b": (40, 100, 150, 255),
        "W": (240, 250, 255, 255),
        "G": (236, 190, 60, 255),
    }
    picture = [
        "...OOOOO..",
        "W..OBBbO..",
        "...OBBbO..",
        "WW.OBBbO..",
        "...OGGGO..",
        "W..OBBbOO.",
        "..OBBBBbbO",
        ".OBBBBBbbO",
        ".OGGGGGGGO",
        ".OOOOOOOOO",
    ]
    for y, row in enumerate(picture):
        for x, ch in enumerate(row):
            if ch in colors:
                put(img, x, y, colors[ch])
    return img


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        out.paste(frame, (i * w, 0))
    return out


def main():
    sheet([draw_egg(i) for i in range(3)]).save(ROOT + "assets/sprites/enemies/alien_egg.png")
    sheet([draw_hatchling(i) for i in range(2)]).save(
        ROOT + "assets/sprites/enemies/alien_hatchling.png"
    )
    draw_boots_icon().save(ROOT + "assets/ui/icons/icon_wind_boots.png")
    print("Wrote alien_egg.png, alien_hatchling.png, icon_wind_boots.png")


if __name__ == "__main__":
    main()
