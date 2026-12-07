"""Draws the breakable pots: a clay pot and an alien canister.

Run from the project folder:  python3 raw_assets/sprites/make_pot_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/pot.png             28 x 30, a clay pot
  assets/sprites/objects/alien_canister.png  28 x 30, a glowing alien pod

Both stand on their feet: the bottom row of the picture is the floor.
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 28, 30
OUTLINE = (28, 18, 22, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def pot_half_width(y):
    """Half the width of the clay pot at row y (0 is the top)."""
    if y < 2:
        return 0.0
    if y < 5:  # the rim
        return 7.5
    if y < 7:  # the neck
        return 5.5
    # The round belly, widest at row 17, narrowing to a flat foot.
    t = (y - 17) / 12.0
    return max(4.5, 12.5 * math.sqrt(max(0.0, 1.0 - t * t)))


def draw_pot():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dark = (120, 58, 38, 255)
    mid = (178, 96, 56, 255)
    light = (222, 146, 88, 255)
    shine = (248, 204, 150, 255)
    band = (96, 44, 34, 255)
    hole = (52, 26, 24, 255)
    cx = W / 2 - 0.5
    for y in range(2, H):
        half = pot_half_width(y)
        for x in range(W):
            dx = x - cx
            if abs(dx) > half + 0.3:
                continue
            edge = abs(dx) > half - 0.9 or y == H - 1
            # The rim's top and bottom edges, and the neck's step out to the belly.
            if y in (2, 4) or (y == 7 and abs(dx) > 5.5 - 0.9):
                edge = True
            if edge:
                put(img, x, y, OUTLINE)
                continue
            # Light from the top left.
            shade = dx / max(half, 1.0)
            if y == 3:
                color = hole if abs(dx) < 4.5 else light
            elif shade < -0.45:
                color = light
            elif shade < 0.35:
                color = mid
            else:
                color = dark
            # A painted band round the belly, with little dots.
            if y in (13, 14):
                color = band
            if y == 19 and int(x) % 4 == 1 and abs(dx) < half - 2:
                color = band
            put(img, x, y, color)
    for x, y in [(8, 10), (7, 11), (7, 12), (6, 16), (6, 17)]:
        put(img, x, y, shine)
    return img


def draw_canister():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    metal_dark = (52, 46, 84, 255)
    metal = (88, 80, 132, 255)
    metal_light = (140, 132, 190, 255)
    glow = (120, 255, 220, 255)
    glow_dark = (40, 170, 150, 255)
    glow_core = (220, 255, 245, 255)
    cx = W / 2 - 0.5
    for y in range(1, H):
        # A capsule: metal caps at the top and bottom, a glass middle.
        if y < 6:
            half = 6.0 + y * 0.9
        elif y < 24:
            half = 10.5
        else:
            half = 10.5 - (y - 23) * 0.8
        for x in range(W):
            dx = x - cx
            if abs(dx) > half + 0.3:
                continue
            if abs(dx) > half - 0.9 or y in (1, H - 1):
                put(img, x, y, OUTLINE)
                continue
            shade = dx / half
            glass = 8 <= y <= 21
            if y in (7, 22):
                color = OUTLINE
            elif glass:
                pulse = math.cos(math.hypot(dx * 0.9, (y - 14.5) * 0.7) * 0.5)
                color = glow_core if pulse > 0.85 else glow if pulse > 0.2 else glow_dark
                if shade > 0.55:
                    color = glow_dark
            elif shade < -0.4:
                color = metal_light
            elif shade < 0.35:
                color = metal
            else:
                color = metal_dark
            put(img, x, y, color)
    # Rivets on the caps and a shine on the glass.
    for x in (8, 13, 18):
        put(img, x, 4, metal_light)
        put(img, x, 25, metal_light)
    for x, y in [(7, 10), (7, 11), (8, 9), (7, 12)]:
        put(img, x, y, (240, 255, 250, 255))
    return img


def main():
    draw_pot().save(ROOT + "assets/sprites/objects/pot.png")
    draw_canister().save(ROOT + "assets/sprites/objects/alien_canister.png")
    print("Wrote pot.png and alien_canister.png")


if __name__ == "__main__":
    main()
