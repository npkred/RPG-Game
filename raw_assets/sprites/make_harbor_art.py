"""Draws Meadow Harbor: the three buildings on its street, the new tiles for
its docks and deep water, and the new tiles for the rooms inside the
buildings. The buildings are drawn in the style of the village house
(assets/sprites/objects/house.png): a dark outline, flat colours lit from the
top left, wood, stone and roof tiles drawn plank by plank and tile by tile.

Writes into <project folder> (normally "."), overwriting the old pictures:

  assets/sprites/objects/general_store.png  160 x 120: Tobin's general store.
      A slate roof with a chimney, timber and plaster walls on a stone
      footing, a striped awning over a window full of goods, a door on the
      left and a hanging sign with a sack of flour.
  assets/sprites/objects/tavern.png         176 x 128: the Salty Gull
      tavern. A red tile roof with a big chimney, stone walls below and dark
      timber above, warm lit windows, a wide arched double door in the
      middle and a hanging sign with a foaming mug.
  assets/sprites/objects/inn.png            176 x 152: the Rose and Anchor
      inn. Two floors under a green slate roof with two dormer windows,
      flower boxes under the upper windows, a door with a lamp and a
      hanging sign that says INN under a crescent moon.
  assets/tilesets/overworld/overworld_top.png  rows 9 and 10 are added
      below the first nine rows (which stay as they are):
        row 9:  0-2  deep water with a shallow edge above (left, middle,
                     right); 3-5 deep water with a shallow edge at the left,
                     plain deep water, deep water with a shallow edge at the
                     right; 6 a dock: planks running up and down; 7 the end of
                     a dock, posts standing in the water; 8 a dock: planks
                     running left and right; 9 a wooden post in deep water.
        row 10: 0-2  deep water with a shallow edge below (left, middle,
                     right); 3 a rowing boat tied up (left half), 4 its right
                     half; 5 a coil of rope on dock planks; 6 a stack of crab
                     pots on dock planks; 7 a fish-drying rack; 8 a lamp
                     post; 9 a barrel of fish.
      Each building stands on the bottom rows of its picture, its door in the
      middle of the bottom edge of the door opening.
  assets/tilesets/interiors/interior_top.png  rows 6 to 10 are added below
      the first six rows (which stay as they are). The tavern's tiles (rows 6
      and 9, row 10 from 2) stand on the dark tavern floor:
        row 6: 0-2 the bar counter (left end, middle, right end); 3 a bar
               stool; 4 kegs on a rack; 5 a shelf of bottles (on the wall); 6
               a round table with a mug; 7 a hanging ship's wheel (on the
               wall).
        row 7: 0-2 the shop counter (left end with scales, middle, right end
               with a cash box); 3 shelves of goods (on the wall); 4 a barrel of
               apples; 5 sacks of flour; 6 a rack of fishing rods (on the
               wall); 7 a crate of fish on ice.
        row 8: 0 the head of an inn bed, 1 its foot; 2 a night stand with a
               candle; 3 the inn's desk with a bell, 4 a wall of room keys
               (on the wall); 5 a stone floor; 6 a fish mounted on a board (on
               the wall); 7 a wash stand with a jug.
        row 9: 0 a dark plank floor; 1 the same with a knot; 2 a long
               bench (left half), 3 its right half; 4 a dartboard (on the
               wall); 5 an upright keg with a tap; 6 a lute on a stand; 7 a
               window looking out to sea (on the wall).
        row 10: 0 the left end of the inn's desk (a candle), 1 its right end
               (a vase of flowers); 2 a round table with cards and two mugs;
               3 a barrel used as a table, with dice; 4 a chalk board of
               the tavern's meals (on the wall); 5 a notice board (on the
               wall); 6 a potted fern; 7 a crate of bottles.

  assets/ui/icons/icon_meal.png  10 x 10: a steaming bowl of fish stew, the
      hot meal sold in the tavern.

Needs Python 3 with numpy and Pillow. From the project folder:
    python3 raw_assets/sprites/make_harbor_art.py .
Add a second path to also save an enlarged preview of everything.
"""

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUTLINE = (18, 32, 32, 255)
T = 32

# Colours of the village house, so the harbor fits in.
PLANK = (187, 117, 71)
PLANK_LINE = (113, 65, 59)
PLANK_DARK = (91, 49, 56)
ROOF_RED = (150, 44, 46)
CHIMNEY = (109, 117, 141)

PLASTER = (232, 214, 172)
BEAM = (104, 64, 44)
STONE = (146, 140, 146)
STONE_DARK = (104, 98, 108)
STONE_LIGHT = (184, 178, 182)
GLASS = (54, 82, 120)
GLASS_LIGHT = (126, 170, 206)
GLOW = (255, 206, 104)
GLOW_DEEP = (232, 146, 54)
IRON = (52, 52, 62)
GOLD = (236, 196, 84)
WHITE = (250, 248, 240)


def rgba(color, alpha=255):
    return (int(color[0]), int(color[1]), int(color[2]), alpha)


def shade(color, f=0.72):
    return tuple(max(0, min(255, int(c * f))) for c in color[:3])


def light(color, f=1.18):
    return tuple(min(255, int(c * f + 6)) for c in color[:3])


class Pic:
    """A picture being drawn: an RGBA array with simple drawing helpers.
    Coordinates are pixels, both ends included."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def px(self, x, y, color):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = rgba(color, color[3] if len(color) > 3 else 255)

    def rect(self, x0, y0, x1, y1, color):
        x0, x1 = max(0, x0), min(self.w - 1, x1)
        y0, y1 = max(0, y0), min(self.h - 1, y1)
        if x1 >= x0 and y1 >= y0:
            self.a[y0:y1 + 1, x0:x1 + 1] = rgba(color, color[3] if len(color) > 3 else 255)

    def hline(self, x0, x1, y, color):
        self.rect(min(x0, x1), y, max(x0, x1), y, color)

    def vline(self, x, y0, y1, color):
        self.rect(x, min(y0, y1), x, max(y0, y1), color)

    def frame(self, x0, y0, x1, y1, color):
        self.hline(x0, x1, y0, color)
        self.hline(x0, x1, y1, color)
        self.vline(x0, y0, y1, color)
        self.vline(x1, y0, y1, color)

    def line(self, x0, y0, x1, y1, color):
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(steps + 1):
            t = i / steps
            self.px(int(round(x0 + (x1 - x0) * t)), int(round(y0 + (y1 - y0) * t)), color)

    def poly(self, points, color):
        """Fills a polygon (scanline, pixel centres)."""
        ys = [p[1] for p in points]
        for y in range(int(math.floor(min(ys))), int(math.ceil(max(ys))) + 1):
            xs = []
            n = len(points)
            for i in range(n):
                (xa, ya), (xb, yb) = points[i], points[(i + 1) % n]
                if (ya <= y + 0.5 < yb) or (yb <= y + 0.5 < ya):
                    xs.append(xa + (y + 0.5 - ya) * (xb - xa) / (yb - ya))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                x0 = int(math.ceil(xs[i] - 0.5))
                x1 = int(math.floor(xs[i + 1] - 0.5))
                self.rect(x0, y, x1, y, color)

    def ellipse(self, cx, cy, rx, ry, color):
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x - cx) / max(rx, 0.1)) ** 2 + ((y - cy) / max(ry, 0.1)) ** 2 <= 1.0:
                    self.px(x, y, color)

    def get(self, x, y):
        return tuple(int(v) for v in self.a[y, x])

    def solid(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h and self.a[y, x, 3] > 0

    def outline(self, color=OUTLINE):
        """The edge pixels of everything drawn become the outline colour."""
        alpha = self.a[:, :, 3] > 0
        edge = np.zeros_like(alpha)
        padded = np.pad(alpha, 1)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            edge |= alpha & ~padded[1 + dy:1 + dy + self.h, 1 + dx:1 + dx + self.w]
        self.a[edge] = rgba(color)

    def paste(self, other, x, y):
        """Draws another picture on top of this one."""
        for yy in range(other.h):
            for xx in range(other.w):
                if other.a[yy, xx, 3] > 0:
                    self.px(x + xx, y + yy, tuple(other.a[yy, xx]))

    def image(self):
        return Image.fromarray(self.a, "RGBA")


# ---------------------------------------------------------------------------
# Building parts.
# ---------------------------------------------------------------------------

def stone_wall(p, x0, y0, x1, y1, seed=1, color=STONE):
    """Rough stones in rows, with dark mortar, lit from the top left."""
    rng = np.random.default_rng(seed)
    p.rect(x0, y0, x1, y1, shade(color, 0.55))
    y = y0
    row = 0
    while y <= y1:
        h = int(rng.integers(5, 8))
        x = x0 - (int(rng.integers(0, 6)) if row % 2 else 0)
        while x <= x1:
            w = int(rng.integers(7, 13))
            sx0, sx1 = max(x0, x + 1), min(x1, x + w - 1)
            sy0, sy1 = y + 1, min(y1, y + h - 1)
            if sx1 > sx0 and sy1 >= sy0:
                tone = color if rng.random() > 0.3 else shade(color, 0.9)
                p.rect(sx0, sy0, sx1, sy1, tone)
                p.hline(sx0, sx1 - 1, sy0, light(tone, 1.12))
                p.vline(sx0, sy0, sy1 - 1, light(tone, 1.08))
                p.hline(sx0 + 1, sx1, sy1, shade(tone, 0.8))
                if rng.random() < 0.25:
                    p.px(int(rng.integers(sx0 + 1, sx1 + 1)), sy0 + 1, shade(tone, 0.82))
            x += w
        y += h
        row += 1


def plank_wall(p, x0, y0, x1, y1, color=PLANK, horizontal=True, step=5, seed=2):
    """Planks with dark gaps and the odd knot."""
    rng = np.random.default_rng(seed)
    p.rect(x0, y0, x1, y1, color)
    if horizontal:
        for y in range(y0 + step - 1, y1 + 1, step):
            p.hline(x0, x1, y, PLANK_LINE)
            p.hline(x0, x1, y - step + 1, light(color, 1.06))
            # Ends of planks.
            joint = int(rng.integers(x0 + 6, max(x0 + 7, x1 - 6)))
            p.vline(joint, y - step + 1, y - 1, PLANK_LINE)
            if rng.random() < 0.4:
                p.px(int(rng.integers(x0 + 2, x1 - 1)), y - 2, PLANK_DARK)
    else:
        for x in range(x0 + step - 1, x1 + 1, step):
            p.vline(x, y0, y1, PLANK_LINE)
            p.vline(x - step + 1, y0, y1, light(color, 1.06))


def plaster_frame(p, x0, y0, x1, y1, beams=(), diagonals=()):
    """Plaster between dark timber beams: a beam along the top and bottom,
    upright beams at the x positions in beams, and cross braces."""
    p.rect(x0, y0, x1, y1, PLASTER)
    # A little texture in the plaster.
    rng = np.random.default_rng(x0 * 7 + y0)
    for _ in range((x1 - x0) * (y1 - y0) // 40):
        p.px(int(rng.integers(x0, x1 + 1)), int(rng.integers(y0, y1 + 1)), shade(PLASTER, 0.93))
    for x in beams:
        p.rect(x, y0, x + 2, y1, BEAM)
        p.vline(x, y0, y1, light(BEAM, 1.2))
    for (ax, ay, bx, by) in diagonals:
        for o in range(3):
            p.line(ax + o, ay, bx + o, by, BEAM)
    p.rect(x0, y0, x1, y0 + 2, BEAM)
    p.hline(x0, x1, y0, light(BEAM, 1.2))
    p.rect(x0, y1 - 2, x1, y1, BEAM)


def tile_roof(p, x0, y0, x1, y1, color, overhang_left=0, overhang_right=0):
    """A roof seen from the front, as a band of curved clay tiles in rows. The
    band can lean out at the bottom (overhang). The rows near the ridge are a
    little lighter, the ones near the eaves a little darker."""
    rows = list(range(y0, y1 + 1, 6))
    for i, ry in enumerate(rows):
        t = (ry - y0) / max(1, (y1 - y0))
        tone = light(color, 1.1 - 0.06 * t) if t < 0.5 else shade(color, 1.04 - 0.16 * t)
        lx = int(round(x0 - overhang_left * t))
        rx = int(round(x1 + overhang_right * t))
        bottom = min(y1, ry + 6)
        p.rect(lx, ry, rx, bottom, tone)
        offset = 0 if i % 2 == 0 else 4
        for x in range(lx - offset, rx + 1, 8):
            for k in range(8):
                xx = x + k
                if not lx <= xx <= rx:
                    continue
                if k == 0:
                    p.vline(xx, ry + 1, bottom - 1, shade(tone, 0.6))
                elif k in (1, 2):
                    p.vline(xx, ry + 1, bottom - 2, light(tone, 1.18 if k == 1 else 1.08))
                elif k == 7:
                    p.vline(xx, ry + 2, bottom - 1, shade(tone, 0.8))
                # The curved bottom edge of the tile.
                p.px(xx, bottom - (1 if k in (0, 1, 7) else 0), shade(tone, 0.58))
                if k in (0, 7):
                    p.px(xx, bottom, shade(tone, 0.45))
        p.hline(lx, rx, ry, shade(tone, 0.55))


def slate_roof(p, x0, y0, x1, y1, color, overhang_left=0, overhang_right=0, seed=3):
    """Flat grey-blue (or green) slates in staggered rows, lighter near the
    ridge and darker near the eaves."""
    rng = np.random.default_rng(seed)
    y = y0
    i = 0
    while y <= y1:
        t = (y - y0) / max(1, (y1 - y0))
        base = light(color, 1.08 - 0.06 * t) if t < 0.5 else shade(color, 1.03 - 0.14 * t)
        lx = int(round(x0 - overhang_left * t))
        rx = int(round(x1 + overhang_right * t))
        bottom = min(y1, y + 4)
        p.rect(lx, y, rx, bottom, base)
        offset = 0 if i % 2 == 0 else 5
        for x in range(lx - offset, rx + 1, 10):
            tone = base if rng.random() > 0.25 else shade(base, 0.9)
            p.rect(max(lx, x + 1), y + 1, min(rx, x + 9), bottom, tone)
            if lx <= x <= rx:
                p.vline(x, y, bottom, shade(base, 0.6))
            if max(lx, x + 1) <= min(rx, x + 4):
                p.hline(max(lx, x + 1), min(rx, x + 4), y + 1, light(tone, 1.15))
        p.hline(lx, rx, bottom, shade(base, 0.58))
        y += 5
        i += 1


def eaves(p, x0, x1, y, color, wall_x0, wall_x1):
    """The board along the bottom of a roof, and the shadow the roof throws
    on the wall below it."""
    p.rect(x0, y, x1, y + 1, shade(color, 0.5))
    p.hline(x0, x1, y, shade(color, 0.7))
    for yy, f in ((y + 2, 0.55), (y + 3, 0.75)):
        for x in range(wall_x0, wall_x1 + 1):
            if p.solid(x, yy):
                p.px(x, yy, shade(p.get(x, yy), f))


def roof_ridge(p, x0, x1, y, color):
    """The ridge along the top of a roof."""
    p.rect(x0, y - 2, x1, y, shade(color, 0.7))
    p.hline(x0, x1, y - 2, light(color, 1.1))


def chimney(p, x, y_top, y_bottom, w=10, color=CHIMNEY, brick=False):
    p.rect(x, y_top, x + w - 1, y_bottom, color)
    p.vline(x + 1, y_top + 3, y_bottom, light(color, 1.2))
    p.vline(x + w - 2, y_top + 3, y_bottom, shade(color, 0.75))
    if brick:
        for yy in range(y_top + 5, y_bottom, 4):
            p.hline(x, x + w - 1, yy, shade(color, 0.7))
            for xx in range(x + (2 if (yy // 4) % 2 else 5), x + w - 1, 6):
                p.vline(xx, yy - 3, yy - 1, shade(color, 0.7))
    # The cap.
    p.rect(x - 1, y_top, x + w, y_top + 2, light(color, 1.15))
    p.hline(x - 1, x + w, y_top + 2, shade(color, 0.6))
    p.rect(x + 2, y_top - 1, x + w - 3, y_top - 1, (40, 40, 48))


def window(p, x0, y0, w, h, lit=False, shutters=None, box=None):
    """A window with a wooden frame and a cross bar. lit: warm light inside.
    shutters: a colour for shutters at the sides. box: a flower box colour."""
    x1, y1 = x0 + w - 1, y0 + h - 1
    if shutters:
        for sx in (x0 - 5, x1 + 2):
            p.rect(sx, y0, sx + 3, y1, shutters)
            p.vline(sx, y0, y1, light(shutters, 1.2))
            for yy in range(y0 + 2, y1, 3):
                p.hline(sx + 1, sx + 2, yy, shade(shutters, 0.7))
            p.frame(sx, y0, sx + 3, y1, OUTLINE)
    p.rect(x0, y0, x1, y1, BEAM)
    inner = (x0 + 2, y0 + 2, x1 - 2, y1 - 2)
    if lit:
        p.rect(*inner, GLOW)
        p.rect(inner[0], inner[3] - (h - 4) // 2, inner[2], inner[3], GLOW_DEEP)
    else:
        p.rect(*inner, GLASS)
        # A shine across the glass.
        for k in range(min(w, h) - 4):
            p.px(inner[0] + 1 + k, inner[1] + 1 + k // 2, GLASS_LIGHT) if k < w - 5 else None
        p.px(inner[0] + 1, inner[1] + 1, WHITE)
    mx = (x0 + x1) // 2
    my = (y0 + y1) // 2
    p.vline(mx, y0, y1, BEAM)
    p.hline(x0, x1, my, BEAM)
    p.frame(x0, y0, x1, y1, OUTLINE)
    p.hline(x0 - 1, x1 + 1, y1 + 1, light(BEAM, 1.3))
    p.hline(x0 - 1, x1 + 1, y1 + 2, OUTLINE)
    if box:
        flower_box(p, x0 - 1, y1 + 3, w + 2, box)


def flower_box(p, x0, y0, w, color):
    x1 = x0 + w - 1
    p.rect(x0, y0 + 2, x1, y0 + 5, color)
    p.hline(x0, x1, y0 + 2, light(color, 1.2))
    p.frame(x0, y0 + 2, x1, y0 + 5, OUTLINE)
    rng = np.random.default_rng(x0 * 3 + y0)
    flowers = [(232, 84, 96), (250, 200, 80), (240, 140, 200), (250, 248, 240)]
    for x in range(x0 + 1, x1, 1):
        p.px(x, y0 + 1, (70, 140, 60))
        p.px(x, y0, (90, 170, 70) if x % 2 else (60, 120, 50))
    for x in range(x0 + 1, x1, 3):
        c = flowers[int(rng.integers(0, len(flowers)))]
        p.px(x, y0, c)
        p.px(x, y0 - 1, light(c, 1.1))


def door(p, x0, y0, w, h, color=(120, 60, 40), double=False, arch=True):
    """A plank door with iron bands, a round top, a ring handle."""
    x1, y1 = x0 + w - 1, y0 + h - 1
    r = w / 2.0
    top = y0 + (int(r) if arch else 0)
    # The stone surround.
    p.rect(x0 - 2, top, x1 + 2, y1, STONE)
    if arch:
        p.ellipse(x0 + r - 0.5, top, r + 2, r + 2, STONE)
    p.rect(x0, top, x1, y1, color)
    if arch:
        p.ellipse(x0 + r - 0.5, top, r, r, color)
        p.rect(x0 - 2, top + 1, x1 + 2, top + 1, color) if False else None
    for x in range(x0 + 3, x1, 4):
        p.vline(x, y0, y1, shade(color, 0.7))
    for x in range(x0 + 1, x1, 4):
        p.vline(x, y0 + 2, y1, light(color, 1.12))
    if arch:
        for x in range(x0, x1 + 1):
            for y in range(y0 - 2, top + 1):
                inside = ((x - (x0 + r - 0.5)) / r) ** 2 + ((y - top) / r) ** 2 <= 1.0
                if not inside and p.get(x, y)[:3] in (color, shade(color, 0.7),
                                                      light(color, 1.12)):
                    p.px(x, y, STONE)
    for by in (top + 3, y1 - 5):
        p.rect(x0, by, x1, by + 1, IRON)
        p.hline(x0, x1, by, (90, 90, 104))
    if double:
        mx = x0 + w // 2
        p.vline(mx - 1, y0, y1, OUTLINE)
        p.px(mx - 3, (top + y1) // 2, GOLD)
        p.px(mx + 1, (top + y1) // 2, GOLD)
    else:
        hx = x1 - 3
        hy = (top + y1) // 2 + 2
        p.px(hx, hy, GOLD)
        p.px(hx, hy + 1, shade(GOLD, 0.7))
    # The step.
    p.rect(x0 - 3, y1 - 1, x1 + 3, y1, STONE_LIGHT)
    p.hline(x0 - 3, x1 + 3, y1, STONE_DARK)


def hanging_sign(p, x, y, w, h, board=(150, 100, 60), icon=None):
    """A board hung from an iron bracket on the wall at (x, y), the board
    hanging to the right of it. icon(p, cx, cy) draws the picture on it."""
    p.rect(x, y, x + w + 4, y + 1, IRON)
    p.px(x + 1, y + 2, IRON)
    p.line(x, y + 6, x + 6, y, IRON)
    # Chains.
    p.vline(x + 4, y + 2, y + 4, (90, 90, 100))
    p.vline(x + w + 1, y + 2, y + 4, (90, 90, 100))
    bx0, by0 = x + 2, y + 5
    bx1, by1 = bx0 + w, by0 + h
    p.rect(bx0, by0, bx1, by1, board)
    p.hline(bx0, bx1, by0 + 1, light(board, 1.2))
    p.hline(bx0, bx1, by1 - 1, shade(board, 0.75))
    p.frame(bx0, by0, bx1, by1, OUTLINE)
    if icon:
        icon(p, (bx0 + bx1) // 2, (by0 + by1) // 2)


def icon_sack(p, cx, cy):
    sack = (226, 204, 150)
    p.ellipse(cx, cy + 1, 4, 3.5, sack)
    p.rect(cx - 2, cy - 4, cx + 2, cy - 2, sack)
    p.hline(cx - 2, cx + 2, cy - 3, (150, 90, 50))
    p.px(cx - 2, cy, light(sack, 1.1))
    p.px(cx + 3, cy + 2, shade(sack, 0.75))
    p.px(cx, cy + 1, (150, 90, 50))


def icon_mug(p, cx, cy):
    mug = (196, 140, 70)
    p.rect(cx - 3, cy - 2, cx + 2, cy + 4, mug)
    p.vline(cx - 2, cy - 1, cy + 3, light(mug, 1.2))
    p.hline(cx - 3, cx + 2, cy, shade(mug, 0.7))
    p.hline(cx - 3, cx + 2, cy + 3, shade(mug, 0.7))
    p.vline(cx + 4, cy - 1, cy + 2, mug)
    p.px(cx + 3, cy - 1, mug)
    p.px(cx + 3, cy + 2, mug)
    p.rect(cx - 4, cy - 5, cx + 3, cy - 3, WHITE)
    p.px(cx - 4, cy - 2, WHITE)
    p.px(cx + 1, cy - 2, WHITE)


LETTERS = {
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "N": ["#..#", "##.#", "#.##", "#..#", "#..#"],
}


def icon_inn(p, cx, cy):
    """INN in gold letters, a little crescent moon above."""
    word = "INN"
    width = sum(len(LETTERS[ch][0]) + 1 for ch in word) - 1
    x = cx - width // 2
    for ch in word:
        rows = LETTERS[ch]
        for yy, row in enumerate(rows):
            for xx, mark in enumerate(row):
                if mark == "#":
                    p.px(x + xx, cy - 1 + yy, GOLD)
                    p.px(x + xx, cy + yy, shade(GOLD, 0.55)) if yy == len(rows) - 1 else None
        x += len(rows[0]) + 1
    p.px(cx + 5, cy - 4, GOLD)
    p.px(cx + 6, cy - 5, GOLD)
    p.px(cx + 6, cy - 3, GOLD)


def awning(p, x0, y0, x1, depth, colors):
    """A striped cloth awning with a scalloped edge."""
    for y in range(y0, y0 + depth):
        t = (y - y0) / max(1, depth - 1)
        lx = int(round(x0 - 2 * t))
        rx = int(round(x1 + 2 * t))
        for x in range(lx, rx + 1):
            stripe = ((x - x0) // 6) % 2
            c = colors[stripe]
            if y == y0:
                c = light(c, 1.15)
            elif y >= y0 + depth - 2:
                c = shade(c, 0.85)
            p.px(x, y, c)
    # The scallops.
    by = y0 + depth
    for x in range(x0 - 2, x1 + 3):
        stripe = ((x - x0) // 6) % 2
        k = (x - x0) % 6
        if k in (1, 2, 3, 4):
            p.px(x, by, shade(colors[stripe], 0.85))
        if k in (2, 3):
            p.px(x, by + 1, shade(colors[stripe], 0.7))


def goods_window(p, x0, y0, w, h):
    """A big shop window full of goods: apples, a sack, jars and a loaf."""
    x1, y1 = x0 + w - 1, y0 + h - 1
    p.rect(x0, y0, x1, y1, BEAM)
    p.rect(x0 + 2, y0 + 2, x1 - 2, y1 - 2, (60, 80, 104))
    # A shelf and goods.
    sy = y0 + h // 2
    p.hline(x0 + 2, x1 - 2, sy, (150, 100, 60))
    p.hline(x0 + 2, x1 - 2, sy + 1, (100, 66, 40))
    for i, gx in enumerate(range(x0 + 4, x1 - 4, 6)):
        kind = i % 4
        if kind == 0:  # a jar of honey
            p.rect(gx, sy - 5, gx + 3, sy - 1, (230, 170, 60))
            p.hline(gx, gx + 3, sy - 6, (180, 180, 190))
            p.px(gx, sy - 4, (255, 230, 140))
        elif kind == 1:  # apples
            p.ellipse(gx + 1, sy - 2, 1.6, 1.6, (210, 50, 50))
            p.ellipse(gx + 3.5, sy - 2, 1.6, 1.6, (190, 40, 46))
            p.px(gx + 1, sy - 3, (255, 140, 140))
        elif kind == 2:  # a bottle
            p.rect(gx + 1, sy - 6, gx + 2, sy - 1, (80, 160, 120))
            p.px(gx + 1, sy - 7, (140, 100, 60))
            p.px(gx + 1, sy - 5, (170, 230, 190))
        else:  # a loaf
            p.ellipse(gx + 2, sy - 2, 2.6, 1.6, (200, 140, 70))
            p.px(gx + 1, sy - 3, (240, 190, 110))
    for i, gx in enumerate(range(x0 + 3, x1 - 4, 7)):
        if i % 2 == 0:  # a sack
            p.ellipse(gx + 2, y1 - 5, 2.8, 2.6, (226, 204, 150))
            p.px(gx + 1, y1 - 6, (250, 236, 200))
        else:  # a cheese wheel
            p.ellipse(gx + 2, y1 - 4, 2.6, 1.6, (240, 200, 80))
            p.px(gx + 2, y1 - 4, (200, 150, 50))
    # Reflections on the glass.
    for k in range(5):
        p.px(x0 + 4 + k, y0 + 3 + k, (150, 186, 214))
    p.frame(x0, y0, x1, y1, OUTLINE)
    p.hline(x0 - 1, x1 + 1, y1 + 1, light(BEAM, 1.3))
    p.hline(x0 - 1, x1 + 1, y1 + 2, OUTLINE)


def barrel(p, x, y, w=10, h=12, color=(150, 96, 52)):
    """A small barrel standing with its bottom on row y."""
    top = y - h + 1
    p.rect(x + 1, top, x + w - 2, y, color)
    p.vline(x, top + 2, y - 2, color)
    p.vline(x + w - 1, top + 2, y - 2, color)
    p.vline(x + 2, top + 1, y - 1, light(color, 1.2))
    p.vline(x + w - 3, top + 1, y - 1, shade(color, 0.75))
    for by in (top + 2, y - 2):
        p.hline(x, x + w - 1, by, IRON)
    p.hline(x + 1, x + w - 2, top, shade(color, 0.7))


def lantern(p, x, y):
    """A wall lantern on a bracket, lit."""
    p.hline(x, x + 3, y, IRON)
    p.vline(x + 3, y, y + 2, IRON)
    p.rect(x + 1, y + 3, x + 5, y + 8, IRON)
    p.rect(x + 2, y + 4, x + 4, y + 7, GLOW)
    p.px(x + 3, y + 5, WHITE)
    p.hline(x + 1, x + 5, y + 9, IRON)


# ---------------------------------------------------------------------------
# The three buildings.
# ---------------------------------------------------------------------------

def general_store():
    w, h = 160, 120
    p = Pic(w, h)
    roof = (84, 98, 128)
    # Chimney behind the roof.
    chimney(p, 118, 4, 30, 11, brick=True, color=(150, 82, 66))
    # The roof: a band leaning out at the bottom.
    slate_roof(p, 12, 14, 147, 50, roof, 10, 10)
    roof_ridge(p, 12, 147, 15, roof)
    # Walls: plaster and timber above a stone footing.
    plaster_frame(p, 6, 51, 153, 102, beams=(6, 50, 104, 151),
                  diagonals=((9, 54, 22, 72), (148, 54, 135, 72)))
    stone_wall(p, 4, 103, 155, 119, seed=11)
    eaves(p, 2, 157, 50, roof, 6, 153)
    # The door on the left, with a sign beside it.
    door(p, 24, 74, 16, 45, color=(64, 104, 72))
    hanging_sign(p, 42, 58, 16, 12, board=(70, 110, 80), icon=icon_sack)
    # The shop window under a striped awning.
    goods_window(p, 62, 70, 64, 30)
    awning(p, 60, 56, 127, 9, [(70, 140, 90), (240, 232, 210)])
    # A small window on the right.
    window(p, 134, 66, 12, 14, shutters=(70, 120, 84))
    # Crates and a barrel by the wall.
    barrel(p, 132, 117, 10, 12)
    p.rect(143, 108, 154, 117, (176, 124, 70))
    p.frame(143, 108, 154, 117, OUTLINE)
    p.line(144, 109, 153, 116, (120, 80, 46))
    p.outline()
    return p


def tavern():
    w, h = 176, 128
    p = Pic(w, h)
    roof = ROOF_RED
    chimney(p, 26, 0, 30, 13, brick=False, color=(140, 134, 140))
    tile_roof(p, 14, 12, 161, 50, roof, 10, 10)
    roof_ridge(p, 14, 161, 13, roof)
    # Upper walls: dark timber planks. Lower: stone.
    plank_wall(p, 6, 51, 169, 80, color=(130, 80, 50), step=5, seed=5)
    p.rect(6, 51, 169, 53, BEAM)
    stone_wall(p, 4, 81, 171, 127, seed=21, color=(150, 142, 138))
    p.rect(4, 80, 171, 82, BEAM)
    p.hline(4, 171, 80, light(BEAM, 1.2))
    eaves(p, 4, 171, 50, roof, 6, 169)
    # Upper windows, warm and lit.
    for wx in (18, 64, 98, 144):
        window(p, wx, 57, 14, 16, lit=True)
    # The wide double door in the middle with lanterns.
    door(p, 74, 92, 28, 35, color=(110, 62, 40), double=True)
    lantern(p, 64, 88)
    lantern(p, 106, 88)
    # The sign over the door on a bracket.
    hanging_sign(p, 112, 84, 18, 14, board=(44, 84, 76), icon=icon_mug)
    # Lower windows, lit.
    window(p, 20, 94, 18, 16, lit=True)
    window(p, 140, 94, 18, 16, lit=True)
    # Barrels by the door.
    barrel(p, 46, 126, 11, 13)
    barrel(p, 57, 126, 11, 13, color=(136, 86, 48))
    barrel(p, 50, 113, 11, 12, color=(160, 104, 56))
    p.outline()
    return p


def inn():
    w, h = 176, 152
    p = Pic(w, h)
    roof = (62, 112, 84)
    chimney(p, 134, 2, 34, 12, brick=True, color=(150, 82, 66))
    slate_roof(p, 14, 14, 161, 52, roof, 10, 10, seed=7)
    roof_ridge(p, 14, 161, 15, roof)
    # Two dormer windows in the roof.
    for dx in (42, 116):
        p.poly([(dx - 2, 30), (dx + 9, 21), (dx + 20, 30)], shade(roof, 0.8))
        p.line(dx - 2, 30, dx + 9, 21, light(roof, 1.25))
        p.rect(dx, 30, dx + 18, 48, PLASTER)
        window(p, dx + 3, 32, 12, 13)
    # Upper floor: plaster and timber, windows with flower boxes.
    plaster_frame(p, 6, 53, 169, 96, beams=(6, 60, 114, 167),
                  diagonals=((9, 56, 24, 76), (164, 56, 149, 76)))
    eaves(p, 4, 171, 52, roof, 6, 169)
    for wx in (28, 80, 132):
        window(p, wx, 60, 16, 18, box=(140, 86, 52))
    # Lower floor: stone.
    stone_wall(p, 4, 97, 171, 151, seed=31, color=(160, 152, 140))
    p.rect(4, 96, 171, 98, BEAM)
    p.hline(4, 171, 96, light(BEAM, 1.2))
    door(p, 80, 112, 18, 39, color=(130, 60, 60))
    lantern(p, 102, 108)
    hanging_sign(p, 52, 102, 20, 12, board=(70, 60, 110), icon=icon_inn)
    window(p, 20, 112, 18, 16, shutters=(130, 60, 60))
    window(p, 128, 112, 18, 16, lit=True, shutters=(130, 60, 60))
    # A bench by the door.
    p.rect(108, 140, 124, 143, (150, 100, 60))
    p.hline(108, 124, 140, light((150, 100, 60), 1.2))
    p.vline(109, 144, 150, (100, 66, 40))
    p.vline(123, 144, 150, (100, 66, 40))
    p.outline()
    return p


# ---------------------------------------------------------------------------
# Tiles. Each new tile starts from a tile already in the sheet (water, sand,
# planks, cobbles, the wooden floor or the wall), so it matches them.
# ---------------------------------------------------------------------------

TILE_OUTLINE = (50, 43, 40)
WOOD = (187, 117, 71)
WOOD_LIGHT = (222, 162, 104)
WOOD_MID = (154, 93, 63)
WOOD_DARK = (113, 65, 59)

# The colours of the shallow water tile, and the darker blues of deep water.
DEEP = {
    (36, 159, 222): (24, 104, 176),
    (40, 186, 216): (34, 134, 196),
    (30, 134, 206): (18, 84, 152),
    (166, 252, 219): (104, 196, 222),
    (32, 214, 199): (30, 156, 186),
    (254, 243, 192): (190, 220, 232),
}
SHELF = (124, 214, 232)


def crop(sheet, tx, ty):
    """A 32 x 32 tile of a sheet as a Pic."""
    p = Pic(T, T)
    p.a[:, :] = np.array(sheet.crop((tx * T, ty * T, tx * T + T, ty * T + T)).convert("RGBA"))
    return p


def deepen(p):
    """The water colours of a tile turned into deep water colours."""
    out = Pic(T, T)
    out.a[:] = p.a
    for old, new in DEEP.items():
        mask = np.all(p.a[:, :, :3] == old, axis=2)
        out.a[mask, :3] = new
    return out


def deep_edge(shallow, deep, top=False, bottom=False, left=False, right=False):
    """Deep water with shallow water along some of its sides. The line
    between them waves a little (the same at both ends, so edge tiles join
    up), with a pale line where the sea floor drops away."""
    p = Pic(T, T)

    def edge(i):
        return 9 + 1.6 * math.sin(i * math.tau / 32.0) + 0.8 * math.sin(i * math.tau / 16.0 + 1)

    for y in range(T):
        for x in range(T):
            d = 99.0
            if top:
                d = min(d, y - edge(x))
            if bottom:
                d = min(d, (T - 1 - y) - edge(x))
            if left:
                d = min(d, x - edge(y))
            if right:
                d = min(d, (T - 1 - x) - edge(y))
            src = shallow if d < 0 else deep
            p.a[y, x] = src.a[y, x]
            if 0 <= d < 1:
                p.a[y, x, :3] = SHELF
            elif 1 <= d < 2.2:
                p.a[y, x, :3] = DEEP[(30, 134, 206)]
    return p


def object_on(base, draw):
    """base with something drawn on top: draw(p) paints it on a clear Pic,
    which gets a dark outline before going onto the base."""
    thing = Pic(T, T)
    draw(thing)
    thing.outline(TILE_OUTLINE)
    out = Pic(T, T)
    out.a[:] = base.a
    out.paste(thing, 0, 0)
    return out


def shadow(p, cx, cy, rx, ry):
    """A soft dark oval on the ground under something."""
    for y in range(T):
        for x in range(T):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0 and p.a[y, x, 3] > 0:
                p.a[y, x, :3] = (p.a[y, x, :3] * 0.72).astype(np.uint8)


def with_shadow(base, cx, cy, rx, ry):
    out = Pic(T, T)
    out.a[:] = base.a
    shadow(out, cx, cy, rx, ry)
    return out


# --- Overworld tiles -------------------------------------------------------

def dock_end(deep_dock):
    """The south end of a dock over deep water: the planks stop and two posts
    go down into the water."""
    p = Pic(T, T)
    p.a[:] = deep_dock.a
    water = deepen(DEEP_SOURCE)
    p.a[20:, :] = water.a[20:, :]
    # The last plank and the beam under it.
    p.rect(3, 15, 28, 19, WOOD_MID)
    p.hline(3, 28, 15, WOOD_LIGHT)
    p.rect(2, 19, 29, 20, TILE_OUTLINE)
    for x in (4, 25):
        p.rect(x, 21, x + 3, 27, WOOD_DARK)
        p.vline(x, 21, 27, WOOD_MID)
        p.vline(x + 3, 21, 27, TILE_OUTLINE)
        p.hline(x - 1, x + 4, 28, DEEP[(166, 252, 219)])
        p.px(x - 2, 29, DEEP[(166, 252, 219)])
        p.px(x + 5, 29, DEEP[(166, 252, 219)])
    return p


def post_in_water(deep):
    def draw(p):
        p.ellipse(15.5, 10, 6, 3, WOOD_LIGHT)
        p.rect(10, 10, 21, 25, WOOD_MID)
        p.vline(11, 11, 25, WOOD_LIGHT)
        p.vline(20, 11, 25, WOOD_DARK)
        for y in (15, 21):
            p.hline(10, 21, y, WOOD_DARK)
        p.ellipse(15.5, 10, 4.5, 2, WOOD)
        p.px(14, 10, WOOD_DARK)
        p.px(16, 9, WOOD_DARK)
        # A rope tied round it.
        p.hline(10, 21, 13, (210, 190, 140))
        p.px(21, 14, (210, 190, 140))
    out = object_on(deep, draw)
    for x in range(8, 24):
        out.px(x, 26, DEEP[(166, 252, 219)] if x % 3 else SHELF)
    out.px(7, 27, SHELF)
    out.px(24, 27, SHELF)
    return out


def rowboat(deep, half):
    """A small rowing boat tied up, seen from above; half 0 is the bow (left),
    1 the stern (right)."""
    big = Pic(64, T)
    big.a[:, :32] = deep.a
    big.a[:, 32:] = deep.a
    hull = Pic(64, T)
    pts = [(4, 16), (12, 7), (52, 7), (60, 11), (60, 21), (52, 25), (12, 25)]
    hull.poly(pts, (150, 92, 56))
    inner = [(9, 16), (15, 10), (50, 10), (56, 13), (56, 19), (50, 22), (15, 22)]
    hull.poly(inner, (196, 140, 84))
    # Planks along the inside, and two seats.
    for y in (13, 16, 19):
        hull.hline(14, 54, y, (170, 116, 70))
    for x in (24, 42):
        hull.rect(x, 10, x + 3, 22, (130, 80, 48))
        hull.vline(x, 10, 22, (170, 110, 66))
    # Oars resting in the boat.
    hull.line(18, 12, 46, 20, (230, 200, 140))
    hull.line(18, 13, 46, 21, (190, 150, 96))
    hull.rect(44, 19, 49, 21, (230, 200, 140))
    # Paint stripe along the gunwale.
    for x in range(12, 53):
        hull.px(x, 8, (60, 120, 160))
        hull.px(x, 24, (40, 90, 130))
    hull.outline(TILE_OUTLINE)
    # Ripples round the hull.
    for x in range(10, 56, 3):
        big.px(x, 27, DEEP[(166, 252, 219)])
    big.px(2, 18, DEEP[(166, 252, 219)])
    big.px(62, 15, DEEP[(166, 252, 219)])
    big.paste(hull, 0, 0)
    # The rope from the bow to the left edge (the post next to it).
    for x in range(0, 6):
        big.px(x, 15 + (x % 2), (210, 190, 140))
    p = Pic(T, T)
    p.a[:] = big.a[:, half * T:(half + 1) * T]
    return p


def rope_coil(planks):
    def draw(p):
        rope = (214, 186, 130)
        p.ellipse(15.5, 17, 9, 6, rope)
        p.ellipse(15.5, 17, 6.5, 4.2, shade(rope, 0.8))
        p.ellipse(15.5, 17, 4.5, 2.8, rope)
        p.ellipse(15.5, 17, 2.2, 1.2, WOOD_DARK)
        for a in range(0, 360, 30):
            x = 15.5 + 9 * math.cos(math.radians(a))
            y = 17 + 6 * math.sin(math.radians(a))
            p.px(int(x), int(y), shade(rope, 0.7))
        p.line(23, 19, 28, 25, rope)
        p.line(23, 20, 28, 26, shade(rope, 0.75))
    return object_on(with_shadow(planks, 16, 20, 11, 6), draw)


def crab_pots(planks):
    def pot(p, x, y):
        frame = (120, 84, 50)
        net = (90, 120, 110)
        p.rect(x, y, x + 11, y + 9, frame)
        for xx in range(x + 1, x + 11):
            for yy in range(y + 1, y + 9):
                p.px(xx, yy, net if (xx + yy) % 2 else (70, 96, 90))
        p.hline(x, x + 11, y, light(frame, 1.3))
        p.vline(x + 6, y, y + 9, frame)
        p.hline(x, x + 11, y + 5, frame)

    def draw(p):
        pot(p, 3, 18)
        pot(p, 17, 18)
        pot(p, 10, 8)
        # A red buoy on top.
        p.ellipse(16, 6, 3, 3, (220, 60, 50))
        p.px(15, 5, (255, 160, 140))
    return object_on(with_shadow(planks, 16, 26, 14, 4), draw)


def drying_rack(sand):
    def draw(p):
        pole = (130, 88, 52)
        p.rect(3, 6, 5, 28, pole)
        p.rect(26, 6, 28, 28, pole)
        p.rect(3, 6, 28, 8, light(pole, 1.2))
        p.hline(3, 28, 8, pole)
        # Three fish hung by the tail.
        for i, fx in enumerate((9, 15, 21)):
            color = [(150, 170, 190), (200, 150, 110), (170, 190, 150)][i]
            p.vline(fx + 1, 9, 10, (210, 190, 140))
            p.rect(fx, 11, fx + 2, 20, color)
            p.px(fx - 1, 11, color)
            p.px(fx + 3, 11, color)
            p.vline(fx, 12, 19, light(color, 1.2))
            p.px(fx + 1, 19, (30, 30, 40))
            p.hline(fx, fx + 2, 21, shade(color, 0.8))
    return object_on(with_shadow(sand, 16, 28, 14, 3), draw)


def lamp_post(cobble):
    def draw(p):
        p.rect(14, 10, 17, 28, IRON)
        p.vline(14, 10, 28, (90, 90, 104))
        p.rect(12, 27, 19, 29, IRON)
        p.rect(11, 1, 20, 3, IRON)
        p.rect(12, 4, 19, 10, IRON)
        p.rect(13, 5, 18, 9, GLOW)
        p.rect(15, 6, 16, 8, WHITE)
        p.hline(13, 18, 9, GLOW_DEEP)
    return object_on(with_shadow(cobble, 16, 29, 7, 2), draw)


def fish_barrel(planks):
    def draw(p):
        color = (150, 96, 52)
        p.ellipse(15.5, 10, 10, 5, shade(color, 0.85))
        p.rect(6, 10, 25, 27, color)
        p.ellipse(15.5, 27, 10, 3, color)
        p.vline(8, 11, 27, light(color, 1.2))
        p.vline(23, 11, 27, shade(color, 0.7))
        for y in (14, 23):
            p.hline(6, 25, y, IRON)
        # Fish heaped in the top.
        p.ellipse(15.5, 10, 8, 3.5, (150, 176, 196))
        for fx, fy in ((10, 9), (15, 11), (19, 9), (13, 8)):
            p.hline(fx, fx + 4, fy, (196, 214, 226))
            p.px(fx + 4, fy, (40, 40, 50))
        p.px(16, 8, (230, 120, 90))
    return object_on(with_shadow(planks, 16, 28, 11, 3), draw)


# --- Interior tiles ----------------------------------------------------------

def counter(floor, part, top_color, front_color, extra=None):
    """A long counter seen from above and in front: a polished top and a
    panelled front. part: "left", "middle" or "right"."""
    def draw(p):
        x0 = 4 if part == "left" else 0
        x1 = 27 if part == "right" else 31
        p.rect(x0, 6, x1, 14, top_color)
        p.hline(x0, x1, 6, light(top_color, 1.25))
        p.hline(x0, x1, 7, light(top_color, 1.1))
        p.hline(x0, x1, 14, shade(top_color, 0.7))
        p.rect(x0, 15, x1, 29, front_color)
        p.hline(x0, x1, 15, shade(front_color, 0.7))
        # Panels in the front.
        for px0 in range(x0 + 2, x1 - 4, 10):
            px1 = min(px0 + 7, x1 - 2)
            p.frame(px0, 17, px1, 27, shade(front_color, 0.7))
            p.hline(px0 + 1, px1 - 1, 18, light(front_color, 1.15))
        if extra:
            extra(p)
    return object_on(with_shadow(floor, 16, 30, 16, 2), draw)


def mug(p, x, y):
    p.rect(x, y, x + 3, y + 4, (196, 140, 70))
    p.vline(x + 4, y + 1, y + 3, (196, 140, 70))
    p.rect(x, y - 1, x + 3, y, WHITE)
    p.px(x + 1, y + 1, (240, 190, 110))


def bar_stool(floor):
    def draw(p):
        leg = (110, 70, 44)
        p.line(10, 16, 7, 28, leg)
        p.line(21, 16, 24, 28, leg)
        p.vline(16, 18, 29, leg)
        p.hline(9, 22, 23, leg)
        p.ellipse(15.5, 14, 8, 4, (170, 50, 52))
        p.ellipse(14.5, 13, 5, 2, (210, 80, 80))
        p.px(12, 12, (250, 150, 150))
    return object_on(with_shadow(floor, 16, 28, 9, 3), draw)


def kegs(floor):
    """Two barrels lying on a rack, one on the other, a tap in each end."""
    def keg(p, y):
        color = (160, 104, 56)
        p.rect(5, y, 26, y + 9, color)
        p.vline(4, y + 1, y + 8, color)
        p.vline(27, y + 1, y + 8, color)
        p.hline(5, 26, y + 1, light(color, 1.25))
        p.hline(5, 26, y + 8, shade(color, 0.7))
        for x in (8, 15, 16, 23):
            p.vline(x, y, y + 9, IRON if x in (8, 23) else shade(color, 0.8))
        p.rect(14, y + 4, 17, y + 6, (200, 200, 210))
        p.px(15, y + 7, (200, 200, 210))
        p.px(16, y + 7, (230, 190, 100))

    def draw(p):
        rack = (100, 64, 40)
        p.rect(3, 26, 28, 29, rack)
        p.hline(3, 28, 26, light(rack, 1.2))
        p.vline(4, 6, 29, rack)
        p.vline(27, 6, 29, rack)
        keg(p, 5)
        keg(p, 16)
    return object_on(with_shadow(floor, 16, 30, 15, 2), draw)


def bottle_shelf(wall):
    def draw(p):
        board = (150, 100, 60)
        colors = [(70, 150, 90), (160, 60, 60), (90, 110, 170), (200, 160, 60), (120, 70, 140)]
        for i, sy in enumerate((14, 27)):
            p.rect(2, sy, 29, sy + 2, board)
            p.hline(2, 29, sy, light(board, 1.2))
            for j, bx in enumerate(range(4, 28, 5)):
                c = colors[(i * 2 + j) % len(colors)]
                h = 8 if (i + j) % 3 else 10
                p.rect(bx, sy - h + 2, bx + 2, sy - 1, c)
                p.px(bx + 1, sy - h + 1, c)
                p.px(bx + 1, sy - h, (140, 100, 60))
                p.vline(bx, sy - h + 3, sy - 2, light(c, 1.4))
    return object_on(wall, draw)


def round_table(floor):
    """A round table with a mug, a candle and a plate of fish."""
    def draw(p):
        wood = (124, 76, 46)
        p.rect(14, 18, 17, 28, shade(wood, 0.7))
        p.rect(10, 27, 21, 28, shade(wood, 0.7))
        p.ellipse(15.5, 13, 13, 8, wood)
        p.ellipse(14.5, 12, 10, 5.5, light(wood, 1.12))
        p.hline(5, 26, 20, shade(wood, 0.7))
        mug(p, 6, 10)
        # A candle at the back.
        p.rect(16, 5, 18, 9, (244, 240, 226))
        p.px(17, 3, GLOW)
        p.px(17, 4, GLOW_DEEP)
        # A plate with a fish on it, to the right.
        p.ellipse(20, 14, 4, 2, (230, 230, 236))
        p.hline(18, 22, 14, (220, 150, 100))
        p.px(23, 13, (220, 150, 100))
        p.px(23, 15, (220, 150, 100))
    return object_on(with_shadow(floor, 16, 28, 12, 3), draw)


def ship_wheel(wall):
    """A ship's wheel hung on the wall: a thick rim, eight spokes ending in
    handles, a brass hub."""
    def draw(p):
        wood = (170, 112, 60)
        dark = shade(wood, 0.7)
        cx = cy = 15.5
        for a in range(0, 360, 45):
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            p.line(int(round(cx + 3 * ca)), int(round(cy + 3 * sa)),
                   int(round(cx + 13 * ca)), int(round(cy + 13 * sa)), wood)
            p.ellipse(cx + 13 * ca, cy + 13 * sa, 1.3, 1.3, light(wood, 1.15))
        for y in range(T):
            for x in range(T):
                d = math.hypot(x - cx, y - cy)
                if 7.6 <= d <= 10.4:
                    lit = (x - cx) + (y - cy) < 0
                    p.px(x, y, light(wood, 1.12) if lit and d < 9 else
                         dark if d > 9.6 else wood)
        p.ellipse(cx, cy, 3, 3, GOLD)
        p.ellipse(cx - 0.5, cy - 0.5, 1.2, 1.2, (255, 236, 160))
    return object_on(wall, draw)


def goods_shelf(wall):
    def draw(p):
        board = (150, 100, 60)
        for sy in (14, 27):
            p.rect(1, sy, 30, sy + 2, board)
            p.hline(1, 30, sy, light(board, 1.2))
        # Top shelf: jars and a bolt of cloth.
        for jx, c in ((3, (230, 170, 60)), (9, (190, 80, 70)), (15, (120, 170, 90))):
            p.rect(jx, 7, jx + 4, 13, c)
            p.hline(jx, jx + 4, 6, (180, 180, 190))
            p.vline(jx + 1, 8, 12, light(c, 1.3))
        p.rect(21, 8, 29, 13, (90, 110, 180))
        p.vline(21, 8, 13, (140, 160, 220))
        p.hline(21, 29, 10, (60, 80, 140))
        # Bottom shelf: loaves, a candle box and soap.
        p.ellipse(6, 24, 4, 2.5, (200, 140, 70))
        p.px(4, 23, (240, 190, 110))
        p.rect(12, 20, 19, 26, (176, 130, 80))
        p.hline(12, 19, 20, light((176, 130, 80), 1.2))
        p.vline(14, 18, 19, (240, 236, 220))
        p.vline(17, 18, 19, (240, 236, 220))
        p.rect(22, 22, 28, 26, (220, 200, 230))
        p.px(23, 23, WHITE)
    return object_on(wall, draw)


def apple_barrel(floor):
    def draw(p):
        color = (150, 96, 52)
        p.rect(7, 12, 24, 28, color)
        p.vline(9, 12, 28, light(color, 1.2))
        p.vline(22, 12, 28, shade(color, 0.7))
        for y in (15, 24):
            p.hline(7, 24, y, IRON)
        p.ellipse(15.5, 11, 9, 4, shade(color, 0.7))
        for ax, ay in ((10, 10), (14, 9), (18, 10), (21, 11), (12, 12), (16, 11)):
            p.ellipse(ax, ay, 2, 2, (210, 50, 50))
            p.px(ax - 1, ay - 1, (255, 150, 140))
        p.px(14, 7, (90, 160, 60))
    return object_on(with_shadow(floor, 16, 29, 11, 2), draw)


def flour_sacks(floor):
    def sack(p, x, y, w, h):
        color = (226, 210, 166)
        p.ellipse(x + w / 2, y + h / 2, w / 2, h / 2, color)
        p.rect(x + w // 2 - 2, y - 3, x + w // 2 + 2, y + 1, color)
        p.hline(x + w // 2 - 2, x + w // 2 + 2, y - 1, (150, 100, 60))
        p.px(x + 3, y + 3, light(color, 1.1))
        p.px(x + w // 2, y + h // 2, (180, 110, 70))
        p.px(x + w // 2 + 1, y + h // 2, (180, 110, 70))

    def draw(p):
        sack(p, 2, 14, 14, 15)
        sack(p, 15, 12, 15, 17)
    return object_on(with_shadow(floor, 16, 29, 14, 2), draw)


def rod_rack(wall):
    def draw(p):
        board = (130, 86, 52)
        p.rect(2, 6, 29, 8, board)
        p.rect(2, 24, 29, 26, board)
        for i, rx in enumerate((6, 13, 20, 26)):
            p.vline(rx, 3, 29, (150, 110, 70) if i % 2 else (90, 70, 50))
            p.px(rx, 2, (200, 200, 210))
            p.rect(rx - 1, 20, rx + 1, 23, (60, 60, 70))
            p.px(rx + 1, 14, (230, 230, 220))
            p.px(rx + 2, 15, (230, 230, 220))
        # A float hung on a hook.
        p.px(16, 12, (220, 60, 50))
        p.px(16, 13, WHITE)
    return object_on(wall, draw)


def fish_crate(floor):
    def draw(p):
        wood = (176, 124, 70)
        p.rect(3, 9, 28, 27, wood)
        p.rect(5, 11, 26, 20, (210, 230, 240))
        for fx, fy, c in ((6, 13, (150, 170, 190)), (14, 12, (200, 150, 110)),
                          (8, 17, (170, 190, 150)), (17, 16, (150, 170, 190))):
            p.hline(fx, fx + 7, fy, c)
            p.hline(fx + 1, fx + 6, fy + 1, shade(c, 0.85))
            p.px(fx + 7, fy, (40, 40, 50))
            p.px(fx - 1, fy - 1, c)
            p.px(fx - 1, fy + 2, c)
        for x in range(5, 27, 4):
            p.px(x, 11, WHITE)
        p.rect(3, 21, 28, 27, shade(wood, 0.9))
        p.hline(3, 28, 21, light(wood, 1.2))
        p.vline(10, 22, 27, shade(wood, 0.7))
        p.vline(21, 22, 27, shade(wood, 0.7))
    return object_on(with_shadow(floor, 16, 29, 14, 2), draw)


def inn_bed(floor, part):
    """A bed with a red quilt, from above: part 0 the head (pillow), 1 the
    foot. Placed one above the other."""
    def draw(p):
        frame = (130, 84, 50)
        quilt = (170, 50, 60)
        if part == 0:
            p.rect(3, 2, 28, 7, frame)
            p.hline(3, 28, 2, light(frame, 1.25))
            p.rect(5, 8, 26, 31, (236, 232, 222))
            p.rect(8, 10, 23, 17, (250, 248, 244))
            p.hline(8, 23, 17, (210, 206, 200))
            p.rect(5, 21, 26, 31, quilt)
            p.hline(5, 26, 21, light(quilt, 1.3))
            p.hline(5, 26, 22, light(quilt, 1.12))
            p.vline(3, 8, 31, frame)
            p.vline(28, 8, 31, frame)
        else:
            p.rect(5, 0, 26, 24, quilt)
            for y in range(4, 24, 8):
                p.hline(5, 26, y, shade(quilt, 0.8))
            for x in range(10, 26, 8):
                p.vline(x, 0, 24, shade(quilt, 0.8))
            for y in range(0, 24, 8):
                for x in range(6, 26, 8):
                    p.px(x, y + 1, GOLD)
            p.vline(3, 0, 27, frame)
            p.vline(28, 0, 27, frame)
            p.rect(3, 25, 28, 29, frame)
            p.hline(3, 28, 25, light(frame, 1.25))
    base = floor if part == 0 else with_shadow(floor, 16, 30, 14, 2)
    return object_on(base, draw)


def night_stand(floor):
    def draw(p):
        wood = (150, 100, 60)
        p.rect(7, 12, 24, 28, wood)
        p.rect(7, 12, 24, 15, light(wood, 1.15))
        p.frame(9, 18, 22, 25, shade(wood, 0.7))
        p.px(15, 21, GOLD)
        p.px(16, 21, GOLD)
        # A candle in a holder.
        p.ellipse(15.5, 11, 3, 1.4, (190, 190, 200))
        p.rect(14, 5, 17, 10, (244, 240, 226))
        p.px(15, 3, GLOW)
        p.px(15, 4, GLOW_DEEP)
        p.px(16, 4, GLOW)
    return object_on(with_shadow(floor, 16, 29, 10, 2), draw)


def inn_desk(floor):
    def bell(p):
        p.ellipse(22, 10, 3, 2.4, GOLD)
        p.px(22, 7, GOLD)
        p.px(21, 9, WHITE)
        p.hline(19, 25, 12, shade(GOLD, 0.6))
        # A guest book.
        p.rect(5, 9, 13, 12, (120, 50, 50))
        p.rect(6, 9, 12, 11, (240, 232, 210))
        p.vline(9, 9, 11, (180, 170, 150))
    return counter(floor, "middle", (150, 96, 60), (112, 66, 46), bell)


def key_board(wall):
    def draw(p):
        board = (150, 100, 60)
        p.rect(3, 4, 28, 26, board)
        p.frame(3, 4, 28, 26, shade(board, 0.65))
        p.hline(4, 27, 5, light(board, 1.2))
        for row, ky in enumerate((9, 18)):
            for col, kx in enumerate(range(7, 26, 6)):
                p.px(kx, ky, (200, 200, 210))
                if (row * 4 + col) % 3 != 1:
                    p.ellipse(kx, ky + 3, 1.5, 1.5, GOLD)
                    p.vline(kx, ky + 4, ky + 6, GOLD)
                    p.px(kx + 1, ky + 6, GOLD)
    return object_on(wall, draw)


def stone_floor(stone):
    p = Pic(T, T)
    p.a[:] = stone.a
    # A little darker and warmer than the stone block, so it reads as floor.
    p.a[:, :, :3] = (p.a[:, :, :3] * np.array([0.86, 0.84, 0.8])).astype(np.uint8)
    return p


def mounted_fish(wall):
    def draw(p):
        board = (120, 80, 50)
        p.poly([(3, 9), (28, 9), (30, 16), (28, 23), (3, 23), (1, 16)], board)
        p.hline(3, 28, 10, light(board, 1.2))
        fish = (90, 150, 170)
        p.ellipse(15, 16, 9, 4, fish)
        p.ellipse(14, 15, 6, 2, light(fish, 1.2))
        p.poly([(23, 16), (28, 12), (28, 20)], shade(fish, 0.85))
        p.px(9, 15, (20, 20, 30))
        p.px(8, 15, WHITE)
        p.hline(6, 8, 17, shade(fish, 0.6))
        for x in range(11, 21, 3):
            p.px(x, 18, shade(fish, 0.75))
        p.px(15, 25, GOLD)
        p.px(16, 25, GOLD)
    return object_on(wall, draw)


def wash_stand(floor):
    def draw(p):
        wood = (150, 100, 60)
        p.rect(7, 16, 24, 18, wood)
        p.vline(8, 19, 28, shade(wood, 0.7))
        p.vline(23, 19, 28, shade(wood, 0.7))
        p.hline(8, 23, 25, shade(wood, 0.7))
        p.ellipse(15.5, 13, 8, 3.5, (226, 226, 236))
        p.ellipse(15.5, 13, 6, 2.2, (120, 180, 220))
        p.px(13, 12, WHITE)
        # A jug beside it.
        p.rect(22, 6, 26, 13, (230, 230, 240))
        p.px(27, 8, (230, 230, 240))
        p.px(23, 7, WHITE)
    return object_on(with_shadow(floor, 16, 29, 10, 2), draw)


def dark_floor(floor, knot):
    p = Pic(T, T)
    p.a[:] = floor.a
    p.a[:, :, :3] = (p.a[:, :, :3] * np.array([0.7, 0.66, 0.66])).astype(np.uint8)
    if knot:
        p.ellipse(20, 13, 2, 1, shade((131, 77, 47), 0.7))
        p.px(9, 26, shade((131, 77, 47), 0.6))
    return p


def bench(floor, half):
    def draw(p):
        wood = (160, 104, 60)
        x0 = 4 if half == 0 else 0
        x1 = 31 if half == 0 else 27
        p.rect(x0, 13, x1, 18, wood)
        p.hline(x0, x1, 13, light(wood, 1.25))
        p.hline(x0, x1, 18, shade(wood, 0.7))
        for lx in ((x0 + 2,) if half == 0 else (x1 - 4,)):
            p.rect(lx, 19, lx + 2, 27, shade(wood, 0.7))
    return object_on(with_shadow(floor, 16, 27, 14, 2), draw)


def dartboard(wall):
    def draw(p):
        p.ellipse(15.5, 15.5, 11, 11, (40, 36, 40))
        for r, c in ((9.5, (230, 220, 190)), (7, (180, 50, 50)), (5, (230, 220, 190)),
                     (3, (60, 140, 80)), (1.4, (200, 50, 50))):
            p.ellipse(15.5, 15.5, r, r, c)
        for a in range(0, 360, 45):
            p.line(16, 16, int(16 + 9 * math.cos(math.radians(a))),
                   int(16 + 9 * math.sin(math.radians(a))), (40, 36, 40))
        p.ellipse(15.5, 15.5, 1.4, 1.4, (200, 50, 50))
        # Two darts stuck in it.
        p.line(19, 12, 24, 7, (200, 200, 210))
        p.px(25, 6, (230, 80, 80))
        p.line(12, 18, 8, 22, (200, 200, 210))
        p.px(7, 23, (80, 150, 230))
    return object_on(wall, draw)


def upright_keg(floor):
    def draw(p):
        color = (160, 104, 56)
        p.ellipse(15.5, 9, 9, 4, shade(color, 0.85))
        p.rect(7, 9, 24, 27, color)
        p.ellipse(15.5, 27, 9, 2.5, color)
        p.vline(9, 10, 27, light(color, 1.2))
        p.vline(22, 10, 27, shade(color, 0.7))
        for y in (13, 23):
            p.hline(7, 24, y, IRON)
        p.ellipse(15.5, 9, 7, 2.6, light(color, 1.1))
        p.rect(14, 17, 17, 19, (190, 190, 200))
        p.px(15, 20, (190, 190, 200))
        p.px(15, 21, (230, 190, 100))
    return object_on(with_shadow(floor, 16, 29, 11, 2), draw)


def lute(floor):
    def draw(p):
        wood = (196, 136, 70)
        stand = (100, 64, 40)
        p.line(10, 28, 16, 18, stand)
        p.line(22, 28, 16, 18, stand)
        p.ellipse(16, 21, 6, 6, wood)
        p.ellipse(15, 20, 4, 4, light(wood, 1.12))
        p.ellipse(16, 21, 1.6, 1.6, (60, 36, 26))
        p.rect(15, 4, 17, 15, shade(wood, 0.8))
        p.rect(14, 2, 18, 5, shade(wood, 0.6))
        for x in (15, 17):
            p.vline(x, 5, 24, (240, 230, 200))
    return object_on(with_shadow(floor, 16, 29, 9, 2), draw)


def sea_window(wall):
    def draw(p):
        frame = (130, 84, 50)
        p.rect(4, 4, 27, 25, frame)
        p.rect(6, 6, 25, 23, (130, 190, 230))
        p.rect(6, 15, 25, 23, (40, 130, 200))
        p.hline(6, 25, 15, (200, 230, 250))
        for x in range(7, 25, 4):
            p.px(x, 18, (110, 190, 230))
            p.px(x + 2, 21, (110, 190, 230))
        # A sail on the sea and a gull.
        p.poly([(18, 9), (18, 14), (14, 14)], WHITE)
        p.hline(14, 20, 14, (120, 80, 50))
        p.px(9, 9, WHITE)
        p.px(10, 8, WHITE)
        p.px(11, 9, WHITE)
        p.vline(15, 4, 25, frame)
        p.hline(4, 27, 14, frame)
        p.rect(3, 26, 28, 27, light(frame, 1.2))
    return object_on(wall, draw)


def overworld_rows(sheet):
    """Rows 9 and 10 of the overworld sheet."""
    global DEEP_SOURCE
    water = crop(sheet, 5, 0)
    DEEP_SOURCE = water
    deep = deepen(water)
    planks = crop(sheet, 2, 5)
    sand = crop(sheet, 6, 6)
    cobble = crop(sheet, 2, 0)
    dock_v = deepen(crop(sheet, 9, 4))
    dock_h = deepen(crop(sheet, 8, 4))
    row9 = [
        deep_edge(water, deep, top=True, left=True),
        deep_edge(water, deep, top=True),
        deep_edge(water, deep, top=True, right=True),
        deep_edge(water, deep, left=True),
        deep,
        deep_edge(water, deep, right=True),
        dock_v,
        dock_end(dock_v),
        dock_h,
        post_in_water(deep),
    ]
    row10 = [
        deep_edge(water, deep, bottom=True, left=True),
        deep_edge(water, deep, bottom=True),
        deep_edge(water, deep, bottom=True, right=True),
        rowboat(deep, 0),
        rowboat(deep, 1),
        rope_coil(planks),
        crab_pots(planks),
        drying_rack(sand),
        lamp_post(cobble),
        fish_barrel(planks),
    ]
    return [row9, row10]


def desk_end(floor, part):
    """An end of the inn's desk (same wood as inn_desk): part "left" holds a
    candle, "right" a vase of flowers."""
    def candle(p):
        p.rect(9, 6, 13, 11, (90, 70, 50))
        p.rect(10, 2, 12, 8, (244, 240, 226))
        p.px(11, 0, GLOW)
        p.px(11, 1, GLOW_DEEP)

    def vase(p):
        p.vline(16, 3, 7, (90, 150, 70))
        p.line(16, 7, 12, 4, (90, 150, 70))
        p.line(16, 7, 20, 4, (90, 150, 70))
        for fx, fy, c in ((12, 3, (230, 90, 110)), (16, 2, (250, 220, 110)),
                          (20, 3, (230, 90, 110))):
            p.ellipse(fx, fy, 2, 1.6, c)
            p.px(fx, fy, light(c, 1.2) if c[0] > 240 else (250, 220, 110))
        p.rect(14, 7, 18, 11, (90, 130, 170))
        p.hline(13, 19, 7, (110, 150, 190))
        p.vline(15, 8, 10, (150, 190, 220))
    return counter(floor, part, (150, 96, 60), (112, 66, 46),
                   candle if part == "left" else vase)


def card_table(floor):
    """A round table with playing cards, a coin and two mugs."""
    def draw(p):
        wood = (124, 76, 46)
        p.rect(14, 18, 17, 28, shade(wood, 0.7))
        p.rect(10, 27, 21, 28, shade(wood, 0.7))
        p.ellipse(15.5, 13, 13, 8, wood)
        p.ellipse(14.5, 12, 10, 5.5, light(wood, 1.12))
        p.hline(5, 26, 20, shade(wood, 0.7))
        mug(p, 5, 11)
        mug(p, 23, 9)
        for cx, cy in ((12, 10), (15, 12), (18, 10)):
            p.rect(cx, cy, cx + 2, cy + 3, WHITE)
            p.px(cx + 1, cy + 1, (200, 60, 60))
        p.px(14, 16, GOLD)
        p.px(15, 16, shade(GOLD, 0.8))
    return object_on(with_shadow(floor, 16, 28, 12, 3), draw)


def barrel_table(floor):
    """An upright barrel used as a small table, with a mug and two dice."""
    def draw(p):
        color = (150, 96, 52)
        p.ellipse(15.5, 11, 10, 4.5, shade(color, 0.85))
        p.rect(6, 11, 25, 27, color)
        p.ellipse(15.5, 27, 10, 2.5, color)
        p.vline(8, 12, 27, light(color, 1.2))
        p.vline(23, 12, 27, shade(color, 0.7))
        for y in (16, 24):
            p.hline(6, 25, y, IRON)
        p.ellipse(15.5, 11, 8, 3, light(color, 1.12))
        mug(p, 9, 8)
        for dx, dy in ((17, 9), (21, 11)):
            p.rect(dx, dy, dx + 2, dy + 2, WHITE)
            p.px(dx + 1, dy + 1, (40, 36, 40))
    return object_on(with_shadow(floor, 16, 29, 12, 2), draw)


def menu_board(wall):
    """A chalk board of the tavern's meals: a fish, a bowl and lines of
    writing."""
    def draw(p):
        frame = (130, 84, 50)
        p.rect(4, 4, 27, 26, (44, 54, 50))
        p.frame(4, 4, 27, 26, frame)
        p.hline(5, 26, 5, light(frame, 1.2))
        chalk = (226, 230, 222)
        # A fish at the top.
        p.ellipse(13, 9, 4, 2, chalk)
        p.ellipse(13, 9, 2.4, 0.8, (44, 54, 50))
        p.px(18, 8, chalk)
        p.px(18, 10, chalk)
        p.px(17, 9, chalk)
        p.px(11, 8, (44, 54, 50))
        # Lines of writing and a price.
        for y, x1 in ((14, 20), (17, 23), (20, 18), (23, 21)):
            for x in range(7, x1, 2):
                p.px(x, y, chalk if (x + y) % 3 else shade(chalk, 0.8))
        p.rect(22, 19, 24, 23, GOLD)
    return object_on(wall, draw)


def notice_board(wall):
    """A cork board with notes pinned on it, one with a fish drawn on it."""
    def draw(p):
        cork = (190, 140, 90)
        p.rect(3, 4, 28, 25, cork)
        p.frame(3, 4, 28, 25, (120, 76, 46))
        for x, y in ((6, 9), (13, 14), (21, 8), (9, 19), (24, 18)):
            p.px(x, y, shade(cork, 0.85))
        papers = ((5, 7, 12, 15, WHITE), (15, 6, 25, 13, (246, 232, 190)),
                  (8, 16, 17, 23, (232, 236, 246)), (19, 15, 26, 23, WHITE))
        for x0, y0, x1, y1, c in papers:
            p.rect(x0, y0, x1, y1, c)
            p.hline(x0 + 1, x1 - 1, y0 + 2, shade(c, 0.7))
            p.px((x0 + x1) // 2, y0, (200, 60, 60))
        # The fishing notice: a little fish.
        p.hline(17, 21, 10, (60, 110, 160))
        p.hline(18, 20, 11, (60, 110, 160))
        p.px(22, 9, (60, 110, 160))
        p.px(22, 11, (60, 110, 160))
        for y in (19, 21):
            p.hline(10, 15, y, (120, 120, 130))
    return object_on(wall, draw)


def potted_fern(floor):
    def draw(p):
        leaf = (76, 150, 68)
        # Fronds of little leaves spreading up and out of the pot.
        for tx, ty in ((4, 12), (9, 5), (16, 2), (23, 5), (28, 12)):
            for i in range(1, 6):
                t = i / 5.0
                x = 16 + (tx - 16) * t
                y = 20 + (ty - 20) * t - 2.0 * math.sin(t * math.pi)
                r = 2.6 - t * 1.2
                p.ellipse(x, y, r, r * 0.8, leaf if i % 2 else shade(leaf, 0.85))
                p.px(int(round(x)), int(round(y - r * 0.5)), light(leaf, 1.35))
        pot = (170, 96, 64)
        p.rect(10, 20, 21, 28, pot)
        p.hline(9, 22, 20, light(pot, 1.2))
        p.hline(9, 22, 21, pot)
        p.vline(12, 22, 27, light(pot, 1.15))
    return object_on(with_shadow(floor, 16, 29, 9, 2), draw)


def bottle_crate(floor):
    def draw(p):
        wood = (170, 118, 68)
        colors = ((70, 130, 80), (120, 70, 50), (70, 130, 80), (150, 120, 60),
                  (90, 110, 150))
        for i, c in enumerate(colors):
            bx = 6 + i * 4
            top = 6 if i % 2 == 0 else 8
            p.rect(bx, top + 4, bx + 2, 18, c)
            p.rect(bx + 1, top, bx + 1, top + 3, c)
            p.px(bx + 1, top - 1, (200, 170, 120))
            p.vline(bx, top + 5, 16, light(c, 1.4))
        p.rect(3, 15, 28, 27, wood)
        p.hline(3, 28, 15, light(wood, 1.2))
        p.hline(3, 28, 21, shade(wood, 0.75))
        p.vline(3, 15, 27, shade(wood, 0.8))
        p.vline(28, 15, 27, shade(wood, 0.8))
    return object_on(with_shadow(floor, 16, 29, 14, 2), draw)


def interior_rows(sheet):
    """Rows 6 to 10 of the interior sheet."""
    floor = crop(sheet, 0, 0)
    wall = crop(sheet, 4, 0)
    stone = crop(sheet, 2, 0)
    dark = dark_floor(floor, False)
    bar_top, bar_front = (150, 96, 60), (104, 60, 42)
    shop_top, shop_front = (196, 146, 92), (150, 100, 62)

    def mugs(p):
        mug(p, 9, 8)
        mug(p, 18, 9)

    def scales(p):
        p.vline(14, 2, 10, (190, 170, 90))
        p.hline(9, 19, 3, GOLD)
        for sx in (9, 19):
            p.vline(sx, 4, 6, (190, 170, 90))
            p.hline(sx - 2, sx + 2, 7, GOLD)
        p.hline(12, 16, 11, (190, 170, 90))

    def till(p):
        # An iron-bound cash box and a stack of coins.
        p.rect(7, 4, 17, 11, (120, 70, 46))
        p.hline(7, 17, 4, (170, 110, 70))
        p.vline(10, 4, 11, IRON)
        p.vline(14, 4, 11, IRON)
        p.px(12, 7, GOLD)
        for i, cy in enumerate((11, 9, 7)):
            p.hline(20, 24, cy, GOLD if i % 2 == 0 else shade(GOLD, 0.8))
        p.px(21, 6, (255, 236, 160))

    rows = [
        [
            counter(dark, "left", bar_top, bar_front, mugs),
            counter(dark, "middle", bar_top, bar_front),
            counter(dark, "right", bar_top, bar_front),
            bar_stool(dark),
            kegs(dark),
            bottle_shelf(wall),
            round_table(dark),
            ship_wheel(wall),
        ],
        [
            counter(floor, "left", shop_top, shop_front, scales),
            counter(floor, "middle", shop_top, shop_front),
            counter(floor, "right", shop_top, shop_front, till),
            goods_shelf(wall),
            apple_barrel(floor),
            flour_sacks(floor),
            rod_rack(wall),
            fish_crate(floor),
        ],
        [
            inn_bed(floor, 0),
            inn_bed(floor, 1),
            night_stand(floor),
            inn_desk(floor),
            key_board(wall),
            stone_floor(stone),
            mounted_fish(wall),
            wash_stand(floor),
        ],
        [
            dark_floor(floor, False),
            dark_floor(floor, True),
            bench(dark, 0),
            bench(dark, 1),
            dartboard(wall),
            upright_keg(dark),
            lute(dark),
            sea_window(wall),
        ],
        [
            desk_end(floor, "left"),
            desk_end(floor, "right"),
            card_table(dark),
            barrel_table(dark),
            menu_board(wall),
            notice_board(wall),
            potted_fern(dark),
            bottle_crate(dark),
        ],
    ]
    return rows


DEEP_SOURCE = None


def add_rows(path, keep_rows, rows):
    """Keeps the first keep_rows rows of tiles of the sheet at path and puts
    the new rows of tiles under them."""
    sheet = Image.open(path).convert("RGBA")
    width = sheet.width
    kept = sheet.crop((0, 0, width, keep_rows * T))
    new_rows = rows(kept)
    out = Image.new("RGBA", (width, (keep_rows + len(new_rows)) * T), (0, 0, 0, 0))
    out.paste(kept, (0, 0))
    for r, row in enumerate(new_rows):
        assert len(row) * T == width, (path, r, len(row))
        for c, tile in enumerate(row):
            out.paste(tile.image(), (c * T, (keep_rows + r) * T))
    out.save(path)
    print("wrote", path)
    return out


def meal_icon():
    """A steaming bowl of fish stew, 10 x 10."""
    p = Pic(10, 10)
    bowl = (176, 108, 62)
    p.rect(0, 3, 9, 6, bowl)
    p.rect(1, 7, 8, 7, bowl)
    p.rect(2, 8, 7, 8, bowl)
    p.outline(TILE_OUTLINE)
    # The stew inside the rim, then the bowl's shine.
    p.hline(1, 8, 4, (236, 146, 58))
    p.px(2, 4, (255, 214, 140))
    p.px(6, 4, (250, 248, 240))
    p.px(5, 4, (190, 220, 230))
    p.hline(1, 8, 5, shade(bowl, 0.8))
    p.px(2, 6, light(bowl, 1.3))
    p.px(3, 6, light(bowl, 1.15))
    for x, y in ((3, 1), (4, 0), (6, 1), (7, 0)):
        p.px(x, y, (230, 236, 244))
    return p


BUILDINGS = {
    "general_store": general_store,
    "tavern": tavern,
    "inn": inn,
}


def main():
    root = Path(sys.argv[1])
    previews = []
    for name, make in BUILDINGS.items():
        pic = make()
        out = root / "assets" / "sprites" / "objects" / f"{name}.png"
        pic.image().save(out)
        previews.append(pic.image())
        print("wrote", out)
    icon = root / "assets" / "ui" / "icons" / "icon_meal.png"
    meal_icon().image().save(icon)
    print("wrote", icon)
    over = add_rows(root / "assets" / "tilesets" / "overworld" / "overworld_top.png", 9,
                    overworld_rows)
    inside = add_rows(root / "assets" / "tilesets" / "interiors" / "interior_top.png", 6,
                      interior_rows)
    if len(sys.argv) > 2:
        width = sum(im.width for im in previews) + 8 * (len(previews) + 1)
        height = max(im.height for im in previews) + 16
        sheet = Image.new("RGBA", (width, height), (96, 150, 80, 255))
        x = 8
        for im in previews:
            sheet.alpha_composite(im, (x, height - 8 - im.height))
            x += im.width + 8
        sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(sys.argv[2])
        tiles = Image.new("RGBA", (over.width + inside.width + 8, 5 * T + 4), (255, 0, 255, 255))
        tiles.paste(over.crop((0, 9 * T, over.width, 11 * T)), (0, 0))
        tiles.paste(inside.crop((0, 6 * T, inside.width, 11 * T)), (over.width + 8, 0))
        name = Path(sys.argv[2])
        tiles.resize((tiles.width * 3, tiles.height * 3), Image.NEAREST).save(
            name.with_name(name.stem + "_tiles.png"))


if __name__ == "__main__":
    main()
