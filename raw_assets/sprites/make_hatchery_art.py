"""Draws the creatures of the Alien Hatchery and its reward.

Run from the project folder:  python3 raw_assets/sprites/make_hatchery_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/enemies/alien_egg.png        3 frames of 36 x 44 side by side:
                                              a crystal cocoon resting,
                                              swelling (its seams glow), and
                                              cracking open
  assets/sprites/enemies/alien_hatchling.png  2 frames of 28 x 22: a small
                                              crystal creature with a cyan
                                              core, legs in two poses
  assets/ui/icons/icon_wind_boots.png         10 x 10, the wind boots

The feet (or the foot of the egg) are at the bottom middle of each frame.
The colours are the crystal walker's (make_crystal_walker_art.py, next to
this script): pink crystal, a cyan core. The goo round the eggs is the
Hatchery's violet.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_crystal_walker_art as cw  # noqa: E402

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (12, 10, 18, 255)
GLOW = (150, 255, 236, 255)
GLOW_WHITE = (240, 255, 252, 255)
GOO_DARK = (70, 30, 90, 255)
GOO = (120, 60, 150, 255)
GOO_LIGHT = (176, 110, 200, 255)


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
                    img.putpixel((x, y), cw.OUTLINE)
                    break


def draw_egg(frame):
    """A crystal cocoon: frame 0 resting, 1 swelling (its seams glow),
    2 cracking open at the top."""
    w, h = 36, 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 17
    s = 1 if frame == 1 else 0
    # A puddle of goo round the foot.
    for y in range(h - 7, h - 1):
        for x in range(w):
            q = ((x - 17.5) / 16.5) ** 2 + ((y - (h - 4)) / 3.2) ** 2
            if q <= 1.0:
                goo = GOO_LIGHT if q < 0.25 and x < 17.5 else GOO if q < 0.7 else GOO_DARK
                put(img, x, y, goo)
    # The corners of the cut crystal (it is a little wider while it swells)
    # and of the facets in its middle.
    top = (cx, 3 - s)
    ul = (cx - 11 - s, 15)
    ll = (cx - 10 - s, 32)
    bot = (cx, h - 5)
    lr = (cx + 11 + s, 32)
    ur = (cx + 12 + s, 15)
    ml = (cx - 4, 17)
    mr = (cx + 5, 17)
    mb = (cx + 1, 33)
    # Facets: the left lit, the middle mid, the right shaded.
    d.polygon([top, ul, ml], fill=cw.LIT)
    d.polygon([top, ml, mr], fill=cw.LIT_LOW)
    d.polygon([top, mr, ur], fill=cw.SHADE)
    d.polygon([ul, ll, mb, ml], fill=cw.LIT_LOW)
    d.polygon([ml, mb, mr], fill=cw.LIT)
    d.polygon([mr, mb, lr, ur], fill=cw.SHADE)
    d.polygon([ll, bot, mb], fill=cw.SHADE)
    d.polygon([mb, bot, lr], fill=cw.SHADE_LOW)
    seam = GLOW if frame else cw.LINE
    for a, b in ((top, ml), (top, mr), (ul, ml), (ml, mr), (mr, ur), (ml, mb), (mr, mb),
                 (ll, mb), (mb, lr), (mb, bot)):
        d.line([a, b], fill=seam)
    # A glint on the lit top facet.
    put(img, cx - 5, 10, cw.GLINT)
    put(img, cx - 4, 9, cw.GLINT)
    # The little one inside: a cyan core glowing through the middle facet.
    core = GLOW_WHITE if frame else cw.CORE_RIM
    for x, y in ((cx, 23), (cx + 1, 23), (cx, 24), (cx + 1, 24), (cx, 22), (cx + 1, 25)):
        put(img, x, y, core)
    if frame == 2:
        crack = [(-9, 14), (-6, 9), (-3, 13), (0, 6), (3, 12), (6, 8), (9, 14)]
        for i in range(len(crack) - 1):
            (ax, ay), (bx, by) = crack[i], crack[i + 1]
            n = max(abs(bx - ax), abs(by - ay))
            for k in range(n + 1):
                x = int(round(cx + ax + (bx - ax) * k / n))
                y = int(round(ay + (by - ay) * k / n))
                put(img, x, y, cw.OUTLINE)
                put(img, x, y + 1, GLOW_WHITE)
                put(img, x, y + 2, GLOW)
    outline(img)
    return img


def draw_hatchling(frame):
    """A crystal hatchling: a small diamond body with a cyan core for an eye,
    two crystal horns and six shard legs in two poses."""
    w, h = 28, 22
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 13.5
    # Legs: three shards a side, out from the body and down to the ground.
    for side in (-1, 1):
        for i, (bx, by, reach) in enumerate(((6, 9, 6), (7, 12, 6), (5, 15, 5))):
            kick = 1 if (i + frame) % 2 else 0
            x0 = cx + side * bx
            knee = (cx + side * (bx + reach - 2), by - 1 - kick)
            foot = (cx + side * (bx + reach), h - 2 - kick)
            lit, dark = (cw.LIT_LOW, cw.SHADE_LOW) if side < 0 else (cw.SHADE, cw.SHADE_LOW)
            d.line([(x0, by), knee], fill=lit, width=2)
            d.line([knee, foot], fill=dark, width=1)
    # Two crystal horns.
    for side in (-1, 1):
        cw.kite(d, (cx + side * 5, 0 + (frame if side > 0 else 0)), (cx + side * 2, 6), 3,
                cw.LIT, cw.SHADE)
    # The body: a wide diamond, lit on the left, shaded on the right.
    mid = 11
    top, bot = (cx, 3), (cx, 19)
    left, right = (cx - 9, mid), (cx + 9, mid)
    d.polygon([top, left, (cx, mid)], fill=cw.LIT)
    d.polygon([top, (cx, mid), right], fill=cw.LIT_LOW)
    d.polygon([left, bot, (cx, mid)], fill=cw.LIT_LOW)
    d.polygon([(cx, mid), bot, right], fill=cw.SHADE)
    d.line([left, right], fill=cw.LINE)
    d.line([top, bot], fill=cw.LINE)
    # The core in the middle, its one bright eye.
    for y in range(9, 14):
        for x in range(12, 16):
            if (x in (12, 15)) and y in (9, 13):
                continue
            put(img, x, y, cw.CORE_RIM)
    for x, y in ((13, 10), (14, 10), (13, 11), (14, 11), (13, 12)):
        put(img, x, y, cw.CORE)
    put(img, 9, 7, cw.GLINT)
    put(img, 10, 6, cw.GLINT)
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
