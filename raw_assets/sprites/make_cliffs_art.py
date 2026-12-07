"""Draws the pictures for the Gull Cliffs west of the Sunny Shore.

Run from the project folder:  python3 raw_assets/sprites/make_cliffs_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/player/feather_cloak.png  2 frames of 64 x 24 side by side:
                                           the feather cloak spread like gull
                                           wings behind the hero's shoulders,
                                           wings a little up, then a little
                                           down (the flutter while gliding)
  assets/sprites/objects/alien_vent.png    48 x 16, the alien vent an updraft
                                           rises from; its bottom edge sits
                                           on the floor
  assets/ui/icons/icon_feather_cloak.png   10 x 10, the cloak in the HUD
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (26, 22, 34, 255)
FEATHER = (244, 244, 236, 255)
FEATHER_SHADE = (206, 210, 214, 255)
TIP = (120, 134, 156, 255)
TIP_DARK = (74, 84, 104, 255)
CLASP = (232, 184, 64, 255)
METAL_DARK = (58, 62, 80, 255)
METAL = (98, 104, 128, 255)
METAL_LIGHT = (150, 158, 184, 255)
GLOW = (110, 250, 220, 255)
GLOW_DIM = (60, 170, 160, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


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


def wing(img, side, lift):
    """One wing, from the middle of the picture out to one side. lift: how
    many pixels the wing tip is raised (negative: lowered)."""
    cx = 32
    for i in range(30):
        x = cx + side * (2 + i)
        # The wing arcs up from the shoulder, then droops to the tip.
        arc = round(4 - abs(i - 12) * 0.35 - lift * i / 29.0)
        top = 8 + arc
        depth = 8 - i // 6                       # thinner towards the tip
        rect(img, x, top, x, top + depth, FEATHER)
        put(img, x, top, FEATHER_SHADE if i % 4 == 0 else FEATHER)
        # Long flight feathers along the bottom edge, dark at their tips.
        if i % 3 == 0:
            rect(img, x, top + depth + 1, x, top + depth + 3, FEATHER_SHADE)
            put(img, x, top + depth + 4, TIP)
        if i > 20:
            rect(img, x, top + depth - 1, x, top + depth + 1, TIP)
            put(img, x, top + depth + 2, TIP_DARK)


def draw_cloak(frame):
    img = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
    lift = 3 if frame == 0 else -2
    for side in (-1, 1):
        wing(img, side, lift)
    # The middle, over the hero's back, and a gold clasp.
    rect(img, 29, 9, 35, 18, FEATHER)
    rect(img, 30, 17, 34, 19, FEATHER_SHADE)
    rect(img, 31, 9, 33, 10, CLASP)
    outline(img)
    return img


def draw_vent():
    img = Image.new("RGBA", (48, 16), (0, 0, 0, 0))
    # A low metal housing with a glowing grate on top.
    rect(img, 4, 6, 43, 15, METAL)
    rect(img, 4, 6, 43, 7, METAL_LIGHT)
    rect(img, 4, 13, 43, 15, METAL_DARK)
    rect(img, 8, 3, 39, 6, METAL_DARK)
    for x in range(10, 38, 4):
        rect(img, x, 3, x + 1, 5, GLOW)
        put(img, x, 6, GLOW_DIM)
    for x in (7, 40):
        rect(img, x, 9, x, 11, GLOW)
    outline(img)
    return img


def draw_cloak_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    colors = {"O": OUTLINE, "F": FEATHER, "f": FEATHER_SHADE, "T": TIP, "C": CLASP}
    picture = [
        "....CC....",
        "...OFFO...",
        "OOOFFFFOOO",
        "OFFFFFFFFO",
        "FFfFFFFfFF",
        "FfTFFFFTfF",
        "TT.OFFO.TT",
        "T..OfFO..T",
        "...OfFO...",
        "....OO....",
    ]
    for y, row in enumerate(picture):
        for x, ch in enumerate(row):
            if ch in colors:
                put(img, x, y, colors[ch])
    return img


def main():
    cloak = Image.new("RGBA", (128, 24), (0, 0, 0, 0))
    for i in range(2):
        cloak.paste(draw_cloak(i), (i * 64, 0))
    cloak.save(ROOT + "assets/sprites/player/feather_cloak.png")
    draw_vent().save(ROOT + "assets/sprites/objects/alien_vent.png")
    draw_cloak_icon().save(ROOT + "assets/ui/icons/icon_feather_cloak.png")
    print("Wrote feather_cloak.png, alien_vent.png, icon_feather_cloak.png")


if __name__ == "__main__":
    main()
