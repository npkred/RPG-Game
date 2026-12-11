"""Draws the five bosses of the Starfall Isles in the island palette: Thornmaw,
King Pincer, Cinderhulk, Captain Vex Blackgale and Thalassor the Tidewyrm.

Run from the project folder:  python3 raw_assets/sprites/make_island_bosses_art.py
Add a file name to also save an enlarged preview of every sheet, for example
    python3 raw_assets/sprites/make_island_bosses_art.py /tmp/bosses_preview.png
Needs Python 3 with numpy and Pillow, and island_art.py next to this script
(the palette's colours by name). Writes into assets/sprites/bosses/
(overwriting the old pictures); every sheet is one row of frames, left to right:

  thornmaw.png      4 frames of 96 x 104, the Jungle Temple's snapjaw plant:
                    0 buried (a cracked mound of earth and roots), 1 bursting
                    out of the ground, 2 up with the jaws shut, 3 jaws wide
                    open with a glowing throat (spitting seeds, calling vines)
  king_pincer.png   4 frames of 80 x 96, the Tide Temple's crowned crab:
                    0 and 1 walking (claws raised), 2 lowered for the charge
                    (claws forward, eyes glowing), 3 dizzy (claws drooping)
  cinderhulk.png    6 frames of 80 x 96, the Ember Temple's basalt giant:
                    0 and 1 walking, 2 fist raised high (wind-up), 3 the fist
                    smashing down in front, 4 charging (leaning forward),
                    5 down on one knee (asleep or stunned: eyes shut)
  captain_vex.png   6 frames of 80 x 96, the Storm Corsairs' captain, the same
                    layout as Cinderhulk: 0 and 1 walking, 2 cutlass raised,
                    3 the slash, 4 the lunge, 5 down on one knee
  thalassor.png     2 frames of 128 x 128, the last boss rising out of a
                    whirlpool: 0 guarded (head reared back, eye shut, crest
                    flared), 1 open (head lowered, mouth open, eye open)

Every boss stands with its feet (or its base) at the bottom middle of each
frame and faces left; the game mirrors it to face right. Light comes from the
top left. Every colour is a colour of raw_assets/palette/starfall_palette.gpl;
the script checks that before it saves anything.

How the shading works: each body part is a height field (0 outside the part,
higher towards its middle) built from ovals, tapered tubes and polygons. The
slope of the field gives every pixel a direction it faces; pixels facing the
light get the light end of the part's colour ramp, pixels facing away the dark
end. A part laid over another gets a dark line round it and casts a small
shadow down and to the right; a dark outline goes round the whole boss at the
end. Details (eyes, teeth, cracks, scales) are drawn by hand on top.
"""

import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import (BASALT, CORAL, GRASS, GREY, INK, JUNGLE, ORANGE, RED,  # noqa: E402
                        SAND, SEA, SHALLOW, WOOD, YELLOW)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "bosses")
PALETTE_FILE = os.path.join(ROOT, "raw_assets", "palette", "starfall_palette.gpl")

LIGHT = np.array((-0.5, -0.68, 0.58))
LIGHT = LIGHT / np.linalg.norm(LIGHT)


# --- Drawing helpers ---------------------------------------------------------


def rgb(colour):
    return tuple(colour[:3])


class Mat:
    """A material: its colours from dark to light and the colour of the line
    drawn round it."""

    def __init__(self, ramp, line=INK[0]):
        self.ramp = [rgb(c) for c in ramp]
        self.line = rgb(line)


def look(a, dx, dy):
    """a moved so that every pixel holds its neighbour's value (dx, dy) away
    (False or 0 beyond the edge)."""
    h, w = a.shape
    out = np.zeros_like(a)
    y0, y1 = max(0, -dy), min(h, h - dy)
    x0, x1 = max(0, -dx), min(w, w - dx)
    if y0 < y1 and x0 < x1:
        out[y0:y1, x0:x1] = a[y0 + dy:y1 + dy, x0 + dx:x1 + dx]
    return out


def grow(m):
    return m | look(m, 1, 0) | look(m, -1, 0) | look(m, 0, 1) | look(m, 0, -1)


def bezier(points, n=40):
    """Points along a Bezier curve through control points (2, 3 or 4)."""
    out = []
    for i in range(n + 1):
        t = i / n
        pts = [tuple(p) for p in points]
        while len(pts) > 1:
            pts = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                   for a, b in zip(pts, pts[1:])]
        out.append(pts[0])
    return out


def line_points(x0, y0, x1, y1):
    steps = max(abs(round(x1) - round(x0)), abs(round(y1) - round(y0)), 1)
    return [(round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps))
            for i in range(steps + 1)]


def path_points(points):
    out = []
    for a, b in zip(points, points[1:]):
        for p in line_points(a[0], a[1], b[0], b[1]):
            if not out or out[-1] != p:
                out.append(p)
    return out


class Canvas:
    """One frame. Parts are laid on back to front and shaded as they go."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        yy, xx = np.mgrid[0:h, 0:w]
        self.X = xx + 0.5
        self.Y = yy + 0.5
        self.rgb = np.zeros((h, w, 3), np.uint8)
        self.solid = np.zeros((h, w), bool)
        self.owner = np.full((h, w), -1, int)   # the part each pixel shows
        self.level = np.full((h, w), -1, int)   # its step in that part's ramp
        self.mats = []

    # Height fields: 0 outside a shape, rising towards its middle.

    def ell(self, cx, cy, rx, ry, depth=None):
        d = ((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2
        depth = min(rx, ry) if depth is None else depth
        return np.where(d <= 1.0, depth * np.sqrt(np.clip(1.0 - d, 0, 1)) + 0.01, 0.0)

    def rell(self, cx, cy, rx, ry, ang, depth=None):
        """An oval turned by ang (radians): rx along that direction."""
        ca, sa = math.cos(ang), math.sin(ang)
        dx, dy = self.X - cx, self.Y - cy
        u = (dx * ca + dy * sa) / rx
        v = (-dx * sa + dy * ca) / ry
        d = u * u + v * v
        depth = min(rx, ry) if depth is None else depth
        return np.where(d <= 1.0, depth * np.sqrt(np.clip(1.0 - d, 0, 1)) + 0.01, 0.0)

    def cap(self, x0, y0, x1, y1, r0, r1=None, depth=1.0):
        """A tube from (x0, y0) to (x1, y1), radius r0 at the start, r1 at
        the end, with round ends."""
        r1 = r0 if r1 is None else r1
        dx, dy = x1 - x0, y1 - y0
        length = max(dx * dx + dy * dy, 1e-6)
        t = np.clip(((self.X - x0) * dx + (self.Y - y0) * dy) / length, 0.0, 1.0)
        qx, qy = x0 + t * dx, y0 + t * dy
        r = r0 + (r1 - r0) * t
        d2 = (self.X - qx) ** 2 + (self.Y - qy) ** 2
        inside = d2 <= r * r
        return np.where(inside, depth * r * np.sqrt(np.clip(1.0 - d2 / (r * r), 0, 1)) + 0.01,
                        0.0)

    def chain(self, points, radii, depth=1.0):
        """Tubes through a list of points; radii is one radius per point."""
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * len(points)
        h = np.zeros((self.h, self.w))
        for i in range(len(points) - 1):
            (x0, y0), (x1, y1) = points[i], points[i + 1]
            h = np.maximum(h, self.cap(x0, y0, x1, y1, radii[i], radii[i + 1], depth))
        return h

    def mask_poly(self, points):
        img = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(img).polygon([(float(x), float(y)) for x, y in points], fill=255)
        return np.array(img) > 127

    def bevel(self, mask, size=3.0):
        """A flat-topped height field over a mask, rounded within size px of
        its edge."""
        dist = np.zeros(mask.shape)
        cur = mask.copy()
        for _ in range(int(math.ceil(size))):
            dist += cur
            cur = cur & look(cur, 1, 0) & look(cur, -1, 0) & look(cur, 0, 1) & look(cur, 0, -1)
        k = np.clip(dist / size, 0, 1)
        return np.where(mask, size * np.sqrt(1.0 - (1.0 - k) ** 2) + 0.01, 0.0)

    def poly(self, points, size=3.0):
        return self.bevel(self.mask_poly(points), size)

    # Laying parts on.

    def _recolour(self, sel):
        for index in np.unique(self.owner[sel]):
            if index < 0:
                continue
            ramp = np.array(self.mats[index].ramp, np.uint8)
            m = sel & (self.owner == index) & (self.level >= 0)
            self.rgb[m] = ramp[np.clip(self.level[m], 0, len(ramp) - 1)]

    def add(self, h, mat, line=True, cast=True, lo=-0.35, hi=0.95, relief=1.0, flat=None,
            clip=None, bias=0.0):
        """Lays a part on: h its height field, mat its material."""
        mask = h > 0
        if clip is not None:
            mask &= clip
        if not mask.any():
            return None
        index = len(self.mats)
        self.mats.append(mat)
        n = len(mat.ramp)
        if flat is None:
            gy, gx = np.gradient(h)
            nx, ny = -gx * relief, -gy * relief
            lum = (nx * LIGHT[0] + ny * LIGHT[1] + LIGHT[2]) / np.sqrt(nx * nx + ny * ny + 1)
            lev = np.clip(np.floor((lum + bias - lo) / (hi - lo) * n), 0, n - 1).astype(int)
        else:
            lev = np.full(mask.shape, flat, int)
        if cast:
            near = look(mask, -1, -1) | look(mask, -2, -2) | look(mask, -1, -2)
            sh = near & ~mask & self.solid & (self.level > 0)
            self.level[sh] -= 1
            self._recolour(sh)
        if line:
            ring = grow(mask) & ~mask & self.solid
            self.rgb[ring] = mat.line
            self.owner[ring] = index
            self.level[ring] = -1
        ramp = np.array(mat.ramp, np.uint8)
        self.rgb[mask] = ramp[lev[mask]]
        self.owner[mask] = index
        self.level[mask] = lev[mask]
        self.solid |= mask
        return mask

    def fill(self, mask, colour, line=None):
        """Paints a mask in one colour (no shading)."""
        mat = Mat([colour], line if line is not None else INK[0])
        return self.add(np.where(mask, 1.0, 0.0), mat, line=line is not None, cast=False,
                        flat=0)

    def px(self, x, y, colour):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.rgb[y, x] = rgb(colour)
            if not self.solid[y, x]:
                self.owner[y, x] = -2
            self.solid[y, x] = True
            if self.owner[y, x] >= 0:
                self.level[y, x] = -1

    def pts(self, points, colour):
        for x, y in points:
            self.px(x, y, colour)

    def on(self, x, y):
        x, y = int(round(x)), int(round(y))
        return 0 <= x < self.w and 0 <= y < self.h and self.solid[y, x]

    def part_at(self, x, y):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.owner[y, x], self.level[y, x]
        return -1, -1

    def tone(self, x, y, delta):
        """Moves a pixel of a part delta steps along its own ramp."""
        x, y = int(round(x)), int(round(y))
        if not (0 <= x < self.w and 0 <= y < self.h):
            return
        index, lev = self.owner[y, x], self.level[y, x]
        if index < 0 or lev < 0:
            return
        ramp = self.mats[index].ramp
        lev = max(0, min(len(ramp) - 1, lev + delta))
        self.level[y, x] = lev
        self.rgb[y, x] = ramp[lev]

    def tone_mask(self, mask, delta):
        sel = mask & (self.owner >= 0) & (self.level >= 0)
        for index in np.unique(self.owner[sel]):
            n = len(self.mats[index].ramp)
            m = sel & (self.owner == index)
            self.level[m] = np.clip(self.level[m] + delta, 0, n - 1)
        self._recolour(sel)

    def outline(self):
        """A line round everything, in the line colour of the part it touches."""
        ring = grow(self.solid) & ~self.solid
        done = np.zeros(ring.shape, bool)
        out = self.rgb.copy()
        for dx, dy in ((0, 1), (1, 0), (-1, 0), (0, -1)):
            near_owner = look(self.owner, dx, dy)
            near_solid = look(self.solid, dx, dy)
            sel = ring & ~done & near_solid
            for index in np.unique(near_owner[sel]):
                colour = self.mats[index].line if index >= 0 else rgb(INK[0])
                out[sel & (near_owner == index)] = colour
            done |= sel
        self.rgb = out
        self.owner[ring] = -2
        self.solid |= ring

    def image(self):
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = self.rgb
        out[..., 3] = np.where(self.solid, 255, 0)
        return Image.fromarray(out, "RGBA")


def star(c, x, y, colour, centre=None):
    """A small four-point star."""
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        c.px(x + dx, y + dy, colour)
    if centre is not None:
        c.px(x, y, centre)


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f, (i * w, 0))
    return out


# --- Thornmaw ----------------------------------------------------------------

EARTH = Mat([WOOD[1], WOOD[2], WOOD[3], SAND[1]], WOOD[0])
EARTH_TOP = Mat([WOOD[1], WOOD[2], WOOD[3], SAND[1]], WOOD[0])
ROOT_MAT = Mat([WOOD[0], WOOD[1], WOOD[2], WOOD[3]], INK[0])
STEM = Mat([GRASS[0], GRASS[1], GRASS[2], GRASS[3]], JUNGLE[0])
VINE = Mat([JUNGLE[0], JUNGLE[1], JUNGLE[2], GRASS[2]], INK[0])
LEAF = Mat([JUNGLE[1], GRASS[1], GRASS[2], GRASS[3], GRASS[4]], JUNGLE[0])
BULB = Mat([JUNGLE[1], GRASS[1], GRASS[2], GRASS[3], GRASS[4]], JUNGLE[0])
JAW = Mat([JUNGLE[0], JUNGLE[1], GRASS[1], GRASS[2], GRASS[3]], JUNGLE[0])
LIPS = Mat([RED[0], RED[1], CORAL[0], CORAL[1], CORAL[2]], RED[0])
FLESH = Mat([RED[0], RED[1], CORAL[0], CORAL[1]], RED[0])
CROWN = Mat([RED[0], RED[1], RED[2], RED[3]], INK[0])
THORN = Mat([SAND[0], SAND[1], SAND[2], SAND[3]], WOOD[0])
VINE_THORN = Mat([WOOD[1], SAND[0], SAND[1], SAND[2]], INK[0])
TOOTH = Mat([SAND[2], SAND[3], SAND[4]], WOOD[0])
SPOT = Mat([CORAL[0], CORAL[1], CORAL[2]], RED[0])
THROAT = [GRASS[2], GRASS[3], GRASS[4], YELLOW[0], YELLOW[1]]
TW, TH = 96, 104


def plant_leaf(c, bx, by, tx, ty, width, bend=0.0, mat=LEAF, serrate=True):
    """A big pointed leaf from its base to its tip, folded along the midrib."""
    dx, dy = tx - bx, ty - by
    length = math.hypot(dx, dy)
    ux, uy = dx / length, dy / length
    px, py = -uy, ux
    rx, ry = c.X - bx, c.Y - by
    t = (rx * ux + ry * uy) / length
    s = rx * px + ry * py - bend * np.sin(np.pi * np.clip(t, 0, 1))
    tt = np.clip(t, 0, 1)
    half = width * (np.sin(np.pi * tt) ** 0.75) * (1.15 - 0.3 * tt)
    if serrate:
        half = half * (1.0 - 0.13 * np.abs(np.sin(tt * np.pi * 7)))
    inside = (t >= 0) & (t <= 1) & (np.abs(s) <= half) & (half > 0.4)
    h = np.where(inside, (1.0 - (s / np.maximum(half, 0.1)) ** 2) * width * 0.7 + 0.01, 0)
    c.add(h, mat)
    # The midrib and the veins.
    rib = []
    for i in range(int(length * 0.9)):
        k = i / length
        off = bend * math.sin(math.pi * k)
        rib.append((bx + ux * i + px * off, by + uy * i + py * off))
    for x, y in rib[1:]:
        if c.on(x, y):
            c.tone(x, y, +2)
    for j in range(3, len(rib) - 4, 5):
        x, y = rib[j]
        w = width * math.sin(math.pi * j / length) * 0.7
        for side in (-1, 1):
            for k in range(1, int(w)):
                vx = x + px * side * k + ux * k * 0.6
                vy = y + py * side * k + uy * k * 0.6
                c.tone(vx, vy, -1)


def thorn(c, x, y, ang, length, width, mat=THORN, line=True):
    tx, ty = x + math.cos(ang) * length, y + math.sin(ang) * length
    c.add(c.cap(x, y, tx, ty, width, 0.55), mat, line=line)
    return tx, ty


def thorny_vine(c, points, radius, rng, thorns=True, mat=VINE):
    pts = bezier(points, 30)
    c.add(c.chain(pts, radius), mat)
    if thorns:
        for n, i in enumerate(range(4, len(pts) - 3, 6)):
            (x0, y0), (x1, y1) = pts[i - 1], pts[i + 1]
            ang = math.atan2(y1 - y0, x1 - x0) + (math.pi / 2) * (1 if n % 2 else -1)
            ang += rng.uniform(-0.2, 0.2) + 0.35 * (1 if n % 2 else -1)
            x, y = pts[i]
            thorn(c, x + math.cos(ang) * radius * 0.6, y + math.sin(ang) * radius * 0.6, ang,
                  radius + 1.6, 1.1, VINE_THORN)
    # A light streak along the top of the vine.
    for x, y in pts[2:-2:2]:
        if c.on(x - 1, y - 1):
            c.tone(x - 1, y - 1, +1)


def earth_mound(c, cx, base, rx, ry, rng, crack_count=7, top=None):
    """A heap of earth on the ground with cracks running over it."""
    h = c.ell(cx, base - ry * 0.45, rx, ry, depth=ry * 0.9)
    h = np.where(c.Y <= base, h, 0)
    c.add(h, EARTH, lo=-0.5, hi=0.9)
    # Lumps and stones.
    for _ in range(int(rx * ry / 18)):
        x = rng.uniform(cx - rx * 0.85, cx + rx * 0.85)
        y = rng.uniform(base - ry * 1.3, base - 2)
        if c.on(x, y) and c.on(x + 2, y + 2) and c.owner[int(y), int(x)] >= 0:
            c.tone(x, y, +1)
            c.tone(x + 1, y + 1, -1)
    top = top if top is not None else (cx, base - ry * 1.2)
    # Cracks radiating from the top, dark with a lit lower lip.
    for k in range(crack_count):
        ang = math.pi * (0.1 + 0.8 * k / max(1, crack_count - 1)) + rng.uniform(-0.15, 0.15)
        x, y = top[0] + rng.uniform(-3, 3), top[1] + rng.uniform(0, 3)
        length = rng.uniform(0.45, 0.8) * rx
        pts = [(x, y)]
        for _ in range(int(length / 4)):
            ang2 = ang + rng.uniform(-0.5, 0.5)
            x += -math.cos(ang2) * 4
            y += math.sin(ang2) * 4 * (ry / rx) * 1.4
            pts.append((x, y))
        for px_, py_ in path_points(pts):
            if c.on(px_, py_) and c.owner[py_, px_] >= 0 and c.level[py_, px_] >= 0:
                c.px(px_, py_, WOOD[0])
                if c.on(px_, py_ + 1) and c.level[py_ + 1, px_] >= 0:
                    c.tone(px_, py_ + 1, +1)


def clod(c, x, y, r, rng):
    pts = []
    for k in range(6):
        a = k / 6 * 2 * math.pi + rng.uniform(-0.3, 0.3)
        rr = r * rng.uniform(0.7, 1.15)
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr * 0.85))
    c.add(c.poly(pts, 1.5), EARTH_TOP)


def surface_root(c, points, radius, gaps=((0.3, 0.42), (0.68, 0.78))):
    """A gnarled root running over the earth, diving under it here and there
    (gaps: the stretches, 0 to 1 along it, that are under the ground)."""
    pts = bezier(points, 36)
    n = len(pts) - 1
    h = np.zeros((c.h, c.w))
    for i in range(n):
        t = i / n
        if any(a <= t <= b for a, b in gaps):
            continue
        ends = [abs(t - g) for pair in gaps for g in pair] + [t, 1 - t]
        r = radius * min(1.0, 0.45 + min(ends) * 6)
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        h = np.maximum(h, c.cap(x0, y0, x1, y1, r, r))
    c.add(h, ROOT_MAT, lo=-0.5, hi=0.9)
    # Knots and bark lines.
    for i in range(3, n - 2, 5):
        x, y = pts[i]
        if c.on(x, y) and c.owner[int(y), int(x)] >= 0:
            c.tone(x, y + 1, -1)
            c.tone(x + 1, y, -1)


def crown(c, cx, top, spread, scale=1.0, lean=0.0):
    """The crown of thorns on top of the head: big curved red thorns, longest
    in the middle, with pale tips."""
    for k in range(-3, 4):
        a = k / 3.0
        bx = cx + a * spread
        by = top + abs(a) ** 1.6 * spread * 0.32
        length = (15 - abs(k) * 2.6) * scale
        ang = -math.pi / 2 + a * 0.75 + lean
        mx = bx + math.cos(ang) * length * 0.55
        my = by + math.sin(ang) * length * 0.55
        ang2 = ang + 0.35 * (1 if k >= 0 else -1) * (0.4 + abs(a))
        tx, ty = mx + math.cos(ang2) * length * 0.45, my + math.sin(ang2) * length * 0.45
        w = 3.6 - abs(k) * 0.45
        h = np.maximum(c.cap(bx, by + 2, mx, my, w, w * 0.55), c.cap(mx, my, tx, ty, w * 0.55,
                                                                     0.5))
        c.add(h, CROWN, lo=-0.4, hi=0.85)
        # Pale tips.
        for i in range(3):
            q = 0.72 + i * 0.12
            c.px(mx + (tx - mx) * q, my + (ty - my) * q, SAND[3] if i < 2 else SAND[4])


def dome_spots(c, cx, cy, ry, scale=1.0):
    """Coral spots on the front of the head's dome."""
    index = c.owner[int(cy), int(cx)]
    for sx, sy, r in ((-17, -4, 3.6), (-6, -9, 3.0), (7, -6, 3.8), (19, -1, 2.8),
                      (-24, 5, 2.4), (-1, 2, 2.2), (13, 6, 2.0), (-12, 7, 1.8), (24, 8, 1.6)):
        x, y = cx + sx * scale, cy + sy * (ry / 24.0)
        spot = c.ell(x, y, r * scale, r * 0.75 * scale)
        m = (spot > 0) & (c.owner == index)
        c.add(np.where(m, spot, 0), SPOT, line=False, cast=False, lo=-0.1, hi=1.1)


def snapjaw_head(c, cx, cy, mouth_open):
    """The bulb head. cx, cy is the middle of the head when shut."""
    if mouth_open:
        dome_cy, dome_ry = cy - 9, 22
        jaw_cy = cy + 13
    else:
        dome_cy, dome_ry = cy, 24
        jaw_cy = cy + 9
    # Leafy collar under the head.
    for side in (-1, 1):
        for k in range(3):
            bx = cx + side * (6 + k * 7)
            plant_leaf(c, bx, jaw_cy + 8, bx + side * (14 + k * 3), jaw_cy + 14 - k * 5,
                       4.5 - k * 0.5, bend=side * 2, serrate=False)
    # Lower jaw.
    c.add(c.ell(cx + 1, jaw_cy, 27, 14), JAW, lo=-0.45, hi=0.9)
    # Spines along the lower jaw's sides.
    for side in (-1, 1):
        for k in range(3):
            a = 0.35 + k * 0.28
            x = cx + 1 + side * 27 * math.cos(a)
            y = jaw_cy + 14 * math.sin(a)
            thorn(c, x, y, math.atan2(math.sin(a) * 0.6, side * math.cos(a)), 5, 1.4)
    # The upper dome.
    dome = c.ell(cx, dome_cy, 32, dome_ry)
    mx = cx - 4
    seam = 46.0 + (cy - 42)

    def seam_y(x):
        return seam + 6.5 * (1 - ((x - mx) / 30.0) ** 2)

    if not mouth_open:
        # Shut: the dome comes down to a smiling seam across the face.
        clip = (c.Y <= seam_y(c.X) + 0.5) | (np.abs(c.X - cx) > 30)
        c.add(dome, BULB, clip=clip)
    else:
        c.add(dome, BULB)
    dome_spots(c, cx, dome_cy, dome_ry)
    crown(c, cx + 2, dome_cy - dome_ry + 5, 20, 0.78 if mouth_open else 1.0)
    # Small thorns along the dome's sides.
    for side in (-1, 1):
        for k in range(3):
            a = -0.2 - k * 0.38
            x = cx + side * 31 * math.cos(a)
            y = dome_cy + dome_ry * math.sin(a)
            thorn(c, x, y, math.atan2(math.sin(a) * 1.2, side * math.cos(a)), 5, 1.5)
    if not mouth_open:
        xs = np.arange(cx - 29, cx + 30, 1.0)
        n = len(xs)
        upper = [(x, seam_y(x) - 1.2) for x in xs]
        lower = [(x, seam_y(x) + 3.0) for x in xs]
        c.add(c.chain(lower, [1.5 + 1.3 * math.sin(math.pi * i / n) for i in range(n)]), LIPS,
              lo=-0.4, hi=0.9)
        c.add(c.chain(upper, [1.8 + 1.8 * math.sin(math.pi * i / n) for i in range(n)]), LIPS,
              lo=-0.4, hi=0.9)
        # Big fangs over the lips: down from the top, up from the bottom.
        for dx in (-22, -13, -4, 5, 14, 23):
            x = mx + dx
            y = seam_y(x)
            length = 7 - abs(dx) // 9
            c.add(c.cap(x, y - 1, x - 0.6, y + length, 2.1, 0.5), TOOTH, cast=False)
        for dx in (-17, -8, 1, 10, 19):
            x = mx + dx
            y = seam_y(x)
            c.add(c.cap(x, y + 5, x + 0.5, y, 1.7, 0.5), TOOTH, cast=False)
    else:
        # Open: a big round mouth, a ring of lips and teeth round a glowing throat.
        mx, my = cx - 3, cy + 4
        rx, ry = 24, 14
        c.add(c.ell(mx, my, rx + 3, ry + 3), FLESH, lo=-0.2, hi=1.2)
        d = ((c.X - mx) / rx) ** 2 + ((c.Y - my) / ry) ** 2
        inner = d <= 1.0
        # The throat: dark flesh at the rim, glowing brighter towards the middle.
        g = np.sqrt(((c.X - mx + 1) / (rx * 0.82)) ** 2 + ((c.Y - my - 1) / (ry * 0.8)) ** 2)
        throat = np.full(d.shape, -1)
        for k, lim in enumerate((1.25, 0.95, 0.72, 0.5, 0.28)):
            throat[g <= lim] = k
        c.fill(inner, RED[0])
        c.fill(inner & (d < 0.92), RED[1])
        for k, colour in enumerate(THROAT):
            c.fill(inner & (throat == k) & (d < 0.8), colour)
        # Palate ridges at the top of the mouth.
        for k in range(-3, 4):
            x = mx + k * 5
            top = my - ry * math.sqrt(max(0, 1 - ((x - mx) / rx) ** 2))
            for j in range(4):
                if c.on(x, top + 2 + j):
                    c.px(x, top + 2 + j, CORAL[0] if j < 3 else RED[1])
        # Lip ring.
        ring = []
        for k in range(73):
            a = k / 72 * 2 * math.pi
            ring.append((mx + math.cos(a) * (rx + 0.5), my + math.sin(a) * (ry + 0.5)))
        c.add(c.chain(ring, 2.6), LIPS, lo=-0.45, hi=0.85, cast=False)
        # Teeth all round, pointing in: long ones top and bottom.
        for k in range(14):
            a = (k + 0.5) / 14 * 2 * math.pi
            x = mx + math.cos(a) * (rx - 1)
            y = my + math.sin(a) * (ry - 1)
            length = (6.5 if abs(math.sin(a)) > 0.6 else 4.5) - (k % 2) * 1.5
            ix = x - math.cos(a) * length
            iy = y - math.sin(a) * length * 0.8
            c.add(c.cap(x, y, ix, iy, 2.0 - (k % 2) * 0.4, 0.5), TOOTH, cast=False)


def thornmaw_frame(frame):
    """0 buried, 1 bursting out, 2 up with the jaws shut, 3 jaws open."""
    c = Canvas(TW, TH)
    rng = random.Random(400 + frame)
    cx, base = TW // 2, TH - 3
    if frame == 0:
        # Buried: a big cracked mound with roots, leaves and the crown's tips.
        for x0, y0, x1, y1, w in ((44, 78, 24, 60, 5.5), (52, 78, 72, 62, 5.5),
                                  (47, 78, 46, 56, 4.5)):
            plant_leaf(c, x0, y0, x1, y1, w, bend=2)
        thorny_vine(c, [(70, base - 2), (82, base - 12), (90, base - 4), (91, base - 16)], 1.6,
                    rng)
        thorny_vine(c, [(26, base - 3), (12, base - 14), (6, base - 6), (5, base - 18)], 1.6,
                    rng)
        earth_mound(c, cx, base, 43, 20, rng, 9, top=(cx, 76))
        surface_root(c, [(41, 80), (26, 76), (14, 86), (6, 99)], 3.0)
        surface_root(c, [(55, 80), (70, 77), (84, 86), (90, 99)], 3.0, ((0.22, 0.34), (0.6, 0.7)))
        surface_root(c, [(45, 83), (44, 90), (34, 94), (28, 101)], 2.4, ((0.4, 0.55),))
        surface_root(c, [(52, 84), (56, 92), (64, 94), (70, 101)], 2.4, ((0.5, 0.62),))
        for k, x in enumerate((41, 48, 55)):
            thorn(c, x, 80, -math.pi / 2 + (k - 1) * 0.5, 11 - abs(k - 1) * 2.5, 2.8, CROWN)
        c.pts(line_points(37, 80, 59, 80), WOOD[0])
        for x, y, r in ((18, base - 2, 2.5), (79, base - 2, 2.2), (60, base - 2, 2)):
            clod(c, x, y, r, rng)
    elif frame == 1:
        # Bursting out: the dome and crown push up through broken earth.
        plant_leaf(c, 30, 86, 7, 66, 6.5, bend=-2)
        plant_leaf(c, 66, 86, 90, 68, 6.5, bend=2)
        thorny_vine(c, [(26, 92), (12, 80), (8, 62), (16, 54)], 2.2, rng)
        thorny_vine(c, [(70, 92), (86, 82), (90, 64), (82, 56)], 2.2, rng)
        earth_mound(c, cx, base, 44, 12, rng, 0)
        c.fill(c.ell(cx, 90, 32, 8) > 0, WOOD[0])
        # Clumps of earth heaved up behind the head.
        for x, y, r in ((17, 86, 4.5), (24, 81, 4.0), (72, 81, 4.0), (79, 86, 4.5),
                        (32, 78, 3.0), (64, 78, 3.0)):
            clod(c, x, y, r, rng)
        c.add(c.ell(cx, 80, 30, 22), BULB, clip=c.Y < 91)
        dome_spots(c, cx, 80, 22)
        crown(c, cx + 2, 63, 18, 0.9)
        # The broken crust: a ridge of clumps along the front of the hole.
        for k in range(9):
            a = math.pi * (0.06 + 0.88 * k / 8)
            x = cx - math.cos(a) * 33
            y = 90 + math.sin(a) * 8
            clod(c, x, y, 4.6 + 1.2 * math.sin(a) + rng.uniform(-0.6, 0.6), rng)
        for x, y, r in ((7, 76, 2.6), (89, 74, 2.4), (18, 64, 1.8), (80, 58, 2.0),
                        (5, 88, 2.0), (91, 86, 1.8), (30, 70, 1.6), (66, 68, 1.6)):
            clod(c, x, y, r, rng)
    else:
        mouth_open = frame == 3
        # Leaves behind, the dirt ring, the stem and leaves in front.
        plant_leaf(c, 36, 94, 5, 72, 7.5, bend=-3)
        plant_leaf(c, 60, 94, 91, 74, 7.5, bend=3)
        thorny_vine(c, [(42, 80), (24, 76), (6, 64), (10, 46), (18, 48)], 2.3, rng)
        thorny_vine(c, [(54, 78), (74, 74), (92, 62), (88, 44), (80, 46)], 2.3, rng)
        earth_mound(c, cx, base, 30, 8, rng, 0)
        stem = bezier([(48, 98), (56, 86), (40, 76), (46, 60)], 20)
        c.add(c.chain(stem, [9.0 - 2.5 * i / 20 for i in range(21)]), STEM, clip=c.Y < base)
        thorny_vine(c, [(40, 97), (56, 90), (36, 80), (54, 70)], 1.6, rng, thorns=False)
        snapjaw_head(c, 46, 40, mouth_open)
        plant_leaf(c, 42, 96, 13, 97, 4.6, bend=-1)
        plant_leaf(c, 54, 96, 83, 97, 4.6, bend=1)
    c.outline()
    if frame == 3:
        # Glowing spores drifting out of the mouth.
        for x, y in ((12, 30), (82, 28), (7, 48), (89, 52), (20, 12), (74, 10)):
            star(c, x, y, GRASS[4], YELLOW[1])
    return c.image()


def make_thornmaw():
    return sheet([thornmaw_frame(i) for i in range(4)]), {}


# --- King Pincer -------------------------------------------------------------

SHELL = Mat([RED[0], RED[1], RED[2], RED[3]], INK[0])
SHELL_DARK = Mat([INK[1], RED[0], RED[1], RED[2]], INK[0])
LEG = Mat([RED[0], RED[1], CORAL[0], CORAL[1]], INK[0])
LEG_BACK = Mat([INK[1], RED[0], RED[1], CORAL[0]], INK[0])
CLAW_TIP = Mat([INK[0], INK[1], INK[2], GREY[0]], INK[0])
UNDER = Mat([SAND[0], SAND[1], SAND[2], SAND[3]], WOOD[0])
GOLD = Mat([ORANGE[0], ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]], WOOD[0])
GEM = Mat([SEA[0], SEA[1], SEA[2], SEA[3], SEA[5]], INK[0])
BARNACLE = Mat([GREY[0], GREY[1], GREY[2], GREY[3], GREY[4]], INK[1])
BEAD = Mat([INK[0], INK[1], INK[2]], INK[0])
EYE_WHITE = Mat([GREY[1], GREY[2], GREY[3], GREY[4]], INK[0])
PW, PH = 80, 96


def pincer(c, px, py, ang, size, spread, teeth=True):
    """A big claw: a swollen palm at (px, py) pointing along ang, and two
    curved fingers (spread opens them, in radians)."""
    ca, sa = math.cos(ang), math.sin(ang)
    perp = (-sa, ca)
    c.add(c.rell(px, py, size, size * 0.74, ang), SHELL, lo=-0.4, hi=0.9)
    # Knobs on the palm.
    for a, b in ((-0.2, -0.35), (0.25, -0.4), (0.05, 0.2), (-0.45, 0.05)):
        x = px + ca * size * a + perp[0] * size * b
        y = py + sa * size * a + perp[1] * size * b
        c.tone(x, y, +1)
        c.tone(x + 1, y + 1, -1)
    fx, fy = px + ca * size * 0.7, py + sa * size * 0.7
    length = size * 1.35
    for side, open_k, thick in ((-1, 1.0, 0.36), (1, 0.45, 0.32)):
        bx = fx + perp[0] * side * size * 0.32
        by = fy + perp[1] * side * size * 0.32
        a = ang + side * spread * open_k
        mx = bx + math.cos(a) * length * 0.55
        my = by + math.sin(a) * length * 0.55
        tx = fx + ca * length * math.cos(spread * open_k) + perp[0] * side * size * 0.12
        ty = fy + sa * length * math.cos(spread * open_k) + perp[1] * side * size * 0.12
        tx += perp[0] * side * length * math.sin(spread * open_k) * 0.7
        ty += perp[1] * side * length * math.sin(spread * open_k) * 0.7
        pts = bezier([(bx, by), (mx, my), (tx, ty)], 16)
        radii = [size * thick * (1.0 - 0.8 * i / 16) + 0.5 for i in range(17)]
        c.add(c.chain(pts[:12], radii[:12]), SHELL, lo=-0.4, hi=0.9)
        c.add(c.chain(pts[10:], radii[10:]), CLAW_TIP, lo=-0.4, hi=0.9, cast=False)
        if teeth:
            for i in (4, 7, 10):
                x, y = pts[i]
                r = radii[i] * 0.8
                c.px(x - perp[0] * side * r, y - perp[1] * side * r, SAND[4])


def crab_leg(c, hip, knee, ankle, tip, radius, mat=LEG):
    """A jointed leg: out and up to the knee, down to the ankle, then a
    pointed dark tip to the ground."""
    h = np.maximum(c.cap(hip[0], hip[1], knee[0], knee[1], radius, radius * 0.9),
                   c.cap(knee[0], knee[1], ankle[0], ankle[1], radius * 0.9, radius * 0.75))
    c.add(h, mat, lo=-0.45, hi=0.9)
    c.add(c.cap(ankle[0], ankle[1], tip[0], tip[1], radius * 0.7, 0.6), mat, lo=-0.45, hi=0.9)
    for x, y in (knee, ankle):
        c.tone(x - 1, y - 1, +1)
        c.tone(x + 1, y + 1, -1)
    c.px(tip[0], tip[1], INK[1])
    c.px((ankle[0] + 3 * tip[0]) / 4, (ankle[1] + 3 * tip[1]) / 4, INK[2])


def barnacle(c, x, y, r):
    """A white barnacle: a little cone with a dark hole on top."""
    c.add(c.ell(x, y, r, r * 0.85, depth=r * 1.6), BARNACLE, lo=-0.3, hi=0.9)
    c.px(x, y - 0.5, INK[2])
    if r >= 2.5:
        c.px(x + 1, y - 0.5, INK[1])
        c.px(x, y + 0.5, GREY[1])


def crown_band(c, cx, top, half, tilt=0.0):
    """The gold crown along the back of the shell: a band and five spikes."""
    band = []
    for i in range(int(half * 2) + 1):
        x = cx - half + i
        k = (x - cx) / half
        band.append((x, top + 6 + 4 * k * k + tilt * k))
    for k, (dx, height) in enumerate(((-12, 7), (-6, 10), (0, 13), (6, 10), (12, 7))):
        x = cx + dx
        kk = dx / half
        y = top + 5 + 4 * kk * kk + tilt * kk
        c.add(c.cap(x, y, x + dx * 0.12, y - height, 3.0 - abs(dx) * 0.04, 0.6), GOLD, lo=-0.3,
              hi=0.85)
        c.add(c.ell(x + dx * 0.12, y - height, 1.6, 1.6), GOLD, cast=False, lo=-0.5, hi=0.7)
    c.add(c.chain(band, 2.6), GOLD, lo=-0.3, hi=0.85)
    gy = top + 5
    c.add(c.ell(cx, gy, 2.6, 2.4), GEM, cast=False, lo=-0.2, hi=0.9)
    for dx in (-9, 9):
        kk = dx / half
        c.add(c.ell(cx + dx, top + 6 + 4 * kk * kk + tilt * kk, 1.4, 1.3), Mat(
            [CORAL[0], CORAL[1], CORAL[2]], RED[0]), cast=False)


def crab_eye(c, x, y, mode, k):
    """One eye on top of its stalk: a black bead, a glowing angry eye, or a
    spiralling dizzy one."""
    if mode == "dizzy":
        c.add(c.ell(x, y, 4.2, 4.2), EYE_WHITE, lo=-0.4, hi=0.9)
        spiral = [(0, 0), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1),
                  (1, -1), (2, -1), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (-1, 2), (-2, 2),
                  (-2, 1), (-2, 0), (-2, -1)]
        if k:
            spiral = [(-a, b) for a, b in spiral]
        c.pts([(x + a, y + b) for a, b in spiral], INK[0])
    elif mode == "angry":
        c.add(c.ell(x, y, 4.0, 3.8), Mat([RED[1], RED[2], ORANGE[1], YELLOW[0]], INK[0]),
              lo=-0.3, hi=0.8)
        c.pts([(x - 1, y), (x, y), (x - 1, y - 1), (x, y + 1)], YELLOW[1])
        # A heavy angry lid slanting down towards the middle.
        d = 1 if k == 0 else -1
        for i in range(-4, 5):
            yy = y - 3 + i * d * 0.5
            c.px(x + i, yy - 1, INK[0])
            for j in range(0, 3):
                if c.on(x + i, yy - 2 - j) and (j < 2 or abs(i) < 3):
                    c.px(x + i, yy - 2 - j, RED[0] if j else INK[0])
    else:
        c.add(c.ell(x, y, 3.6, 3.6), BEAD, lo=-0.3, hi=0.9)
        c.px(x - 1, y - 1, GREY[4])
        c.px(x - 2, y - 1, GREY[2])
        c.px(x - 1, y - 2, GREY[2])


def crab_frame(frame):
    """0, 1 walking with the claws raised, 2 lowered for the charge, 3 dizzy."""
    c = Canvas(PW, PH)
    walk = frame in (0, 1)
    charge = frame == 2
    dizzy = frame == 3
    cx = 40
    bob = {0: 0, 1: 1, 2: 6, 3: 3}[frame]
    sy = 60 + bob          # middle of the shell
    lean = 1 if dizzy else 0
    sx = cx + lean
    # Legs: three a side, behind the shell; they take turns lifting.
    # (hip, knee, ankle from the shell's middle; the tip's x from the middle
    # and its y on the ground: the back legs stand further up the picture.)
    legs = (((12, 9), (25, 5), (29, 16), (26, 93)), ((15, 5), (29, -2), (33, 10), (31, 89)),
            ((17, 1), (31, -8), (34, 2), (34, 85)))
    for side in (-1, 1):
        for k, (hip, knee, ankle, tip) in enumerate(reversed(legs)):
            k = 2 - k
            up = 3 if walk and (k + (side > 0) + frame) % 2 == 0 else 0
            wide = 1 if charge or dizzy else 0
            drop = 4 if dizzy else -2 if charge else 0
            hx, hy = sx + side * hip[0], sy + hip[1]
            kx, ky = sx + side * (knee[0] + wide), sy + knee[1] - up + drop
            ax, ay = sx + side * (ankle[0] + wide), sy + ankle[1] - up + drop
            tx, ty = sx + side * (tip[0] + wide), tip[1] - up
            ay = min(ay, ty - 6)
            mat = LEG if k == 0 else LEG_BACK
            crab_leg(c, (hx, hy), (kx, ky), (ax, ay), (tx, ty), 3.4 - k * 0.4, mat)
    # The underside and mouth below the front of the shell.
    c.add(c.ell(sx - 1, sy + 10, 19, 8), UNDER, lo=-0.5, hi=0.9)
    for dx in (-6, -2, 2, 6):
        c.pts([(sx - 1 + dx, sy + 12 + j) for j in range(4)], SAND[0])
    c.pts([(sx - 4 + j, sy + 16) for j in range(7)], WOOD[0])
    # Eye stalks rising from the top of the shell, behind the crown.
    eye_y = sy - (21 if charge else 24 if dizzy else 27)
    eyes = ((sx - 16, eye_y), (sx + 14, eye_y + 1))
    for ex, ey in eyes:
        c.add(c.cap(ex + (2 if ex < sx else -2), sy - 6, ex, ey + 2, 2.4, 2.0), SHELL,
              lo=-0.4)
    # The shell.
    c.add(c.ell(sx, sy, 24, 16), SHELL, lo=-0.4, hi=0.95)
    rim = (c.ell(sx, sy, 24, 16) > 0) & (c.ell(sx, sy - 3, 23, 14) == 0)
    c.tone_mask(rim, -1)
    # Spikes on the shell's sides.
    for side in (-1, 1):
        for k, a in enumerate((0.1, 0.45)):
            x = sx + side * 24 * math.cos(a)
            y = sy - 16 * math.sin(a)
            c.add(c.cap(x - side, y, x + side * 4, y - 2 - k, 1.6, 0.5), SHELL_DARK, cast=False)
    # Bumps over the top: a lit pixel with a shadow under it.
    rng = random.Random(77)
    for _ in range(40):
        a = rng.uniform(0, 2 * math.pi)
        r = math.sqrt(rng.uniform(0.05, 0.85))
        x, y = sx + math.cos(a) * 23 * r, sy - 1 + math.sin(a) * 13 * r
        c.tone(x, y, +1)
        c.tone(x + 1, y + 1, -1)
    # A glossy shine on the top left of the shell.
    for i in range(9):
        a = math.pi * (1.12 + i * 0.045)
        x, y = sx + math.cos(a) * 17, sy - 2 + math.sin(a) * 10
        c.px(x, y, CORAL[2] if 2 <= i <= 6 else RED[3])
    # Two grooves curving over the shell.
    for side in (-1, 1):
        for t in range(12):
            x = sx + side * (8 + t * 0.6)
            y = sy - 9 + t
            c.tone(x, y, -1)
            c.tone(x - side, y, +1)
    # Barnacles.
    for x, y, r in ((-16, -2, 3.0), (-12, 3, 2.0), (-20, 4, 1.8), (16, -3, 3.2),
                    (20, 2, 2.0), (12, 2, 1.6), (5, 8, 1.6), (-7, 9, 1.8), (-2, -3, 1.4)):
        barnacle(c, sx + x, sy + y, r)
    crown_band(c, sx - 1, sy - 25, 11, tilt=3.0 if dizzy else 0.0)
    # The claws.
    if walk:
        lift_l = 2 if frame == 0 else 0
        lift_r = 0 if frame == 0 else 2
        for side, lift, size in ((-1, lift_l, 11.0), (1, lift_r, 10.0)):
            shoulder = (sx + side * 19, sy + 2)
            elbow = (sx + side * 31, sy - 9 - lift)
            palm = (sx + side * (25 if side < 0 else 27), sy - 26 - lift)
            c.add(np.maximum(c.cap(shoulder[0], shoulder[1], elbow[0], elbow[1], 4.6, 4.0),
                             c.cap(elbow[0], elbow[1], palm[0], palm[1] + 6, 4.0, 4.4)), SHELL,
                  lo=-0.4)
            pincer(c, palm[0], palm[1], -math.pi / 2 + side * 0.3, size, 0.42)
    elif charge:
        # Claws thrust forward and low, pincers open, pointing the way it charges.
        c.add(np.maximum(c.cap(sx + 20, sy + 3, sx + 25, sy + 11, 4.4, 4.0),
                         c.cap(sx + 25, sy + 11, sx + 16, sy + 17, 4.0, 4.0)), SHELL, lo=-0.4)
        pincer(c, sx + 9, sy + 17, math.pi * 0.98, 10.0, 0.42)
        c.add(np.maximum(c.cap(sx - 19, sy + 2, sx - 25, sy + 5, 4.6, 4.2),
                         c.cap(sx - 25, sy + 5, sx - 16, sy + 8, 4.2, 4.0)), SHELL, lo=-0.4)
        pincer(c, sx - 16, sy + 8, math.pi * 0.85, 10.5, 0.5)
    else:
        # Claws hanging limp on the ground at the sides.
        for side, size in ((-1, 11.0), (1, 9.5)):
            c.add(np.maximum(c.cap(sx + side * 20, sy + 2, sx + side * 28, sy + 6, 4.4, 4.0),
                             c.cap(sx + side * 28, sy + 6, sx + side * 27, sy + 9, 4.0,
                                   4.0)), SHELL, lo=-0.4)
            pincer(c, sx + side * 27, sy + 9, math.pi / 2 + side * 0.45, size, 0.12)
    # The eyes on top of their stalks, in front of everything.
    mode = "dizzy" if dizzy else "angry" if charge else "bead"
    for k, (ex, ey) in enumerate(eyes):
        crab_eye(c, ex, ey, mode, k)
    c.outline()
    if dizzy:
        for x, y in ((20, 14), (60, 10), (40, 6)):
            star(c, x, y, YELLOW[0], YELLOW[1])
            for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
                if not c.on(x + dx, y + dy):
                    c.px(x + dx, y + dy, ORANGE[1])
        for x, y, r in ((30, 10, 2), (50, 16, 1.5), (12, 24, 1.5), (68, 22, 2)):
            ring = (np.abs(np.hypot(c.X - x, c.Y - y) - r) < 0.7) & ~c.solid
            c.fill(ring, SEA[3])
            c.px(x - 1, y - 1, SEA[5])
    return c.image()


def make_king_pincer():
    return sheet([crab_frame(i) for i in range(4)]), {}


# --- Cinderhulk --------------------------------------------------------------

ROCK = Mat([INK[0], BASALT[0], BASALT[1], BASALT[2], GREY[0]], INK[0])  # GREY: rim light
ROCK_BACK = Mat([INK[0], BASALT[0], BASALT[1], BASALT[2]], INK[0])
COLUMN = Mat([BASALT[0], BASALT[1], BASALT[2], GREY[0]], INK[0])
LAVA = [RED[1], ORANGE[0], ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]]
EMBER = [RED[0], RED[1], ORANGE[0], ORANGE[1]]          # cracks while asleep
HW, HH = 80, 96
FIST_R = 10.5        # the club fist's radius

# Where the joints are in each frame: torso offset, head, shoulders, elbows,
# hands (front arm L, club arm R), hips, knees and feet.
HULK_POSES = {
    0: dict(t=(0, 0), head=(33, 27), sl=(20, 40), el=(14, 55), hl=(13, 69),
            sr=(60, 38), er=(67, 54), hr=(66, 72), kl=(29, 80), fl=(27, 92),
            kr=(51, 79), fr=(53, 90), club_back=True),
    1: dict(t=(0, 1), head=(33, 28), sl=(20, 41), el=(15, 56), hl=(16, 71),
            sr=(60, 39), er=(66, 55), hr=(63, 73), kl=(29, 79), fl=(28, 90),
            kr=(51, 80), fr=(52, 92), club_back=True),
    2: dict(t=(1, -1), head=(35, 27), sl=(21, 39), el=(13, 48), hl=(10, 57),
            sr=(61, 36), er=(68, 25), hr=(60, 14), kl=(27, 80), fl=(23, 92),
            kr=(53, 80), fr=(57, 92), club_back=True),
    3: dict(t=(-3, 3), head=(28, 32), sl=(17, 43), el=(11, 52), hl=(9, 62),
            sr=(55, 41), er=(38, 58), hr=(19, 79), kl=(27, 81), fl=(24, 92),
            kr=(52, 81), fr=(58, 92), club_back=False),
    4: dict(t=(-4, 4), head=(26, 33), sl=(17, 44), el=(14, 58), hl=(22, 62),
            sr=(55, 42), er=(62, 55), hr=(66, 64), kl=(21, 80), fl=(17, 92),
            kr=(52, 82), fr=(64, 91), club_back=True),
    5: dict(t=(-1, 11), head=(31, 41), sl=(19, 51), el=(16, 66), hl=(22, 80),
            sr=(59, 49), er=(66, 64), hr=(66, 82), kl=(24, 80), fl=(25, 92),
            kr=(52, 86), fr=(66, 92), club_back=True, kneel=True),
}


def plates(c, mask, seeds, lava, glow=LAVA, share=0.5):
    """Cracks the rock under mask into plates: some seams glow with lava,
    the rest are dark; each plate's top-left edge catches the light. The
    pattern depends only on where the seeds lie relative to each other, so it
    stays the same from frame to frame."""
    if not mask.any() or len(seeds) < 2:
        return
    rng = random.Random(round((seeds[0][0] - seeds[1][0]) * 100)
                        + round((seeds[0][1] - seeds[1][1]) * 10))
    sx = np.array([p[0] for p in seeds])[:, None, None]
    sy = np.array([p[1] for p in seeds])[:, None, None]
    d = np.hypot(c.X[None] - sx, c.Y[None] - sy)
    order = np.argsort(d, axis=0)
    first, second = order[0], order[1]
    d1 = np.take_along_axis(d, order[:1], 0)[0]
    d2 = np.take_along_axis(d, order[1:2], 0)[0]
    gap = d2 - d1
    seam = mask & (gap < 1.0)
    # Each plate a little lighter or darker than the next.
    shift = {i: rng.choice((-1, 0, 0, 1)) for i in range(len(seeds))}
    for i, delta in shift.items():
        if delta:
            c.tone_mask(mask & (first == i) & ~seam, delta)
    lit = look(seam, -1, -1) & mask & ~seam
    dark = look(seam, 1, 1) & mask & ~seam
    c.tone_mask(lit, +1)
    c.tone_mask(dark, -1)
    # Which seams carry lava: decided per pair of plates.
    pair = np.minimum(first, second) * 97 + np.maximum(first, second)
    hot = np.zeros(mask.shape, bool)
    for key in np.unique(pair[seam]):
        if random.Random(int(key) * 7 + 3).random() < share:
            hot |= seam & (pair == key)
    if lava:
        c.fill(seam & ~hot, INK[0])
        c.fill(hot, glow[1])
        c.fill(hot & (gap < 0.5), glow[-2] if len(glow) > 4 else glow[-1])
        c.fill(look(hot, 0, -1) & mask & ~seam & (gap < 1.8), glow[0])
    else:
        c.fill(seam, INK[0])


def seeds_in(rng, cx, cy, rx, ry, n):
    """n points spread over an oval, kept apart so no plate is a sliver."""
    gap = 0.8 * math.sqrt(math.pi * rx * ry / n)
    out = []
    for _ in range(n * 40):
        if len(out) == n:
            break
        a = rng.uniform(0, 2 * math.pi)
        r = math.sqrt(rng.uniform(0, 1))
        p = (cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r)
        if all(math.hypot(p[0] - q[0], p[1] - q[1]) >= gap for q in out):
            out.append(p)
    return out


def basalt_column(c, x, y, ang, length, width, hot, glow):
    """A six-sided basalt pillar jutting out of the body, its tip glowing."""
    tx, ty = x + math.cos(ang) * length, y + math.sin(ang) * length
    px, py = -math.sin(ang) * width, math.cos(ang) * width
    pts = [(x + px, y + py), (tx + px * 0.8, ty + py * 0.8), (tx - px * 0.8, ty - py * 0.8),
           (x - px, y - py)]
    c.add(c.poly(pts, 1.5), COLUMN, lo=-0.3, hi=0.9)
    # A lit face on the left, a dark one on the right.
    for i in range(int(length)):
        q = i / max(1, length)
        bx = x + (tx - x) * q
        by = y + (ty - y) * q
        c.tone(bx - px * 0.35, by - py * 0.35, +1)
        c.tone(bx + px * 0.45, by + py * 0.45, -1)
    top = c.ell(tx, ty, width * 0.85, width * 0.55)
    if hot:
        c.add(top, Mat([glow[1], glow[2], glow[3], glow[4]], RED[0]), cast=False, lo=-0.5,
              hi=0.9)
    else:
        c.add(top, Mat([BASALT[1], BASALT[2], GREY[0], GREY[1]], INK[0]), cast=False)


def rock_fist(c, x, y, r, hot, glow, ang=0.0):
    """A huge fist of rock with knuckles."""
    c.add(c.ell(x, y, r, r * 0.9), ROCK, lo=-0.5, hi=1.05)
    m = c.ell(x, y, r, r * 0.9) > 0
    plates(c, m, seeds_in(random.Random(5), x, y, r, r, 5), hot, glow, 0.6)
    ca, sa = math.cos(ang), math.sin(ang)
    for k in range(4):
        off = (k - 1.5) * r * 0.42
        kx = x + ca * r * 0.55 - sa * off
        ky = y + sa * r * 0.55 + ca * off
        c.add(c.ell(kx, ky, r * 0.3, r * 0.27), ROCK, cast=False, lo=-0.4, hi=0.9)


def hulk_frame(frame):
    """0, 1 walking; 2 wind-up; 3 the smash; 4 the charge; 5 on one knee."""
    p = HULK_POSES[frame]
    c = Canvas(HW, HH)
    tx, ty = p["t"]
    kneel = p.get("kneel", False)
    hot = True
    glow = EMBER if kneel else LAVA

    def T(x, y):
        return x + tx, y + ty

    sl, sr = T(*p["sl"]), T(*p["sr"])
    hip_l, hip_r = T(32, 68), T(48, 68)
    # The club arm behind the body (except when it swings across the front).
    def club_arm(back):
        mat = ROCK_BACK if back else ROCK
        er, hr = p["er"], p["hr"]
        h = np.maximum(c.cap(sr[0], sr[1], er[0], er[1], 8.0, 6.5),
                       c.cap(er[0], er[1], hr[0], hr[1], 6.5, 7.5))
        m = c.add(h, mat, lo=-0.5, hi=1.1)
        plates(c, m, seeds_in(random.Random(31), (sr[0] + hr[0]) / 2, (sr[1] + hr[1]) / 2,
                              9, 14, 7), hot, glow, 0.35)
        ang = math.atan2(hr[1] - er[1], hr[0] - er[0])
        rock_fist(c, hr[0], hr[1], FIST_R, hot, glow, ang)
        # Basalt spikes on the forearm.
        for q, l in ((0.35, 7), (0.6, 6)):
            bx = er[0] + (hr[0] - er[0]) * q
            by = er[1] + (hr[1] - er[1]) * q
            basalt_column(c, bx, by, ang - math.pi / 2 - 0.3, l, 2.2, frame != 5, glow)

    if p["club_back"]:
        club_arm(True)
    # Legs: thick columns with big flat feet.
    for hip, knee, foot, mat in ((hip_r, p["kr"], p["fr"], ROCK_BACK),
                                 (hip_l, p["kl"], p["fl"], ROCK)):
        h = np.maximum(c.cap(hip[0], hip[1], knee[0], knee[1], 8.5, 7.5),
                       c.cap(knee[0], knee[1], foot[0], foot[1] - 6, 7.5, 7.0))
        m = c.add(h, mat, lo=-0.45, hi=0.9)
        plates(c, m, seeds_in(random.Random(int(hip[0])), knee[0], knee[1], 7, 12, 5), hot,
               glow, 0.4)
        c.add(c.ell(foot[0] - 1, foot[1] - 3, 8.5, 4.2), mat, lo=-0.5, hi=0.9)
        for dx in (-6, -2, 2):
            c.px(foot[0] - 1 + dx, foot[1], INK[0])
    # The torso: a hunched mass of rock, shoulders like boulders.
    body = np.maximum.reduce([
        c.ell(*T(40, 47), 21, 18), c.ell(*T(40, 61), 15, 11),
        c.ell(sl[0] + 1, sl[1] - 2, 12, 10.5), c.ell(sr[0] - 1, sr[1] - 2, 12, 10.5)])
    m = c.add(body, ROCK, lo=-0.5, hi=1.1)
    plates(c, m, seeds_in(random.Random(5), *T(40, 48), 24, 22, 15), hot, glow, 0.4)
    # The glowing heart: a big crack in the chest.
    hx, hy = T(37, 49)
    core = c.rell(hx, hy, 4.5, 2.6, -0.5)
    c.fill(core > 0, glow[-3])
    c.fill(c.rell(hx, hy, 2.6, 1.3, -0.5) > 0, glow[-1])
    for dx, dy in ((-6, -3), (-8, -5), (5, 3), (7, 6), (8, 7)):
        c.px(hx + dx, hy + dy, glow[2])
    # Basalt columns sticking up from the back and shoulders.
    for (bx, by), ang, l, w in (((sr[0] + 2, sr[1] - 8), -1.25, 12, 2.6),
                                ((sr[0] + 8, sr[1] - 4), -0.9, 9, 2.3),
                                ((sl[0] - 2, sl[1] - 8), -1.95, 9, 2.3),
                                ((sl[0] + 6, sl[1] - 10), -1.7, 6, 2.0)):
        basalt_column(c, bx, by, ang, l, w, frame != 5, glow)
    # The head, sunk between the shoulders: a craggy block with a heavy brow,
    # deep-set burning eyes and a jutting jaw.
    hx, hy = p["head"]
    head = np.maximum(c.ell(hx, hy - 1, 9.5, 8), c.poly([(hx - 10, hy + 2), (hx + 9, hy + 1),
                                                         (hx + 7, hy + 11), (hx - 9, hy + 11)],
                                                        3.0))
    m = c.add(head, ROCK, lo=-0.45, hi=1.05)
    plates(c, m, [(hx - 4, hy - 6), (hx + 5, hy - 5), (hx - 6, hy + 8), (hx + 4, hy + 8)],
           False)
    # The brow: a thick ridge dipping in the middle (a scowl).
    brow = [(hx - 9, hy - 3), (hx - 2, hy + 0), (hx, hy + 0.5), (hx + 2, hy), (hx + 8, hy - 3)]
    c.add(c.chain(brow, 2.2), ROCK, lo=-0.3, hi=1.05)
    for bx, by in brow[:-1]:
        c.px(bx + 1, by - 2, BASALT[2])
    # Eye sockets under the brow.
    for ex, d in ((hx - 5, 1), (hx + 4, -1)):
        c.pts([(ex - 2, hy + 2), (ex - 1, hy + 2), (ex, hy + 2), (ex + 1, hy + 2),
               (ex + 2, hy + 2), (ex - 1, hy + 3), (ex, hy + 3), (ex + 1, hy + 3)], INK[0])
        if kneel:
            c.pts([(ex - 1, hy + 3), (ex, hy + 3), (ex + 1, hy + 3)], glow[1])
        else:
            c.pts([(ex - 1, hy + 2), (ex, hy + 2), (ex + 1, hy + 2)], LAVA[3])
            c.px(ex + d, hy + 2, LAVA[5])
            c.px(ex, hy + 3, LAVA[1])
    # The mouth: a straight crack in the jaw, glowing hotter when it attacks.
    mouth = [(hx - 6, hy + 8), (hx - 3, hy + 7), (hx, hy + 8), (hx + 3, hy + 7),
             (hx + 5, hy + 8)]
    c.pts(path_points(mouth), INK[0])
    if not kneel:
        c.pts(path_points(mouth[1:4]), LAVA[4] if frame in (2, 3, 4) else LAVA[2])
        if frame in (3, 4):
            c.pts([(hx - 2, hy + 9), (hx - 1, hy + 9), (hx + 1, hy + 9), (hx + 2, hy + 9)],
                  LAVA[1])
    else:
        c.pts(path_points(mouth[1:4]), glow[0])
    # The free arm in front.
    el, hl = p["el"], p["hl"]
    h = np.maximum(c.cap(sl[0], sl[1] + 2, el[0], el[1], 7.0, 6.0),
                   c.cap(el[0], el[1], hl[0], hl[1], 6.0, 6.5))
    m = c.add(h, ROCK, lo=-0.5, hi=1.1)
    plates(c, m, seeds_in(random.Random(17), el[0], el[1], 6, 12, 5), hot, glow, 0.3)
    rock_fist(c, hl[0], hl[1], 7.0, hot, glow,
              math.atan2(hl[1] - el[1], hl[0] - el[0]))
    if not p["club_back"]:
        club_arm(False)
    if frame == 3:
        # Where the fist hits the ground: rock chips flying, the ground split.
        hr = p["hr"]
        for dx, dy, r in ((-13, 2, 2.2), (-10, -8, 1.6), (13, 5, 2.0), (-15, -3, 1.4)):
            x, y = hr[0] + dx, hr[1] + dy
            if not c.on(x, y):
                c.add(c.ell(x, y, r, r * 0.85), ROCK, cast=False)
        for path in (((hr[0] - 6, 92), (hr[0] - 11, 93), (hr[0] - 15, 92)),
                     ((hr[0] + 8, 92), (hr[0] + 13, 93), (hr[0] + 17, 92))):
            for x, y in path_points(path):
                if not c.on(x, y):
                    c.px(x, y, LAVA[3])
                    c.px(x, y - 1, LAVA[1])
    c.outline()
    if frame == 3:
        for dx, dy in ((-12, -12), (8, -14), (16, -6), (-3, -17)):
            star(c, hr[0] + dx, hr[1] + dy, ORANGE[1], YELLOW[1])
    if frame == 4:
        for x, y in ((74, 30), (70, 20), (76, 44)):
            c.px(x, y, ORANGE[2])
            c.px(x + 1, y, ORANGE[0])
    if frame in (0, 1, 2):
        for x, y in ((66 + frame, 18 - frame), (24, 16 + frame), (72, 30)):
            if not c.on(x, y):
                c.px(x, y, ORANGE[2] if frame % 2 else YELLOW[0])
    return c.image()


def make_cinderhulk():
    frames = [hulk_frame(i) for i in range(6)]
    fist = {"club fist (middle, radius %g) in frame %d" % (FIST_R, i): HULK_POSES[i]["hr"]
            for i in (2, 3)}
    return sheet(frames), fist


# --- Captain Vex Blackgale ---------------------------------------------------

COAT = Mat([INK[0], INK[1], SEA[0], INK[2], GREY[0]], INK[0])
COAT_BACK = Mat([INK[0], INK[1], SEA[0], INK[2]], INK[0])
VEST = Mat([RED[0], RED[1], RED[2], RED[3]], INK[0])
HAT = Mat([INK[0], BASALT[0], BASALT[1], BASALT[2]], INK[0])
FEATHER = Mat([GREY[0], GREY[1], GREY[2], GREY[3], GREY[4]], INK[1])
HAIR = Mat([INK[0], INK[1], BASALT[1]], INK[0])
CLOTH = Mat([GREY[1], GREY[2], GREY[3], GREY[4]], INK[1])
TROUSERS = Mat([INK[0], BASALT[0], BASALT[1], BASALT[2]], INK[0])
BOOT = Mat([INK[0], WOOD[0], WOOD[1], WOOD[2]], INK[0])
GLOVE = Mat([INK[0], INK[1], BASALT[1], BASALT[2]], INK[0])
BLADE = Mat([GREY[0], GREY[1], GREY[2], GREY[3], GREY[4]], INK[1])
TRIM = Mat([ORANGE[0], ORANGE[2], YELLOW[0], YELLOW[1]], WOOD[0])
VW, VH = 80, 96

# Each frame: body offset, legs (hip, knee, foot) front and back, the free
# arm (shoulder, elbow, hand), the sword arm and the cutlass (angle, bend),
# how far the coat tails swing, and the head's offset.
VEX_POSES = {
    0: dict(t=(0, 0), lf=((35, 62), (32, 77), (28, 92)), lb=((45, 62), (48, 76), (52, 91)),
            fa=((29, 40), (22, 50), (30, 58)), sa=((51, 40), (57, 50), (59, 59)),
            blade=(0.95, 0.4, 24), sway=1, head=(0, 0)),
    1: dict(t=(0, 1), lf=((35, 62), (35, 77), (34, 91)), lb=((45, 62), (44, 78), (44, 92)),
            fa=((29, 40), (22, 50), (30, 58)), sa=((51, 40), (57, 50), (58, 59)),
            blade=(1.05, 0.4, 24), sway=-1, head=(0, 0)),
    2: dict(t=(1, -1), lf=((35, 62), (30, 77), (25, 92)), lb=((45, 62), (50, 77), (55, 92)),
            fa=((29, 40), (20, 43), (11, 45)), sa=((51, 38), (60, 31), (57, 24)),
            blade=(-0.85, 0.35, 23), sway=2, head=(1, 0)),
    3: dict(t=(-2, 2), lf=((35, 62), (29, 77), (24, 92)), lb=((45, 62), (51, 77), (57, 92)),
            fa=((29, 40), (24, 49), (30, 55)), sa=((50, 40), (40, 51), (27, 59)),
            blade=(2.2, 0.35, 25), sway=3, head=(-2, 1)),
    4: dict(t=(-4, 4), lf=((35, 62), (24, 74), (18, 92)), lb=((45, 62), (54, 78), (64, 92)),
            fa=((31, 40), (40, 47), (47, 50)), sa=((49, 40), (37, 46), (26, 49)),
            blade=(3.17, 0.2, 19), sway=7, head=(-3, 2)),
    5: dict(t=(0, 10), lf=((34, 62), (24, 64), (23, 81)), lb=((45, 62), (49, 80), (63, 81)),
            fa=((29, 40), (22, 50), (24, 58)), sa=((51, 40), (58, 50), (60, 58)),
            blade=(1.57, 0.0, 23), sway=0, head=(-2, 3), kneel=True),
}


def cutlass(c, hx, hy, ang, bend, length):
    """A curved cutlass held at (hx, hy): blade along ang, curving back by
    bend (radians) towards the tip; a gold basket guard round the hand.
    Returns the tip."""
    pts = [(hx, hy)]
    x, y = hx, hy
    n = 24
    for i in range(n):
        a = ang + bend * (i / n) ** 2
        x += math.cos(a) * length / n
        y += math.sin(a) * length / n
        pts.append((x, y))
    gx, gy = pts[3]
    radii = [1.3 + 1.1 * math.sin(math.pi * min(1.0, i / n * 1.25) / 2) if i < n * 0.8
             else 2.4 * (n - i) / (n * 0.2) + 0.5 for i in range(n + 1)]
    c.add(c.chain(pts[3:], radii[3:]), BLADE, lo=-0.35, hi=0.9)
    # The edge (on the inside of the curve) bright, the spine dark, a blue glint.
    nx, ny = -math.sin(ang), math.cos(ang)
    if math.cos(ang) < 0:
        nx, ny = -nx, -ny
    for i in range(5, n - 1):
        px, py = pts[i]
        r = radii[i] * 0.7
        c.px(px + nx * r, py + ny * r, GREY[4] if i % 5 else SEA[4])
        c.tone(px - nx * r, py - ny * r, -1)
    for i in (8, 15, 20):
        px, py = pts[i]
        c.px(px, py, SEA[3])
    # Hilt: a crossguard, the knuckle bow round the hand and a pommel.
    c.add(c.cap(gx + nx * 3, gy + ny * 3, gx - nx * 3, gy - ny * 3, 1.3, 1.3), TRIM, cast=False)
    bow = bezier([(gx + nx * 3, gy + ny * 3), (hx + nx * 5 - math.cos(ang) * 2,
                                               hy + ny * 5 - math.sin(ang) * 2),
                  (hx - math.cos(ang) * 4, hy - math.sin(ang) * 4)], 10)
    c.add(c.chain(bow, 0.9), TRIM, cast=False, lo=-0.6, hi=0.6)
    c.add(c.ell(hx - math.cos(ang) * 4.5, hy - math.sin(ang) * 4.5, 1.6, 1.6), TRIM, cast=False)
    return pts[-1]


def spark(c, x, y, size=3):
    """A little zig-zag of lightning."""
    pts = [(x, y), (x + 1, y - 1), (x, y - 2), (x + 2, y - size), (x + 1, y - size - 1)]
    for px_, py_ in pts:
        if not c.on(px_, py_):
            c.px(px_, py_, SEA[4])
    c.px(x + 1, y - 1, SEA[5])


def sleeve(c, s, e, h, mat=COAT, cuff=True):
    """An arm in the coat sleeve, with a big gold-trimmed cuff and a glove."""
    c.add(np.maximum(c.cap(s[0], s[1], e[0], e[1], 4.2, 3.6),
                     c.cap(e[0], e[1], h[0], h[1], 3.6, 3.4)), mat, lo=-0.4, hi=0.95)
    if cuff:
        ux, uy = h[0] - e[0], h[1] - e[1]
        n = math.hypot(ux, uy) or 1
        ux, uy = ux / n, uy / n
        cx, cy = h[0] - ux * 4, h[1] - uy * 4
        c.add(c.cap(cx - ux * 1.5, cy - uy * 1.5, cx + ux * 1.5, cy + uy * 1.5, 4.0, 4.2), COAT,
              cast=False, lo=-0.4, hi=0.95)
        edge = c.cap(cx - ux * 1.6, cy - uy * 1.6, cx - ux * 1.6, cy - uy * 1.6, 4.2, 4.2)
        c.fill((edge > 0) & (c.cap(cx, cy, cx, cy, 3.2, 3.2) == 0), YELLOW[0])
    c.add(c.ell(h[0], h[1], 3.4, 3.2), GLOVE, lo=-0.4, hi=0.9)


# The captain's face, looking left, pixel by pixel from (hx - 7, hy - 5): an eye
# patch over the far eye, a stern eye under a heavy brow, a moustache and a
# pointed beard. Letters are colours (see FACE_COLOURS); dots are left clear.
VEX_FACE = (
    "..hhhhhhggh",
    ".hsssssksgh",
    ".sSLLLkSShh",
    ".SkkkkbbbSh",
    "SSkPPkSewsh",
    "LSkPPkSSSEh",
    "LSSkkSLSsEh",
    ".SSSLSSSsh.",
    ".smmSmmSsh.",
    "..rrrSSsh..",
    "..mmmSsh...",
    "...mmsh....",
    "...m.......",
)
FACE_COLOURS = {
    "h": INK[1], "g": GREY[3], "s": WOOD[2], "S": SAND[1], "L": SAND[2], "k": INK[0],
    "P": INK[1], "b": INK[0], "e": INK[0], "w": GREY[4], "E": WOOD[2], "m": INK[1],
    "r": RED[0],
}


def vex_head(c, hx, hy, kneel):
    """The captain's head at (hx, hy): long dark hair with a storm-grey streak,
    the face, a black tricorn with gold trim and a white-grey feather."""
    tilt = 2 if kneel else -2       # the hat sits higher than the head's middle
    # Hair: a dark mass at the back, hanging to the collar in a tail.
    c.add(np.maximum(c.ell(hx + 4, hy - 1, 6.5, 6.5), c.cap(hx + 6, hy + 2, hx + 8, hy + 11,
                                                             3.6, 2.4)), HAIR, lo=-0.4, hi=0.9)
    # The storm-grey streak sweeping back from the temple and down the tail.
    streak = path_points([(hx + 2, hy - 6), (hx + 5, hy - 6), (hx + 8, hy - 4),
                          (hx + 10, hy)])
    for i, (x, y) in enumerate(streak):
        c.px(x, y, GREY[3] if i % 3 else GREY[4])
        c.px(x, y + 1, GREY[2])
        c.px(x - 1, y + 2, GREY[1])
    c.pts([(hx + 9, hy + 5), (hx + 8, hy + 8)], GREY[2])
    for j, row in enumerate(VEX_FACE):
        for i, ch in enumerate(row):
            if ch == ".":
                continue
            if kneel and ch in "ew":
                ch = "b" if ch == "e" else "s"
            c.px(hx - 7 + i, hy - 5 + j, FACE_COLOURS[ch])
    # The tricorn: the crown, then the brim turned up in front, gold-trimmed.
    c.add(c.ell(hx + 2, hy - 12 + tilt, 8.5, 5.5), HAT, lo=-0.4, hi=0.95)
    top = [(hx - 14, hy - 12 + tilt), (hx - 7, hy - 8 + tilt), (hx + 2, hy - 7 + tilt),
           (hx + 11, hy - 9 + tilt), (hx + 18, hy - 14 + tilt)]
    low = [(hx + 15, hy - 7 + tilt), (hx + 4, hy - 4 + tilt), (hx - 5, hy - 4 + tilt),
           (hx - 11, hy - 7 + tilt)]
    c.add(c.poly(top + low, 2.0), HAT, lo=-0.5, hi=0.9)
    trim = bezier(top[:3], 12) + bezier(top[2:], 12)
    c.add(c.chain(trim, 0.9), TRIM, cast=False, lo=-0.6, hi=0.6)
    c.add(c.ell(hx + 11, hy - 9 + tilt, 1.8, 1.8), TRIM, cast=False)
    # The feather sweeping back from the hat.
    plume = bezier([(hx + 9, hy - 13 + tilt), (hx + 15, hy - 21 + tilt),
                    (hx + 27, hy - 19 + tilt)], 20)
    c.add(c.chain(plume, [2.6 * math.sin(math.pi * (0.15 + 0.85 * i / 20)) + 0.6
                          for i in range(21)]), FEATHER, lo=-0.4, hi=0.9)
    for i in range(4, 19, 3):
        x, y = plume[i]
        c.tone(x + 1, y + 1, -2)


def vex_frame(frame):
    """0, 1 walking; 2 cutlass raised; 3 the slash; 4 the lunge; 5 on one knee.
    Returns the picture and where the cutlass's tip is."""
    p = VEX_POSES[frame]
    c = Canvas(VW, VH)
    tx, ty = p["t"]
    kneel = p.get("kneel", False)

    def T(x, y):
        return x + tx, y + ty

    def TP(pt):
        return T(*pt)

    sway = p["sway"]
    hem = 91 if kneel else 86
    sa = [TP(q) for q in p["sa"]]
    blade = (sa[2][0], sa[2][1]) + p["blade"]
    tip = None
    # The back panel of the coat, behind the legs.
    back = [T(30, 58), T(50, 58), (56 + tx + sway, hem - 2), (25 + tx + sway, hem - 2)]
    c.add(c.poly(back, 2.0), COAT_BACK, lo=-0.3, hi=0.9)
    if frame == 2:
        # Raised over the shoulder: the cutlass and arm are behind the body.
        tip = cutlass(c, *blade)
        sleeve(c, *sa)
    elif frame in (0, 1):
        sleeve(c, *sa)

    def legs(which):
        for hip, knee, foot in which:
            hip, knee = TP(hip), TP(knee)
            foot = TP(foot) if kneel else foot
            foot = (foot[0], min(foot[1], 93))
            c.add(c.cap(hip[0], hip[1], knee[0], knee[1], 4.2, 3.6), TROUSERS, lo=-0.4,
                  hi=0.95)
            c.add(c.cap(knee[0], knee[1], foot[0], foot[1] - 2, 3.8, 3.0), BOOT, lo=-0.4,
                  hi=0.95)
            # The boot's turned-down top and the foot.
            c.add(c.cap(knee[0] - 3.6, knee[1] + 1.5, knee[0] + 3.6, knee[1] + 1.5, 1.6, 1.6),
                  BOOT, cast=False, lo=-0.8, hi=0.6)
            if foot[1] >= 91:
                toe = -2 if foot[0] <= knee[0] + 4 else 3
                c.add(c.ell(foot[0] + toe, foot[1] - 1.5, 5.0, 2.6), BOOT, lo=-0.4, hi=0.95)
                c.px(foot[0] + toe - 1, foot[1] - 3, YELLOW[0])

    if not kneel:
        legs((p["lb"], p["lf"]))
    else:
        legs((p["lb"],))
    # The coat's body with the crimson waistcoat in the open front.
    body = [T(28, 36), T(52, 36), T(54, 43), T(51, 60), T(30, 60), T(26, 43)]
    c.add(c.poly(body, 3.0), COAT, lo=-0.4, hi=0.95)
    c.add(c.poly([T(34, 37), T(43, 37), T(44, 60), T(33, 60)], 2.0), VEST, lo=-0.4, hi=0.95)
    for y in (45, 49, 53):
        c.px(*T(38, y), YELLOW[0])
        c.px(*T(38, y + 1), ORANGE[0])
    # Gold trim down the coat's front edges, gold buttons beside them.
    for y in range(37, 60):
        c.px(*T(33 if y > 40 else 34, y), YELLOW[0] if y % 4 else YELLOW[1])
        c.px(*T(44, y), ORANGE[1] if y % 4 else YELLOW[0])
    for y in (42, 47, 52):
        c.px(*T(31, y), YELLOW[1])
        c.px(*T(47, y), YELLOW[0])
    # The front panels of the coat, flaring to the hem, with gold borders.
    for panel in ([T(29, 57), T(36, 57), (34 + tx + sway, hem), (20 + tx + sway, hem - 2)],
                  [T(43, 57), T(51, 57), (61 + tx + sway, hem - 2), (46 + tx + sway, hem + 1)]):
        m = c.add(c.poly(panel, 2.5), COAT, lo=-0.4, hi=0.95)
        rim = m & ~(look(m, 0, 2) & look(m, 2, 0) & look(m, -2, 0))
        c.fill(rim & (c.Y > panel[0][1] + 2), YELLOW[0])
        c.fill(rim & (c.Y > panel[0][1] + 2) & (c.Y > hem - 3), ORANGE[1])
    # The belt and its buckle.
    c.add(c.poly([T(30, 57), T(51, 57), T(51, 61), T(30, 61)], 1.0), BOOT, lo=-0.4)
    c.add(c.poly([T(35, 57), T(40, 57), T(40, 61), T(35, 61)], 1.0), TRIM, cast=False)
    c.px(*T(37, 59), WOOD[0])
    if kneel:
        # The front leg comes out through the open coat, its knee raised.
        legs((p["lf"],))
    # The high collar behind the head, the epaulettes and the cravat.
    hx, hy = 37 + tx + p["head"][0], 27 + ty + p["head"][1]
    c.add(c.poly([(hx - 6, hy + 3), (hx + 9, hy + 2), (hx + 13, hy + 11), (hx - 8, hy + 11)],
                 2.0), COAT, lo=-0.4, hi=0.95)
    for ex in (29, 51):
        ex, ey = T(ex, 38)
        c.add(c.ell(ex, ey, 6.5, 3.4), TRIM, lo=-0.4, hi=0.9)
        for dx in range(-5, 6, 2):
            c.pts([(ex + dx, ey + 3), (ex + dx, ey + 4)], ORANGE[1] if dx % 4 else YELLOW[0])
    vex_head(c, hx, hy, kneel)
    c.add(c.poly([(hx - 4, hy + 8), (hx + 2, hy + 8), (hx + 1, hy + 14), (hx - 2, hy + 15),
                  (hx - 5, hy + 12)], 1.5), CLOTH, lo=-0.4, hi=0.9)
    # The free arm.
    fa = [TP(q) for q in p["fa"]]
    sleeve(c, *fa)
    if frame in (0, 1):
        # Hanging at the side: the cutlass in front of the coat's edge.
        tip = cutlass(c, *blade)
        c.add(c.ell(sa[2][0], sa[2][1], 3.4, 3.2), GLOVE, lo=-0.4, hi=0.9)
    elif frame != 2:
        tip = cutlass(c, *blade)
        sleeve(c, *sa)
    c.outline()
    if frame == 2:
        spark(c, int(tip[0]) - 4, int(tip[1]) + 7)
        spark(c, int(tip[0]) + 1, int(tip[1]) + 15, 2)
    if frame == 3:
        # A crescent of light where the blade has just swept past.
        cx, cy, r = 46, 50, 41
        for i in range(60):
            t = i / 59
            a = math.radians(-150 - 70 * t)
            thick = 0.6 + 2.2 * math.sin(math.pi * t)
            for k in range(int(round(thick))):
                x, y = cx + math.cos(a) * (r - k), cy + math.sin(a) * (r - k)
                if not c.on(x, y):
                    c.px(x, y, SEA[5] if k == 0 else SEA[4])
    return c.image(), tip


def make_captain_vex():
    frames = [vex_frame(i) for i in range(6)]
    tips = {"cutlass tip in frame %d" % i: frames[i][1] for i in (2, 3)}
    return sheet([f[0] for f in frames]), tips


# --- Thalassor the Tidewyrm --------------------------------------------------

SERPENT = Mat([INK[0], SEA[0], SEA[1], SEA[2], SEA[3]], INK[0])     # deep blue, lit edges
SERPENT_BACK = Mat([INK[0], SEA[0], SEA[1], SEA[2]], INK[0])
BELLY = Mat([SEA[1], SEA[2], SEA[3], SEA[4]], SEA[0])
FIN = Mat([JUNGLE[2], SHALLOW[0], SHALLOW[1]], JUNGLE[0])
SPINE = Mat([JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0]], INK[0])
WYRM_EYE = Mat([ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]], RED[0])
MOUTH = Mat([RED[0], RED[1], CORAL[0], CORAL[1]], INK[0])
FANG = Mat([GREY[1], GREY[2], GREY[3], GREY[4]], INK[1])
TW2 = 128
WATER_Y = 113        # the whirlpool's middle: where the body goes under


def whirlpool(c):
    """A foaming whirlpool seen from above at a slant, spiralling in."""
    cx, cy, rx, ry = 64, WATER_Y, 61, 13
    nx, ny = (c.X - cx) / rx, (c.Y - cy) / ry
    r = np.sqrt(nx * nx + ny * ny)
    inside = r <= 1.0
    theta = np.arctan2(ny, nx)
    spiral = theta + 7.0 * r
    level = np.select([r < 0.22, r < 0.45, r < 0.7, r < 0.88], [0, 1, 2, 3], 4)
    band = np.sin(3 * spiral)
    level = level + (band > 0.35) - (band < -0.45)
    colours = [INK[1], SEA[0], SEA[1], SEA[2], SEA[3], SEA[4]]
    level = np.clip(level, 0, len(colours) - 1)
    for k, col in enumerate(colours):
        c.fill(inside & (level == k), col)
    # Foam: streaks along the spiral arms and a broken ring round the rim.
    foam = inside & (band > 0.86) & (r > 0.3)
    c.fill(foam, SEA[5])
    c.fill(foam & (band > 0.97) & (r > 0.5), GREY[4])
    rim = inside & (r > 0.86) & (np.sin(theta * 11 + 1.3) > -0.35)
    c.fill(rim, SEA[4])
    c.fill(rim & (r > 0.92) & (np.sin(theta * 11 + 1.3) > 0.2), GREY[4])
    # The dark throat of the whirlpool.
    c.fill((((c.X - cx) / 17) ** 2 + ((c.Y - cy) / 4.2) ** 2) <= 1.0, INK[1])
    c.fill((((c.X - cx) / 11) ** 2 + ((c.Y - cy) / 2.6) ** 2) <= 1.0, INK[0])


FOAM = Mat([SEA[3], SEA[4], SEA[5], GREY[4]], SEA[1])


def foam_collar(c, cx, y, half, seed):
    """Foam churning where the body meets the water: a wavy band across the
    front of the body and splashes heaped up at its sides."""
    rng = random.Random(seed)
    for side in (-1, 1):
        for k in range(2):
            x = cx + side * (half - 1 + k * 3) + rng.uniform(-0.5, 0.5)
            r = 2.8 - k * 0.9
            c.add(c.ell(x, y - r * 0.5 + k, r * 1.2, r), FOAM, cast=False, lo=-0.3, hi=0.9)
    for x in range(int(cx - half + 1), int(cx + half)):
        wave = round(math.sin(x * 0.9 + seed) * 0.7)
        if c.on(x, y + wave):
            c.px(x, y + wave, SEA[5] if (x + seed) % 3 else GREY[4])
            c.px(x, y + wave + 1, SEA[4])
            c.px(x, y + wave - 1, SEA[3] if x % 2 else SEA[4])


def scale_pattern(c, mask):
    """Rows of little scales over the body: a dark pixel under a light one."""
    yy, xx = np.mgrid[0:c.h, 0:c.w]
    grid = ((xx + (yy // 3) * 2) % 5 == 0) & (yy % 3 == 0)
    c.tone_mask(mask & grid, +1)
    c.tone_mask(mask & look(grid, 0, -1) & ~grid, -1)


def body_tube(c, pts, r0, r1, mat, clip=None, belly_side=None):
    """The serpent's body along a curve, thick at r0, thin at r1; belly plates
    down the side towards belly_side (+1 left of travel, -1 right)."""
    n = len(pts)
    radii = [r0 + (r1 - r0) * i / (n - 1) for i in range(n)]
    h = c.chain(pts, radii)
    m = c.add(h, mat, lo=-0.55, hi=1.25, clip=clip)
    if m is None:
        return None
    scale_pattern(c, m)
    if belly_side:
        belly = []
        for i in range(n):
            j0, j1 = max(0, i - 1), min(n - 1, i + 1)
            dx, dy = pts[j1][0] - pts[j0][0], pts[j1][1] - pts[j0][1]
            d = math.hypot(dx, dy) or 1
            px, py = dy / d * belly_side, -dx / d * belly_side
            belly.append((pts[i][0] + px * radii[i] * 0.3, pts[i][1] + py * radii[i] * 0.3))
        bm = c.add(c.chain(belly, [r * 0.45 for r in radii]), BELLY, line=False, cast=False,
                   lo=-0.7, hi=0.75, clip=clip if clip is not None else None)
        if bm is not None:
            bm &= m
            # Plates across the belly.
            for i in range(2, n, 3):
                x, y = belly[i]
                for k in range(-int(radii[i] * 0.5), int(radii[i] * 0.5) + 1):
                    j0, j1 = max(0, i - 1), min(n - 1, i + 1)
                    dx, dy = pts[j1][0] - pts[j0][0], pts[j1][1] - pts[j0][1]
                    d = math.hypot(dx, dy) or 1
                    qx, qy = x + dy / d * k, y - dx / d * k
                    if 0 <= int(qy) < c.h and 0 <= int(qx) < c.w and bm[int(qy), int(qx)]:
                        c.tone(qx, qy, -1)
    return m


def fin_fan(c, root, angles, lengths, width=2.0, membrane=True):
    """A fan of spines from root with webbing between them."""
    tips = [(root[0] + math.cos(a) * l, root[1] + math.sin(a) * l)
            for a, l in zip(angles, lengths)]
    if membrane:
        for t0, t1 in zip(tips, tips[1:]):
            mx = (t0[0] + t1[0]) / 2
            my = (t0[1] + t1[1]) / 2
            # The web sags a little between the spines.
            sag = 0.22
            mx = mx + (root[0] - mx) * sag
            my = my + (root[1] - my) * sag
            c.add(c.poly([root, t0, (mx, my), t1], 1.5), FIN, lo=-0.4, hi=0.9)
    for (tx, ty) in tips:
        c.add(c.cap(root[0], root[1], tx, ty, width, 0.6), SPINE, lo=-0.4, hi=0.9, cast=False)
    return tips


def wyrm_head(c, hx, hy, ang, open_amt, eye_open):
    """The head: (hx, hy) the back of the skull, ang where the snout points.
    Returns where the eye is."""
    ca, sa = math.cos(ang), math.sin(ang)

    def P(u, v):
        # u along the snout, v towards the top of the head.
        return hx + u * ca - v * sa, hy + u * sa + v * ca

    # The far cheek frill and the lower jaw.
    jaw_ang = ang - open_amt * (1 if ca < 0 else -1)
    ja, jb = math.cos(jaw_ang), math.sin(jaw_ang)
    hinge = P(1, -6)
    jaw_tip = (hinge[0] + ja * 26, hinge[1] + jb * 26)
    if open_amt > 0:
        # The inside of the mouth between the jaws.
        top_tip = P(28, -2)
        c.add(c.poly([P(2, -3), top_tip, (jaw_tip[0], jaw_tip[1]), hinge], 1.5), MOUTH,
              lo=-0.3, hi=1.1)
        mid = ((top_tip[0] + jaw_tip[0]) / 2 + 2, (top_tip[1] + jaw_tip[1]) / 2 + 2)
        tongue = bezier([P(4, -6), mid, jaw_tip], 12)
        c.add(c.chain(tongue[:9], [2.2 - 0.12 * i for i in range(9)]), Mat(
            [RED[1], CORAL[0], CORAL[1], CORAL[2]], RED[0]), cast=False, lo=-0.4, hi=0.9)
    c.add(c.cap(hinge[0], hinge[1], jaw_tip[0], jaw_tip[1], 5.5, 3.0), SERPENT, lo=-0.45,
          hi=0.95)
    # Teeth up from the lower jaw.
    for q in (0.4, 0.62, 0.84):
        bx = hinge[0] + (jaw_tip[0] - hinge[0]) * q
        by = hinge[1] + (jaw_tip[1] - hinge[1]) * q
        r = 5.5 + (3.0 - 5.5) * q
        # Towards the upper jaw: rotate the jaw direction to point up.
        ux, uy = jb, -ja
        if (P(10, 5)[0] - bx) * ux + (P(10, 5)[1] - by) * uy < 0:
            ux, uy = -ux, -uy
        sx, sy = bx + ux * r * 0.7, by + uy * r * 0.7
        c.add(c.cap(sx, sy, sx + ux * 3.5, sy + uy * 3.5, 1.2, 0.5), FANG, cast=False)
    # The skull and the upper snout.
    head = np.maximum(c.rell(*P(2, 1), 14, 11, ang), c.cap(*P(6, 1), *P(29, -1), 9.0, 5.0))
    m = c.add(head, SERPENT, lo=-0.55, hi=1.2)
    scale_pattern(c, m)
    # Pale scales along the upper lip.
    lip = [P(u, -1 - (9.0 + (5.0 - 9.0) * (u - 6) / 23) * 0.75) for u in range(8, 29, 2)]
    for x, y in lip:
        c.tone(x, y, +2)
    # Teeth down from the upper jaw.
    for u in (11, 16, 21, 26):
        r = 9.0 + (5.0 - 9.0) * (u - 6) / 23
        bx, by = P(u, -1 - r * 0.8)
        dx, dy = P(u, -1 - r * 0.8 - 4)
        c.add(c.cap(bx, by, dx, dy, 1.3, 0.5), FANG, cast=False)
    # Nostril, brow ridge and horn-like spines.
    c.px(*P(26, 1.5), INK[0])
    c.px(*P(25, 2.5), INK[0])
    brow = [P(u, 6.5 + 0.08 * max(0, u - 2) ** 1.2) for u in range(1, 15, 2)]
    c.add(c.chain(brow, [2.4] * len(brow)), SERPENT, lo=-0.3, hi=1.0, cast=True)
    ex, ey = P(8, 3.5)
    if eye_open:
        # One huge glowing eye with a slit pupil.
        c.add(c.ell(ex, ey, 6.2, 5.2), Mat([RED[0]], RED[0]), flat=0, cast=False)
        c.add(c.ell(ex, ey, 5.2, 4.3), WYRM_EYE, lo=-0.6, hi=0.7, cast=False)
        c.fill(c.ell(ex - 1, ey - 1, 2.4, 1.8) > 0, YELLOW[1])
        c.fill((np.abs(c.X - ex - 0.3) < 1.0) & (np.abs(c.Y - ey) < 3.6)
               & (c.ell(ex, ey, 5.2, 4.3) > 0), INK[0])
        c.px(ex - 2, ey - 2, GREY[4])
        c.px(ex - 1, ey - 2, GREY[4])
    else:
        # Shut tight: a heavy lid with a dark seam.
        c.add(c.ell(ex, ey, 5.0, 3.6), SERPENT, lo=-0.4, hi=1.0, cast=False)
        seam = [(ex - 5 + i, ey + 0.5 + 0.08 * (i - 5) ** 2) for i in range(11)]
        c.pts([(round(x), round(y)) for x, y in seam], INK[0])
        c.pts([(round(x), round(y) + 1) for x, y in seam[2:9]], SEA[0])
    return (ex, ey)


def wyrm_frame(frame):
    """0 guarded: reared back, eye shut, crest flared; 1 open: head lowered,
    mouth open, the eye open. Returns the picture and the eye's place."""
    c = Canvas(TW2, TW2)
    open_ = frame == 1
    above = c.Y < WATER_Y
    whirlpool(c)
    # A coil arching out of the water behind, and the tail fluke on the left.
    coil = bezier([(84, WATER_Y + 1), (90, 82), (112, 84), (118, WATER_Y)], 24)
    body_tube(c, coil, 8.0, 6.0, SERPENT_BACK, clip=above, belly_side=None)
    fin_fan(c, (101, 82), [-2.0, -1.7, -1.4, -1.1, -0.8], [9, 12, 12, 10, 7], 1.2)
    tail = bezier([(29, WATER_Y + 1), (24, 94), (10, 92), (10, 82), (18, 80)], 24)
    body_tube(c, tail, 6.5, 2.6, SERPENT_BACK, clip=above)
    for a, l in ((-2.2, 10), (-1.5, 13)):
        tip = (11 + math.cos(a) * l, 82 + math.sin(a) * l)
        c.add(c.poly([(12, 84), tip, (15, 78)], 1.5), FIN, lo=-0.4, hi=0.9)
        c.add(c.cap(12, 83, tip[0], tip[1], 1.1, 0.5), SPINE, cast=False)
    foam_collar(c, 101, WATER_Y - 1, 19, 1)
    foam_collar(c, 27, WATER_Y - 1, 8, 2)
    # The neck rising out of the whirlpool.
    if open_:
        neck = bezier([(64, WATER_Y + 2), (66, 84), (92, 76), (88, 52), (68, 44)], 40)
        head = (66, 44)
        ang = math.radians(162)
        crest_root = (72, 40)
        crest_angles = [math.radians(a) for a in (-80, -55, -30, -8, 14)]
        crest_lengths = [12, 15, 16, 14, 10]
    else:
        neck = bezier([(64, WATER_Y + 2), (60, 84), (86, 72), (88, 48), (74, 34)], 40)
        head = (73, 34)
        ang = math.radians(-128)
        crest_root = (80, 34)
        crest_angles = [math.radians(a) for a in (-75, -50, -25, 0, 25, 50)]
        crest_lengths = [21, 26, 28, 26, 22, 16]
    # The dorsal fin along the back of the neck.
    for i in range(10, 34, 4):
        x0, y0 = neck[i]
        x1, y1 = neck[i + 2]
        d = math.hypot(x1 - x0, y1 - y0) or 1
        bx, by = (y1 - y0) / d, -(x1 - x0) / d   # to the right of travel: the back
        if bx < 0:
            bx, by = -bx, -by
        r = 12.5 - 4.5 * i / 40
        l = 8 + (6 if not open_ else 3) * math.sin(math.pi * i / 40)
        a = math.atan2(by, bx)
        fin_fan(c, (x0 + bx * r * 0.6, y0 + by * r * 0.6), [a - 0.35, a + 0.05],
                [l, l * 0.8], 1.1)
    body_tube(c, neck, 13.0, 8.5, SERPENT, clip=above, belly_side=1)
    # Teal markings along the back of the neck.
    for i in range(6, 36, 5):
        x0, y0 = neck[i]
        x1, y1 = neck[i + 1]
        d = math.hypot(x1 - x0, y1 - y0) or 1
        bx, by = (y1 - y0) / d, -(x1 - x0) / d
        if bx < 0:
            bx, by = -bx, -by
        r = 13.0 - 4.5 * i / 40
        mx, my = x0 + bx * r * 0.45, y0 + by * r * 0.45
        if my < WATER_Y - 2:
            c.add(c.ell(mx, my, 2.2, 1.6), Mat([JUNGLE[1], JUNGLE[2], SHALLOW[0]], JUNGLE[0]),
                  line=False, cast=False, lo=-0.3, hi=1.0)
    foam_collar(c, 64, WATER_Y - 1, 15, 3)
    # The crest of fins behind the head: flared wide when guarded.
    fin_fan(c, crest_root, crest_angles, crest_lengths, 1.6)
    eye = wyrm_head(c, head[0], head[1], ang, 0.72 if open_ else 0.0, open_)
    # The near cheek frill.
    ca, sa = math.cos(ang), math.sin(ang)
    frill_root = (head[0] - ca * 2 - sa * 4, head[1] - sa * 2 + ca * 4)
    base_a = ang + math.pi
    fin_fan(c, frill_root, [base_a - 0.9, base_a - 0.45, base_a],
            [10, 12, 9] if not open_ else [8, 10, 7], 1.2)
    c.outline()
    # Spray and sparkles in the air.
    for x, y in ((30, 100), (98, 100), (46, 92), (82, 96), (20, 70), (110, 66)):
        if not c.on(x, y):
            c.px(x, y, SEA[5])
            if not c.on(x, y + 1):
                c.px(x, y + 1, SEA[4])
    if open_:
        for x, y in ((eye[0] - 10, eye[1] - 8), (eye[0] + 9, eye[1] - 10)):
            if not c.on(x, y):
                star(c, x, y, YELLOW[0], YELLOW[1])
    return c.image(), eye


def make_thalassor():
    frames = [wyrm_frame(i) for i in range(2)]
    return sheet([f[0] for f in frames]), {"open eye (middle) in frame 1": frames[1][1]}


# --- Palette check and output -----------------------------------------------


def palette_colours():
    colours = set()
    with open(PALETTE_FILE, encoding="utf-8") as f:
        for line in f:
            parts = line.split()
            if len(parts) >= 3 and all(p.isdigit() for p in parts[:3]):
                colours.add(tuple(int(p) for p in parts[:3]))
    return colours


def check_palette(name, img):
    allowed = palette_colours()
    a = np.array(img)
    alpha = a[..., 3]
    assert set(np.unique(alpha)) <= {0, 255}, name + ": half-transparent pixels"
    used = {tuple(int(v) for v in p) for p in a[alpha == 255][:, :3]}
    bad = used - allowed
    assert not bad, "%s: colours not in the palette: %s" % (name, sorted(bad)[:8])


def preview(sheets, path):
    """Every sheet 3 times bigger on mid grey, frames apart."""
    scale, gap = 3, 8
    rows = []
    for _, img, fw in sheets:
        n = img.width // fw
        row = Image.new("RGBA", (n * (fw * scale + gap), img.height * scale), (128, 128, 128, 255))
        for i in range(n):
            f = img.crop((i * fw, 0, (i + 1) * fw, img.height))
            box = Image.new("RGBA", (fw * scale, img.height * scale), (118, 118, 118, 255))
            box.alpha_composite(f.resize((fw * scale, img.height * scale), Image.NEAREST))
            row.paste(box, (i * (fw * scale + gap), 0))
        rows.append(row)
    w = max(r.width for r in rows) + gap * 2
    h = sum(r.height + gap * 2 for r in rows) + gap
    out = Image.new("RGBA", (w, h), (128, 128, 128, 255))
    y = gap * 2
    for r in rows:
        out.paste(r, (gap, y))
        y += r.height + gap * 2
    out.save(path)


def main():
    sheets, points = [], []
    for name, make, fw in (("thornmaw.png", make_thornmaw, TW),
                           ("king_pincer.png", make_king_pincer, PW),
                           ("cinderhulk.png", make_cinderhulk, HW),
                           ("captain_vex.png", make_captain_vex, VW),
                           ("thalassor.png", make_thalassor, TW2)):
        img, marks = make()
        sheets.append((name, img, fw))
        points += [(name, label, xy) for label, xy in marks.items()]
    for name, img, _ in sheets:
        check_palette(name, img)
    os.makedirs(OUT, exist_ok=True)
    for name, img, _ in sheets:
        img.save(os.path.join(OUT, name))
        print("Wrote assets/sprites/bosses/" + name)
    # Where the attacks and the weak spot are, in pixels inside their frame
    # (x from the frame's left edge, y from its top), for hit boxes.
    for name, label, (x, y) in points:
        print("  %s: %s at (%d, %d)" % (name, label, round(x), round(y)))
    if len(sys.argv) > 1:
        preview(sheets, sys.argv[1])
        print("Wrote the preview " + sys.argv[1])


if __name__ == "__main__":
    main()
