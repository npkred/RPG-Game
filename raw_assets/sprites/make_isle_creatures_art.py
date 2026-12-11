"""Draws six creatures of the Starfall Isles: the shellback, the cinder bat,
the ember slime, the Storm Corsair deckhand and gunner, and the shade panther.

Run from the project folder:  python3 raw_assets/sprites/make_isle_creatures_art.py
Needs Pillow. Writes into assets/sprites/enemies/ (overwriting the old
pictures). Every sheet is one row of frames, left to right, on a clear
background. Unless said otherwise a creature faces left (the game mirrors it
to face right) with its feet at the bottom middle of each frame:

  shellback.png        2 frames of 58 x 64: a two-step walk. A big upright
                       sea turtle with a spiky shell (the game draws its
                       shield arc, so no shield is drawn here).
  cinder_bat.png       4 frames of 58 x 40: the wings up, half down, down,
                       half up (a flapping cycle). Body in the middle.
  ember_slime.png      4 frames of 48 x 40: resting, stretching up, leaning
                       forward, squashed (a creeping cycle). Base at the
                       bottom middle.
  corsair.png          2 frames of 58 x 64: a two-step walk. A deckhand with
                       a cutlass and a round wooden buckler (the game draws
                       its shield arc).
  corsair_gunner.png   5 frames of 48 x 64: frames 0-3 an idle sway (coat
                       tail and feather moving), frame 4 firing a blunderbuss
                       to the left with a muzzle flash.
  shade_panther.png    4 frames of 56 x 36: walking step 1, walking step 2,
                       crouched (about to pounce), pouncing. The game draws
                       its eyes again over the night; the near eye of each
                       frame is in PANTHER_EYES below (the far eye is 3 px
                       right and 1 px up from it). Keep them in step if the
                       head moves.

Add --preview <file.png> to also save every sheet enlarged 4 times on grey.

Only colours of raw_assets/palette/starfall_palette.gpl are used (checked at
the end), so the pictures need no palette pass afterwards.

How the shading works: every body part is a filled shape (a mask) with a
ramp of palette colours from dark to light. Light comes from the top left:
how close a pixel is to the part's top-left or bottom-right edge picks its
shade. A part laid over another gets a thin line in its own darkest colour
where it meets it, and casts a small shadow down and right. A dark outline
goes round everything; then the small details (eyes, claws, glows, sparks)
are drawn by hand on top.
"""

import argparse
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import (  # noqa: E402
    BASALT,
    CORAL,
    GREY,
    INK,
    JUNGLE,
    ORANGE,
    PURPLE,
    RED,
    SAND,
    SEA,
    SHALLOW,
    WOOD,
    YELLOW,
)
from PIL import Image, ImageDraw  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT_DIR = os.path.join(PROJECT, "assets", "sprites", "enemies")
PALETTE_FILE = os.path.join(PROJECT, "raw_assets", "palette", "starfall_palette.gpl")
CLEAR = (0, 0, 0, 0)
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
# How light a point must be (from -1.3, facing away from the light, to 1.3,
# facing it) for each step down from the lightest colour of a ramp.
LEVELS = (0.42, -0.12, -0.55, -0.85)


# --- Helpers -----------------------------------------------------------------


def level(value, n):
    """The ramp index (of n colours) for a lightness value."""
    return max(0, n - 1 - sum(1 for t in LEVELS if value <= t))


def dome(cx, cy, rx, ry, light=(-0.55, -0.8)):
    """Lightness of a round bulge (an oval seen from above) lit from the top
    left, for Frame.part's lum."""
    def lum(x, y):
        nx = (x + 0.5 - cx) / rx
        ny = (y + 0.5 - cy) / ry
        nz = math.sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
        return ((nx * light[0] + ny * light[1]) * 0.75 + nz * 0.45) * 1.5 - 0.35

    return lum


def luma(colour):
    r, g, b = colour[:3]
    return 0.3 * r + 0.59 * g + 0.11 * b


class Frame:
    """One frame: parts are shaded and laid on in order, back to front."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), CLEAR)
        self.px = self.img.load()
        # The ramp of the part each pixel shows (for shadows and outlines).
        self.ramp_at = [[None] * w for _ in range(h)]

    def mask(self):
        m = Image.new("L", (self.w, self.h), 0)
        return m, ImageDraw.Draw(m)

    def inside(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h

    def opaque(self, x, y):
        return self.inside(x, y) and self.px[x, y][3] > 0

    def get(self, x, y):
        return self.px[x, y] if self.inside(x, y) else CLEAR

    def put(self, x, y, colour, ramp=None):
        x, y = int(x), int(y)
        if self.inside(x, y):
            self.px[x, y] = colour
            self.ramp_at[y][x] = ramp

    def put_on(self, x, y, colour):
        """Like put, but only over something already drawn."""
        if self.opaque(x, y):
            self.put(x, y, colour, self.ramp_at[int(y)][int(x)])

    def shift(self, x, y, steps):
        """Moves a pixel up (lighter) or down (darker) its part's ramp."""
        if not self.opaque(x, y):
            return
        ramp = self.ramp_at[y][x]
        colour = self.px[x, y]
        if ramp and colour in ramp:
            i = max(0, min(len(ramp) - 1, ramp.index(colour) + steps))
            self.px[x, y] = ramp[i]

    def part(self, mask, ramp, line=True, cast=True, bias=0.0, reach=7, flat=None, lum=None):
        """Lays a part on: mask is an "L" image (white = inside), ramp its
        colours from darkest to lightest. line draws its darkest colour where
        it covers parts below, cast darkens them a little down and right,
        bias makes it lighter (or darker if below 0), reach is how far from
        its edge the shading looks. flat gives every pixel one ramp index
        instead of shading it; lum(x, y) replaces the edge shading (for round
        things, see dome). Returns the part's pixels."""
        m = mask.load()
        w, h = self.w, self.h

        def filled(x, y):
            return 0 <= x < w and 0 <= y < h and m[x, y] > 127

        def run(x, y, dx, dy):
            for k in range(1, reach + 1):
                if not filled(x + dx * k, y + dy * k):
                    return k
            return reach + 1

        pts = [(x, y) for y in range(h) for x in range(w) if m[x, y] > 127]
        new = {}
        for x, y in pts:
            if flat is not None:
                new[(x, y)] = ramp[flat]
                continue
            if lum is not None:
                value = lum(x, y) + bias
            else:
                dl, dr = run(x, y, -1, 0), run(x, y, 1, 0)
                du, dd = run(x, y, 0, -1), run(x, y, 0, 1)
                # Near the top-left edges: lit; near the bottom-right: shaded.
                value = 0.55 * (dr - dl) / (dr + dl) + 0.8 * (dd - du) / (dd + du) + bias
            new[(x, y)] = ramp[level(value, len(ramp))]
        ring = set()
        for x, y in pts:
            for dx, dy in N4:
                q = (x + dx, y + dy)
                if q not in new and self.opaque(*q):
                    ring.add(q)
        if cast:
            shade = set()
            for x, y in pts:
                for q in ((x + 1, y + 2), (x + 1, y + 1), (x, y + 2)):
                    if q not in new and q not in ring and self.opaque(*q):
                        shade.add(q)
            for q in shade:
                self.shift(q[0], q[1], -1)
        if line:
            for q in ring:
                self.put(q[0], q[1], ramp[0], ramp)
        for (x, y), colour in new.items():
            self.put(x, y, colour, ramp)
        return set(new)

    def outline(self, colour=INK[0], selective=False):
        """A dark ring round everything drawn. With selective, a part whose
        darkest colour is dark enough is ringed in that colour instead."""
        src = [[self.px[x, y][3] > 0 for x in range(self.w)] for y in range(self.h)]
        for y in range(self.h):
            for x in range(self.w):
                if src[y][x]:
                    continue
                for dx, dy in N4:
                    nx, ny = x + dx, y + dy
                    if self.inside(nx, ny) and src[ny][nx]:
                        c = colour
                        ramp = self.ramp_at[ny][nx]
                        if selective and ramp and luma(ramp[0]) < 80:
                            c = ramp[0]
                        self.px[x, y] = c
                        break


def limb(draw, points, width):
    """A limb through points: a thick line with round joints."""
    for a, b in zip(points, points[1:]):
        draw.line([a, b], fill=255, width=width)
    r = (width - 1) / 2
    for x, y in points:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=255)


def tapered(draw, a, b, wa, wb):
    """A limb from a (width wa) to b (width wb)."""
    ax, ay = a
    bx, by = b
    length = math.hypot(bx - ax, by - ay) or 1.0
    nx, ny = -(by - ay) / length, (bx - ax) / length
    pa, pb = wa / 2, wb / 2
    draw.polygon([(ax + nx * pa, ay + ny * pa), (bx + nx * pb, by + ny * pb),
                  (bx - nx * pb, by - ny * pb), (ax - nx * pa, ay - ny * pa)], fill=255)
    draw.ellipse([ax - pa + 0.5, ay - pa + 0.5, ax + pa - 0.5, ay + pa - 0.5], fill=255)
    draw.ellipse([bx - pb + 0.5, by - pb + 0.5, bx + pb - 0.5, by + pb - 0.5], fill=255)


def ell(draw, cx, cy, rx, ry):
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=255)


def line_px(x0, y0, x1, y1):
    """The pixels of a straight line."""
    x0, y0, x1, y1 = round(x0), round(y0), round(x1), round(y1)
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    return [(round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps))
            for i in range(steps + 1)]


def curve_px(points, n=24):
    """Pixels along a smooth curve through the control points (Bezier)."""
    out = []
    for i in range(n + 1):
        t = i / n
        pts = list(points)
        while len(pts) > 1:
            pts = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                   for a, b in zip(pts, pts[1:])]
        p = (round(pts[0][0]), round(pts[0][1]))
        if not out or out[-1] != p:
            out.append(p)
    return out


def mirror(img):
    return img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), CLEAR)
    for i, frame in enumerate(frames):
        out.paste(frame, (i * w, 0))
    return out


# --- Shellback -----------------------------------------------------------------

TEAL = [JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0], SHALLOW[1]]
TEAL_FAR = [JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0]]
SHELL = [WOOD[2], SAND[0], SAND[1], SAND[2], SAND[3]]
PLATE = [WOOD[0], WOOD[1], WOOD[2], ORANGE[0], ORANGE[1], ORANGE[2]]
SPIKE = [SAND[0], SAND[2], SAND[3], SAND[4]]
BELLY = [SAND[0], SAND[1], SAND[2], SAND[3], SAND[4]]
BEAK = [WOOD[1], SAND[0], SAND[1], SAND[2]]
CLAW = [GREY[0], GREY[2], GREY[4]]


def shell_plates(f, cx, cy, rx, ry, pixels):
    """Darker plates on the domed shell, split by thin dark seams, each with
    a light bevel on its top-left edge, inside a band of small rim plates."""
    lum = dome(cx, cy, rx, ry)
    seeds = [(cx - 3, cy - 10), (cx + 6, cy - 5), (cx - 5, cy + 1), (cx + 5, cy + 6),
             (cx - 1, cy + 12), (cx - 10, cy - 3)]
    seam = set()
    band = set()
    spokes = [math.radians(a) for a in range(-8, 352, 32)]
    for x, y in pixels:
        r = math.hypot((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
        if r > 0.86:
            # Seams across the band, each a line out from the middle.
            near = min(abs((x + 0.5 - cx) * math.sin(t) - (y + 0.5 - cy) * math.cos(t))
                       for t in spokes
                       if (x + 0.5 - cx) * math.cos(t) + (y + 0.5 - cy) * math.sin(t) > 0)
            (seam if near < 0.6 else band).add((x, y))
        elif r > 0.79:
            seam.add((x, y))
        else:
            d = sorted((math.hypot(x + 0.5 - sx, y + 0.5 - sy), i)
                       for i, (sx, sy) in enumerate(seeds))
            if d[1][0] - d[0][0] < 1.0:
                seam.add((x, y))
    for x, y in pixels:
        value = lum(x, y)
        if (x, y) in seam:
            f.put(x, y, WOOD[1] if value > -0.6 else WOOD[0], PLATE)
        elif (x, y) in band:
            f.put(x, y, SHELL[level(value + 0.15, len(SHELL))], SHELL)
        else:
            colour = PLATE[level(value * 0.8 + 0.1, len(PLATE) - 1)]
            if any(q in seam for q in ((x - 1, y), (x, y - 1))):
                colour = SHELL[level(value + 0.6, len(SHELL))]
            f.put(x, y, colour, PLATE)


def spike_mask(f, cx, cy, rx, ry, angles, length):
    m, d = f.mask()
    for a in angles:
        t = math.radians(a)
        bx, by = cx + rx * math.cos(t), cy + ry * math.sin(t)
        nx, ny = math.cos(t) / rx, math.sin(t) / ry
        n = math.hypot(nx, ny)
        nx, ny = nx / n, ny / n
        tx, ty = -ny, nx
        tip = (bx + nx * length, by + ny * length)
        d.polygon([(bx + tx * 3 - nx * 3, by + ty * 3 - ny * 3), tip,
                   (bx - tx * 3 - nx * 3, by - ty * 3 - ny * 3)], fill=255)
    return m


def stubby_leg(f, hip, foot, ramp):
    """A short thick leg ending in a flat foot with three claws (pointing
    left)."""
    fx, fy = foot
    m, d = f.mask()
    tapered(d, hip, (fx + 1, fy - 4), 9, 7)
    d.ellipse([fx - 5, fy - 4, fx + 4, fy], fill=255)
    f.part(m, ramp)
    m, d = f.mask()
    for x in (fx - 6, fx - 3):
        d.rectangle([x, fy, x + 1, fy], fill=255)
    f.part(m, CLAW, line=False, cast=False, flat=1 if ramp is TEAL_FAR else 2)


def shellback_frame(step):
    f = Frame(58, 64)
    b = step  # the body is one pixel lower on the second step
    ground = 62
    if step == 0:
        near_foot, far_foot = (20, ground), (39, ground)
    else:
        near_foot, far_foot = (33, ground), (26, ground)

    stubby_leg(f, (35, 50 + b), far_foot, TEAL_FAR)
    # The stubby tail, under the back of the shell.
    m, d = f.mask()
    tapered(d, (43, 49 + b), (51, 55 + b), 6, 2)
    f.part(m, TEAL)
    # The body (mostly hidden by the shell and the belly plate).
    m, d = f.mask()
    ell(d, 27, 41 + b, 10, 11)
    f.part(m, TEAL)
    # The spiky domed shell on its back.
    cx, cy, rx, ry = 35, 30 + b, 15, 18
    f.part(spike_mask(f, cx, cy, rx, ry, (-145, -118, -92, -66, -40, -14, 12, 38), 6), SPIKE)
    m, d = f.mask()
    ell(d, cx, cy, rx, ry)
    shell = f.part(m, SHELL, lum=dome(cx, cy, rx, ry))
    shell_plates(f, cx, cy, rx, ry, shell)
    # The pale belly plate, in rows.
    m, d = f.mask()
    ell(d, 20, 42 + b, 6, 9.5)
    belly = f.part(m, BELLY, bias=0.15)
    for x, y in belly:
        if (y - b) in (36, 41, 46) and f.get(x, y) in BELLY[2:]:
            f.put(x, y, SAND[1], BELLY)
    # The near leg, in front.
    stubby_leg(f, (25, 51 + b), near_foot, TEAL)
    # Neck and head, poking out under the front of the shell.
    m, d = f.mask()
    tapered(d, (25, 34 + b), (15, 29 + b), 10, 9)
    f.part(m, TEAL)
    m, d = f.mask()
    ell(d, 13, 27 + b, 7, 6)
    ell(d, 8, 29 + b, 4.5, 3.5)
    f.part(m, TEAL, bias=0.1)
    # The horny beak, hooked down at the front.
    m, d = f.mask()
    d.polygon([(3, 29 + b), (7, 28 + b), (10, 31 + b), (9, 34 + b), (5, 34 + b), (3, 31 + b)],
              fill=255)
    f.part(m, BEAK, cast=False)
    # The stubby near arm hanging at its side, claws forward.
    m, d = f.mask()
    tapered(d, (28, 37 + b), (25, 45 + b), 7, 6)
    ell(d, 23, 46 + b, 3, 2.5)
    f.part(m, TEAL)
    f.outline()
    for x, y in ((19, 47), (20, 49)):
        f.put(x, y + b, GREY[3])
        f.put(x + 1, y + b, GREY[1])
    # Scaly spots on the head, neck, arm and legs.
    for x, y in ((15, 23), (18, 25), (17, 29), (21, 31), (23, 28), (28, 40), (26, 43)):
        if f.get(x, y + b) in TEAL[2:]:
            f.put(x, y + b, JUNGLE[1], TEAL)
    # The grumpy face: a heavy brow sloping down to the beak, a half-shut
    # eye under it glaring forward, and a mouth turned down.
    for x, y in ((9, 24), (10, 24), (11, 24), (12, 23), (13, 23)):
        f.put(x, y + b, SHALLOW[1])
    for x, y in ((7, 26), (8, 26), (9, 25), (10, 25), (11, 25), (12, 24), (13, 24), (9, 26),
                 (12, 26)):
        f.put(x, y + b, JUNGLE[0])
    for x, y, colour in ((10, 26, GREY[4]), (11, 26, GREY[3]), (9, 27, INK[0]), (10, 27, INK[0]),
                         (11, 27, GREY[2]), (9, 28, JUNGLE[1]), (10, 28, JUNGLE[1]),
                         (11, 28, JUNGLE[1])):
        f.put(x, y + b, colour)
    for x, y in ((9, 32), (10, 31), (11, 31), (12, 32), (13, 33)):
        f.put(x, y + b, JUNGLE[0])
    f.put(4, 30 + b, SAND[3])
    f.put(5, 29 + b, SAND[3])
    return f.img


def make_shellback():
    return sheet([shellback_frame(0), shellback_frame(1)])


# --- Cinder bat ---------------------------------------------------------------

BAT_FUR = [INK[0], BASALT[0], PURPLE[0], BASALT[1], BASALT[2]]
BAT_WING = [INK[0], BASALT[0], BASALT[1], BASALT[2]]
BAT_POSES = {
    # The left wing: wrist, then the three finger tips (outer to inner).
    0: ((14, 4), (2, 1), (3, 13), (14, 21)),
    1: ((11, 14), (2, 11), (4, 22), (14, 27)),
    2: ((14, 22), (4, 33), (10, 37), (19, 33)),
    3: ((12, 10), (2, 5), (3, 18), (14, 25)),
}
# The whole bat bobs: lowest with the wings up, highest with them down.
BAT_BOB = (2, 1, 0, 1)


def bat_wing(step, dy):
    """The left wing: its outline (shoulder, wrist, the tips with ragged
    scallops between them, hip), its bones and its trailing edge."""
    wrist, t1, t2, t3 = [(x, y + dy) for x, y in BAT_POSES[step]]
    shoulder, hip = (24, 18 + dy), (25, 26 + dy)

    def pull(a, b, k):
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        return (mx + (wrist[0] + 5 - mx) * k, my + (wrist[1] + 5 - my) * k)

    trailing = [t1, pull(t1, t2, 0.4), t2, pull(t2, t3, 0.4), t3, pull(t3, hip, 0.3), hip]
    return [shoulder, wrist] + trailing, (wrist, t1, t2, t3, shoulder), trailing


def bat_frame(step):
    w, h = 58, 40
    f = Frame(w, h)
    dy = BAT_BOB[step]
    outline, (wrist, t1, t2, t3, shoulder), trailing = bat_wing(step, dy)
    m, d = f.mask()
    d.polygon(outline, fill=255)
    f.part(mirror(m), BAT_WING)
    f.part(m, BAT_WING)
    # Ember edges along the ragged back of each wing, glowing inwards.
    m, d = f.mask()
    d.line(trailing, fill=255, width=3)
    edge = m.load()
    src = f.img.copy().load()
    for y in range(h):
        for x in range(w // 2):
            if src[x, y][3] == 0 or edge[x, y] < 128:
                continue
            outer = any(not (0 <= x + dx < w and 0 <= y + ddy < h) or src[x + dx, y + ddy][3] == 0
                        for dx, ddy in N4)
            if outer:
                colour = YELLOW[0]
            elif src[x, y] in BAT_WING[1:]:
                colour = RED[1]
            else:
                continue
            f.put(x, y, colour, BAT_WING)
            f.put(w - 1 - x, y, colour, BAT_WING)
    # The glowing veins: the fingers from the wrist (hot near it), small
    # branches between them, and the arm.
    veins = []
    for tip in (t1, t2, t3):
        pts = line_px(wrist[0], wrist[1], tip[0], tip[1])
        for i, p in enumerate(pts):
            veins.append((p, ORANGE[1] if i < len(pts) // 3 else ORANGE[0]))
    for a, c in ((t1, t2), (t2, t3)):
        mx, my = (a[0] + c[0]) / 2, (a[1] + c[1]) / 2
        vx, vy = (mx + wrist[0]) / 2, (my + wrist[1]) / 2
        veins += [(p, RED[1]) for p in line_px(vx, vy, (vx + a[0]) / 2, (vy + a[1]) / 2)]
    for flip in (False, True):
        for (x, y), colour in veins:
            x = w - 1 - x if flip else x
            if f.get(x, y) in BAT_WING:
                f.put(x, y, colour, BAT_WING)
        for k in (0, 1):
            for x, y in line_px(shoulder[0], shoulder[1] + k, wrist[0], wrist[1] + k):
                x = w - 1 - x if flip else x
                if f.get(x, y) in BAT_WING or f.get(x, y) in (ORANGE[0], ORANGE[1]):
                    f.put(x, y, BAT_FUR[2 + k], BAT_FUR)
        x = w - 1 - wrist[0] if flip else wrist[0]
        f.put(x, wrist[1], ORANGE[2])
    # Little clawed feet.
    m, d = f.mask()
    for x in (25, 32):
        d.rectangle([x, 31 + dy, x, 33 + dy], fill=255)
    f.part(m, BAT_FUR, line=False, cast=False, flat=1)
    # The body, with a paler chest and a glowing crack.
    m, d = f.mask()
    d.ellipse([22, 15 + dy, 35, 32 + dy], fill=255)
    f.part(m, BAT_FUR)
    m, d = f.mask()
    d.ellipse([25, 19 + dy, 32, 30 + dy], fill=255)
    chest = f.part(m, BAT_FUR, line=False, cast=False, bias=0.35)
    for x, y in chest:  # fur tufts at the bottom of the chest
        if y == 29 + dy and x % 2 == 0:
            f.put(x, y, BAT_FUR[2], BAT_FUR)
    for x, y, colour in ((28, 21, RED[1]), (28, 22, ORANGE[0]), (29, 23, ORANGE[1]),
                         (29, 24, YELLOW[0]), (28, 25, ORANGE[1]), (28, 26, ORANGE[0]),
                         (29, 27, RED[1]), (30, 24, RED[1])):
        f.put(x, y + dy, colour)
    # Ears: tall points glowing inside.
    m, d = f.mask()
    d.polygon([(22, 11 + dy), (21, 1 + dy), (27, 8 + dy)], fill=255)
    d.polygon([(35, 11 + dy), (36, 1 + dy), (30, 8 + dy)], fill=255)
    f.part(m, BAT_FUR)
    for x, y in ((22, 4), (22, 5), (23, 6), (23, 7)):
        f.put(x, y + dy, ORANGE[0])
        f.put(w - 1 - x, y + dy, ORANGE[0])
    f.put(22, 5 + dy, RED[2])
    f.put(w - 1 - 22, 5 + dy, RED[2])
    # The head.
    m, d = f.mask()
    d.ellipse([22, 6 + dy, 35, 18 + dy], fill=255)
    f.part(m, BAT_FUR)
    f.outline()
    # Bright slanted eyes, a snout and a small mouth with fangs.
    for x, y in ((24, 10), (25, 11), (26, 11), (25, 10)):
        f.put(x, y + dy, YELLOW[0])
        f.put(w - 1 - x, y + dy, YELLOW[0])
    f.put(25, 10 + dy, YELLOW[1])
    f.put(w - 1 - 25, 10 + dy, YELLOW[1])
    f.put(26, 12 + dy, ORANGE[1])
    f.put(w - 1 - 26, 12 + dy, ORANGE[1])
    for x in (24, 25, 26):
        f.put(x, 9 + dy, INK[0])
        f.put(w - 1 - x, 9 + dy, INK[0])
    f.put(28, 12 + dy, INK[0])
    f.put(29, 12 + dy, INK[0])
    for x in range(26, 32):
        f.put(x, 14 + dy, INK[0])
    for x in range(27, 31):
        f.put(x, 15 + dy, RED[0])
    for x in (26, 31):
        f.put(x, 15 + dy, GREY[4])
        f.put(x, 16 + dy, GREY[3])
    # A few embers drifting off the wing tips.
    for i, (x, y) in enumerate(((3, 7), (6, 30), (1, 21), (6, 3))):
        if i == step:
            f.put(x, y, ORANGE[2])
            f.put(w - 1 - x, y + 1, YELLOW[0])
    return f.img


def make_cinder_bat():
    return sheet([bat_frame(i) for i in range(4)])


# --- Ember slime ---------------------------------------------------------------

GOO = [RED[0], RED[1], ORANGE[0], ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]]
CRUST = [INK[0], BASALT[0], BASALT[1], BASALT[2]]
# Width, height and lean (how far the top leans to the left) of each frame:
# resting, stretching up, leaning forward, squashed.
SLIME_POSES = ((30, 20, 0), (24, 26, 2), (33, 18, 6), (38, 14, 1))
# The crust patches, in the blob's own measure (u across, -1 left to 1
# right; v up, 0 base to 1 top), so they squash and stretch with it: middle
# u, v and half sizes.
CRUST_PATCHES = ((0.15, 0.88, 0.5, 0.18), (0.74, 0.55, 0.28, 0.22), (0.36, 0.25, 0.24, 0.13),
                 (-0.82, 0.22, 0.2, 0.15), (-0.5, 0.86, 0.2, 0.12))
SPARKS = ((-6, 0), (4, 5), (12, 2), (-12, 7))


def slime_frame(step):
    w, h = 48, 40
    f = Frame(w, h)
    bw, bh, lean = SLIME_POSES[step]
    base = 38
    cx = 24

    def shape(y):
        """The blob's middle, half width and height (0 to 1) at row y."""
        v = (base + 0.5 - y) / bh
        if v > 1 or v < 0:
            return None
        half = bw / 2 * max(0.0, 1 - v ** 2.2) ** 0.5
        if v < 0.1:
            half += 1  # it spreads a little where it sits
        return cx - lean * v, half, v

    def uv(x, y):
        mid, half, v = shape(y)
        return (x + 0.5 - mid) / max(half, 1.0), v

    def at(u, v):
        y = round(base - v * bh)
        mid, half, _ = shape(y)
        return round(mid + u * half - 0.5), y

    m, d = f.mask()
    for y in range(h):
        s = shape(y)
        if s is None:
            continue
        mid, half, _ = s
        for x in range(w):
            if abs(x + 0.5 - mid) <= half:
                m.putpixel((x, y), 255)
    # Molten goo, lit like a wet dome: hot yellow at the top left, deep
    # orange and red low down at the back.
    glow = dome(cx - lean * 0.5, base - bh * 0.42, bw / 2 + 1, bh * 0.75)
    goo = f.part(m, GOO, line=False, cast=False, lum=lambda x, y: glow(x, y) - 0.9)
    for x, y in goo:
        if (x, y + 1) not in goo:
            f.put(x, y, GOO[1], GOO)
    # Dark crust patches floating on it, craggy at the edges.
    patches = []
    for pu, pv, ru, rv in CRUST_PATCHES:
        m, d = f.mask()
        count = 0
        for x, y in goo:
            u, v = uv(x, y)
            rough = 0.15 * math.sin(9 * u + 13 * v) + 0.08 * math.sin(23 * u - 17 * v)
            if ((u - pu) / ru) ** 2 + ((v - pv) / rv) ** 2 < 1 + rough and (x, y + 1) in goo:
                m.putpixel((x, y), 255)
                count += 1
        if count:
            patches.append(f.part(m, CRUST, line=False, cast=False, reach=4))
    crust = set().union(*patches)
    # The goo glows brightest right next to the crust, and a thin crack of
    # light runs through the bigger patches.
    for x, y in goo:
        if (x, y) in crust:
            continue
        if any((x + dx, y + dy) in crust for dx, dy in N4):
            f.put(x, y, YELLOW[0], GOO)
    for pts in patches:
        if len(pts) < 30:
            continue
        xs = sorted(pts)
        x0, y0 = xs[len(xs) // 3]
        for x, y in ((x0, y0), (x0 + 1, y0), (x0 + 2, y0 + 1), (x0 + 3, y0 + 1)):
            if (x, y) in pts and (x, y - 1) in pts and (x, y + 1) in pts:
                f.put(x, y, ORANGE[1], CRUST)
    f.outline(selective=True)
    # A wet shine on the goo at the top left, and hot bubbles.
    for x, y in goo:
        if (x, y) not in crust and glow(x, y) > 0.98:
            f.put(x, y, YELLOW[1], GOO)
    for u, v in ((-0.35, 0.14), (0.4, 0.2), (0.72, 0.08)):
        x, y = at(u, v)
        if (x, y) in goo and (x, y) not in crust:
            f.put(x, y, GREY[4])
    # Little bright eyes in dark sockets, and a small smile.
    ex, ey = at(-0.5, 0.55)
    for x0, y0 in ((ex, ey), (ex + 6, ey - 1)):
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (-1, 1), (1, 1), (0, 2)):
            f.put(x0 + dx, y0 + dy, CRUST[1])
        f.put(x0, y0, GREY[4])
        f.put(x0, y0 + 1, YELLOW[0])
    for dx, dy in ((2, 4), (3, 5), (4, 5), (5, 4)):
        f.put(ex + dx, ey + dy, RED[0])
    # Sparks rising off the top, higher in each frame.
    top = base - bh
    for i, (sx, sy) in enumerate(SPARKS):
        y = top - 2 - ((sy + step * 3) % 12)
        x = cx - lean + sx + (1 if (step + i) % 2 else 0)
        if 0 <= y < h - 1:
            f.put(x, y, YELLOW[1] if i % 2 else ORANGE[2])
            if y + 1 < top:
                f.put(x, y + 1, ORANGE[0])
    return f.img


def make_ember_slime():
    return sheet([slime_frame(i) for i in range(4)])


# --- People (Storm Corsairs) ---------------------------------------------------

SKIN = [SAND[0], SAND[1], SAND[2], SAND[3]]
SKIN_FAR = [SAND[0], SAND[1], SAND[2]]
NAVY = [INK[0], INK[1], INK[2], GREY[0], GREY[1]]
NAVY_FAR = [INK[0], INK[1], INK[2], GREY[0]]
SHIRT = [GREY[0], GREY[1], GREY[3], GREY[4]]
SASH = [RED[0], RED[1], RED[2], RED[3]]
TROUSERS = [WOOD[0], WOOD[1], WOOD[2], WOOD[3]]
TROUSERS_FAR = [WOOD[0], WOOD[1], WOOD[2]]
BOOT = [INK[0], BASALT[0], BASALT[1], BASALT[2]]
BOOT_FAR = [INK[0], BASALT[0], BASALT[1]]
HAIR = [INK[0], WOOD[0], WOOD[1]]
STEEL = [GREY[0], GREY[1], GREY[2], GREY[3], GREY[4]]
IRON = [INK[1], GREY[0], GREY[1], GREY[2]]
GOLD = [WOOD[1], ORANGE[0], ORANGE[2], YELLOW[0]]
PLANKS = [WOOD[0], WOOD[1], WOOD[2], WOOD[3]]
COAT = [INK[1], PURPLE[0], PURPLE[1], PURPLE[2], PURPLE[3]]
COAT_FAR = [INK[1], PURPLE[0], PURPLE[1], PURPLE[2]]
WAISTCOAT = [RED[0], RED[1], RED[2], RED[3]]
HAT = [INK[0], INK[1], INK[2], GREY[0]]
FEATHER = [CORAL[0], CORAL[1], CORAL[2], GREY[4]]
BEARD = [INK[0], INK[1], WOOD[0], WOOD[1]]
GUNWOOD = [WOOD[0], WOOD[1], WOOD[2], WOOD[3]]


def leg(f, hip, foot, trousers, boot):
    """A leg from the hip to a boot whose toe points left."""
    fx, fy = foot
    knee = ((hip[0] + fx) / 2 - 1, (hip[1] + fy) / 2)
    m, d = f.mask()
    limb(d, [hip, knee, (fx + 1, fy - 5)], 5)
    f.part(m, trousers)
    m, d = f.mask()
    d.rectangle([fx - 1, fy - 7, fx + 3, fy - 2], fill=255)
    d.ellipse([fx - 4, fy - 3, fx + 3, fy], fill=255)
    d.rectangle([fx - 1, fy - 2, fx + 3, fy], fill=255)
    f.part(m, boot)
    # The turned-down top of the boot.
    for x in range(fx - 1, fx + 4):
        f.put_on(x, fy - 7, boot[-1])


def buckler(f, bx, by, rx=5.5, ry=7.5):
    """A round wooden buckler seen a little from the side: planks, an iron
    rim with rivets and an iron boss in the middle."""
    m, d = f.mask()
    ell(d, bx, by, rx, ry)
    pts = f.part(m, PLANKS, lum=dome(bx, by, rx, ry))
    for x, y in pts:
        if x in (bx - 3, bx + 3) and f.get(x, y) != PLANKS[0]:
            f.put(x, y, PLANKS[1] if f.get(x, y) != PLANKS[1] else PLANKS[0], PLANKS)
    m, d = f.mask()
    d.ellipse([bx - rx, by - ry, bx + rx, by + ry], outline=255, width=1)
    f.part(m, IRON, line=False, cast=False, lum=dome(bx, by, rx, ry), bias=0.5)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            f.put(bx + dx, by + dy, GREY[1], STEEL)
    f.put(bx - 1, by - 1, GREY[4])
    f.put(bx, by - 1, GREY[2])
    f.put(bx - 1, by, GREY[2])
    f.put(bx + 1, by + 1, GREY[0])
    for x, y in ((bx, by - 6), (bx - 4, by - 1), (bx + 4, by + 1), (bx, by + 6)):
        f.put(x, y, GREY[2])


def corsair_frame(step):
    f = Frame(58, 64)
    ground = 62
    sway = 1 if step else 0
    if step == 0:
        near_foot, far_foot = (22, ground), (35, ground)
    else:
        near_foot, far_foot = (34, ground), (23, ground)

    # Far leg, then the far arm holding the buckler out in front.
    leg(f, (31, 45), far_foot, TROUSERS_FAR, BOOT_FAR)
    m, d = f.mask()
    limb(d, [(32, 30), (26, 36), (18, 38)], 5)
    f.part(m, NAVY_FAR)
    buckler(f, 13, 38)
    # Near leg.
    leg(f, (27, 45), near_foot, TROUSERS, BOOT)
    # The coat, open at the front, its tail swinging behind.
    m, d = f.mask()
    d.polygon([(23, 26), (33, 26), (36, 30), (35, 41), (38 + sway, 50), (30, 49), (28, 45),
               (27, 45), (21, 49), (22, 41), (21, 30)], fill=255)
    f.part(m, NAVY)
    # The striped shirt showing at the open front.
    m, d = f.mask()
    d.polygon([(21, 28), (27, 26), (27, 39), (22, 39)], fill=255)
    shirt = f.part(m, SHIRT, cast=False, bias=0.2)
    for x, y in shirt:
        if y % 3 == 1 and f.get(x, y) in SHIRT:
            f.put(x, y, SEA[1] if f.get(x, y) in SHIRT[2:] else SEA[0], SHIRT)
    # The coat's front edge, with gold buttons.
    m, d = f.mask()
    d.polygon([(27, 26), (29, 26), (29, 39), (27, 39)], fill=255)
    f.part(m, NAVY, cast=False, bias=0.35)
    for y in (29, 32, 35):
        f.put(28, y, YELLOW[0])
        f.put(28, y + 1, ORANGE[0])
    # The red sash round the waist, knotted at the hip, its ends hanging.
    m, d = f.mask()
    d.polygon([(21, 39), (35, 38), (35, 40.5), (21, 41.5)], fill=255)
    f.part(m, SASH)
    m, d = f.mask()
    d.polygon([(31, 39), (34, 39), (33, 42)], fill=255)
    d.line([(32, 41), (32 + sway, 46)], fill=255, width=2)
    d.line([(33, 41), (35 + sway, 45)], fill=255, width=1)
    f.part(m, SASH, bias=0.2)
    # Head: the neck, the skull, the face looking left.
    m, d = f.mask()
    d.rectangle([26, 23, 30, 27], fill=255)
    f.part(m, SKIN_FAR)
    m, d = f.mask()
    ell(d, 28, 19, 6, 6.2)
    ell(d, 24.5, 21.5, 3.6, 3.6)
    d.polygon([(21, 18.5), (19, 21), (21.5, 21.5)], fill=255)  # the nose
    f.part(m, SKIN, bias=0.45)
    # Dark hair behind the ear, the ear.
    m, d = f.mask()
    d.polygon([(31, 16), (35, 16), (35, 22), (33, 24), (31, 22)], fill=255)
    f.part(m, HAIR)
    m, d = f.mask()
    ell(d, 30.5, 20, 1.2, 1.8)
    f.part(m, SKIN, bias=0.3)
    # The red bandana, knotted at the back, its ends fluttering.
    m, d = f.mask()
    d.chord([21, 11.5, 35, 22.5], 180, 360, fill=255)
    d.polygon([(21, 16), (35, 16), (35, 18.5), (22, 17.5)], fill=255)
    f.part(m, SASH)
    m, d = f.mask()
    ell(d, 35.5, 17, 1.8, 1.8)
    limb(d, [(36.5, 18), (38.5 + sway, 22)], 2)
    limb(d, [(35.5, 19), (36.5 + sway, 23)], 2)
    f.part(m, SASH)
    for x, y in ((25, 13), (29, 12), (32, 14), (27, 15), (23, 15)):
        f.put_on(x, y, GREY[4])
    # The near arm, holding the cutlass raised a little.
    m, d = f.mask()
    limb(d, [(29, 29), (29, 35), (24, 33)], 4)
    f.part(m, NAVY)
    m, d = f.mask()
    d.polygon([(23, 31), (25.5, 31), (25.5, 35), (23, 35)], fill=255)
    f.part(m, NAVY, cast=False, flat=3)  # the turned-back cuff
    m, d = f.mask()
    ell(d, 21, 33, 1.8, 1.8)
    f.part(m, SKIN, bias=0.3)
    # The curved blade, bright along its edge.
    m, d = f.mask()
    back = curve_px([(20, 30), (17, 25), (14, 20), (12, 15)])
    edge = curve_px([(19, 31), (15, 27), (12, 22), (11, 16)])
    d.polygon(edge + back[::-1], fill=255)
    f.part(m, STEEL, cast=False, flat=2)
    for x, y in edge[1:]:
        f.put(x, y, GREY[4], STEEL)
    for x, y in back[3:-1:3]:
        f.put(x, y, GREY[3], STEEL)
    # The gold cross guard and knuckle bow round the fist.
    m, d = f.mask()
    d.line([(17, 32), (21, 29)], fill=255)
    d.line([(17, 33), (18, 35), (20, 36), (22, 36)], fill=255)
    f.part(m, GOLD, line=False, cast=False, flat=2)
    f.outline()
    f.put(17, 32, YELLOW[0])
    f.put(23, 36, WOOD[1])
    # The face: brow, eye, a grim mouth, stubble, a gold earring.
    f.put(23, 18, WOOD[0])
    f.put(24, 18, WOOD[0])
    f.put(25, 18, WOOD[1])
    f.put(24, 19, INK[0])
    f.put(24, 20, INK[0])
    f.put(25, 19, GREY[4])
    for x, y in ((21, 23), (22, 23), (23, 23)):
        f.put(x, y, WOOD[1])
    for x, y in ((23, 25), (25, 24), (26, 25), (24, 25)):
        f.put_on(x, y, SAND[1])
    f.put(30, 22, YELLOW[0])
    f.put(30, 23, ORANGE[0])
    return f.img


def make_corsair():
    return sheet([corsair_frame(0), corsair_frame(1)])


GUNNER_TAIL = (0, 1, 2, 1)
GUNNER_FEATHER = (0, 1, 2, 1)


def blunderbuss(f, stock, muzzle):
    """The gun from the end of its wooden stock to its flared brass mouth."""
    sx, sy = stock
    mx, my = muzzle
    length = math.hypot(mx - sx, my - sy)
    ux, uy = (mx - sx) / length, (my - sy) / length
    vx, vy = -uy, ux
    # The stock: wide at the butt, thin at the lock, running under the
    # barrel as the fore-end.
    lock = (sx + ux * 8, sy + uy * 8)
    m, d = f.mask()
    d.polygon([(sx + vx * 3, sy + vy * 3), (lock[0] + vx * 1.5, lock[1] + vy * 1.5),
               (lock[0] - vx * 1.5, lock[1] - vy * 1.5), (sx - vx * 2, sy - vy * 2)],
              fill=255)
    limb(d, [lock, (sx + ux * 15 + vx, sy + uy * 15 + vy)], 2)
    f.part(m, GUNWOOD)
    # The iron barrel, and the brass bell at its mouth.
    m, d = f.mask()
    tapered(d, (sx + ux * 8 - vx * 0.5, sy + uy * 8 - vy * 0.5), (mx - ux * 3, my - uy * 3),
            2.8, 2.8)
    f.part(m, IRON, cast=False, bias=0.3)
    m, d = f.mask()
    tapered(d, (mx - ux * 4, my - uy * 4), (mx, my), 2.8, 5.5)
    f.part(m, GOLD, cast=False, bias=0.2)
    f.put_on(round(mx), round(my), WOOD[0])
    # The brass lock plate.
    f.put_on(round(lock[0]), round(lock[1]), ORANGE[2])
    f.put_on(round(lock[0] + ux), round(lock[1] + uy), ORANGE[1])


def plume(f, points, width):
    """A curling feather along the curve: thin at the quill, full in the
    middle, notched along its lower edge."""
    rib = curve_px(points, 30)
    n = len(rib)
    m, d = f.mask()
    for i, (x, y) in enumerate(rib):
        t = i / (n - 1)
        r = 0.5 + width * math.sin(math.pi * min(1.0, 0.15 + t)) ** 0.7
        d.ellipse([x - r + 0.5, y - r + 0.5, x + r - 0.5, y + r - 0.5], fill=255)
    pts = f.part(m, FEATHER)
    for i, (x, y) in enumerate(rib[2:-2]):
        f.put_on(x, y, CORAL[2] if i < n // 2 else CORAL[1])
    for x, y in pts:  # notches between the fronds
        if (x * 2 + y) % 4 == 0 and not f.opaque(x, y + 1) and f.get(x, y) in FEATHER:
            f.put(x, y, CORAL[0], FEATHER)


def gunner_frame(step):
    f = Frame(48, 64)
    firing = step == 4
    tail = 0 if firing else GUNNER_TAIL[step]
    sway = 0 if firing else GUNNER_FEATHER[step]

    # Boots.
    for x0, ramp in ((26, BOOT_FAR), (17, BOOT)):
        m, d = f.mask()
        d.rectangle([x0 + 2, 54, x0 + 6, 60], fill=255)
        d.ellipse([x0 - 1, 58, x0 + 6, 62], fill=255)
        d.rectangle([x0 + 2, 59, x0 + 6, 62], fill=255)
        f.part(m, ramp)
    # The far arm (behind the coat).
    m, d = f.mask()
    if firing:
        limb(d, [(29, 30), (28, 35), (25, 36)], 5)
    else:
        limb(d, [(29, 30), (31, 35), (30, 38)], 5)
    f.part(m, COAT_FAR)
    # The long coat, its tail swaying behind.
    m, d = f.mask()
    d.polygon([(18, 28), (30, 28), (33, 32), (32, 42), (36 + tail, 57), (26, 58), (24, 53),
               (22, 58), (13, 57), (16, 42), (16, 32)], fill=255)
    f.part(m, COAT)
    # The red waistcoat at the open front, with gold buttons.
    m, d = f.mask()
    d.polygon([(17, 30), (21, 29), (21, 46), (17, 46)], fill=255)
    f.part(m, WAISTCOAT, bias=0.2)
    for y in (36, 39, 44):
        f.put(19, y, YELLOW[0])
    # The coat's front edge, trimmed in gold.
    m, d = f.mask()
    d.polygon([(21, 29), (23, 29), (24, 46), (22, 46)], fill=255)
    f.part(m, COAT, cast=False, bias=0.3)
    # The belt and its buckle.
    m, d = f.mask()
    d.rectangle([16, 42, 32, 43], fill=255)
    f.part(m, BOOT, cast=False)
    m, d = f.mask()
    d.rectangle([18, 41, 20, 44], fill=255)
    f.part(m, GOLD, cast=False)
    f.put(19, 42, WOOD[1])
    f.put(19, 43, WOOD[1])
    # Gold trim down the front of the coat's skirt.
    for y in range(47, 57):
        f.put_on(16 - (y - 47) // 4, y, ORANGE[1])
    # Long dark hair at the back, the head, the ear, the beard.
    m, d = f.mask()
    m2, d2 = f.mask()
    ell(d2, 21.5, 21.5, 4.5, 5.5)
    ell(d2, 20, 22, 3.5, 3.8)
    d2.polygon([(18, 19.5), (15.5, 22.5), (18, 23.5)], fill=255)  # the nose
    d.polygon([(22, 16), (30, 16), (31.5, 27), (29, 29), (24, 27), (22, 24)], fill=255)
    f.part(m, BEARD)
    f.part(m2, SKIN, bias=0.45)
    m, d = f.mask()
    ell(d, 25.5, 21.5, 1.2, 1.7)
    f.part(m, SKIN, bias=0.3)
    m, d = f.mask()
    d.polygon([(16.5, 25), (20, 24.5), (23, 24), (26.5, 23), (28.5, 26), (27, 31), (22, 34),
               (18, 31.5), (16, 28)], fill=255)
    beard = f.part(m, BEARD)
    for x, y in sorted(beard):
        if (x * 3 + y * 5) % 7 == 0 and f.get(x, y) in BEARD[1:] and f.get(x, y + 1) in BEARD:
            f.put(x, y, BEARD[3], BEARD)
            f.put(x, y + 1, BEARD[0], BEARD)
    # The feather, curling up and back from the hat band.
    plume(f, [(29, 13), (33, 4), (41, 2), (44, 10 + sway)], 2.3)
    # The hat: a round crown, a broad brim, a gold band.
    m, d = f.mask()
    ell(d, 24.5, 11, 6.5, 5)
    f.part(m, HAT)
    m, d = f.mask()
    d.polygon([(11, 16), (16, 14.5), (24, 14.5), (33, 14), (38, 14.5), (36, 17), (24, 18.5),
               (14, 18)], fill=255)
    f.part(m, HAT, bias=0.15)
    for x in range(19, 31):
        f.put_on(x, 14, ORANGE[2] if x < 25 else ORANGE[1])
    # The gun and the arms holding it.
    if firing:
        blunderbuss(f, (31, 32), (9, 33))
        arm, cuff, hands = [(25, 30), (21, 35), (16, 35)], (15, 33), ((14, 35),)
    else:
        blunderbuss(f, (32, 37), (10, 50))
        arm, cuff, hands = [(26, 30), (28, 36), (26, 41)], None, ((25, 42),)
    m, d = f.mask()
    limb(d, arm, 4)
    f.part(m, COAT)
    m, d = f.mask()
    if cuff:
        d.rectangle([cuff[0] + 1, cuff[1], cuff[0] + 3, cuff[1] + 4], fill=255)
    else:
        d.polygon([(25.5, 38.5), (29, 39.5), (28, 42.5), (25, 41.5)], fill=255)
    f.part(m, COAT, cast=False, flat=4)
    m, d = f.mask()
    for hx, hy in hands:
        ell(d, hx, hy, 1.6, 1.6)
    f.part(m, SKIN, bias=0.3)
    f.outline()
    # The face under the brim: a glinting eye, a bushy brow, the moustache.
    for x in range(17, 27):
        if f.get(x, 19) in SKIN:
            f.put(x, 19, SAND[1], SKIN)
    f.put(19, 20, INK[0])
    f.put(19, 21, INK[0])
    f.put(20, 20, GREY[4])
    for x in (18, 19, 20):
        f.put(x, 19, INK[1])
    for x, y in ((15, 25), (16, 24), (17, 24), (18, 24), (19, 25), (20, 25)):
        f.put(x, y, INK[1])
    f.put(17, 23, SAND[1])
    if firing:
        flash(f, 8, 33)
    return f.img


def flash(f, x, y):
    """A bright star of a muzzle flash, opening to the left of (x, y), with
    a puff of smoke."""
    for px, py in ((x - 1, y - 5), (x - 3, y - 6), (x + 1, y - 6), (x - 2, y - 7)):
        f.put(px, py, GREY[3])
    f.put(x - 2, y - 6, GREY[4])
    f.put(x, y - 7, GREY[2])
    rays = [((-1, 0), 7), ((-1, -1), 4), ((-1, 1), 4), ((0, -1), 3), ((0, 1), 3)]
    for (dx, dy), n in rays:
        for k in range(1, n + 1):
            colour = YELLOW[1] if k <= 2 else YELLOW[0] if k <= 4 else ORANGE[1]
            f.put(x + dx * k, y + dy * k, colour)
    for px, py in ((x - 1, y - 1), (x - 2, y - 1), (x - 1, y + 1), (x - 2, y + 1), (x - 3, y - 1),
                   (x - 3, y + 1), (x - 4, y)):
        f.put(px, py, YELLOW[1])
    f.put(x - 1, y, GREY[4])
    f.put(x - 2, y, GREY[4])
    for px, py in ((x - 5, y - 2), (x - 5, y + 2), (x - 2, y - 3), (x - 2, y + 3)):
        f.put(px, py, ORANGE[2])
    for px, py in ((x - 6, y - 3), (x - 6, y + 3), (x + 1, y - 3), (x + 1, y + 3)):
        f.put(px, py, RED[2])


def make_gunner():
    return sheet([gunner_frame(i) for i in range(5)])


# --- Shade panther -------------------------------------------------------------

CAT = [BASALT[0], INK[1], PURPLE[0], INK[2]]
CAT_FAR = [INK[0], BASALT[0], INK[1]]
EYE = SEA[5]
# Where the near eye is in each frame (from the frame's top left, facing
# left), filled in when the sheet is drawn. The far eye is 3 px right and
# 1 px up from it.
PANTHER_EYES = []


def cat_leg(f, points, ramp, widths=(4, 3, 2.6, 2.4)):
    """A slim leg through the joints, ending in a paw that points left."""
    m, d = f.mask()
    for i, (a, b) in enumerate(zip(points, points[1:])):
        tapered(d, a, b, widths[i], widths[i + 1])
    px, py = points[-1]
    d.ellipse([px - 2.5, py - 1.5, px + 1.5, py + 0.5], fill=255)
    f.part(m, ramp, reach=3)


def cat_body(f, cx, cy, rx, ry, chest, haunch):
    m, d = f.mask()
    ell(d, cx, cy, rx, ry)
    ell(d, chest[0], chest[1], 5.5, ry + 1)
    ell(d, haunch[0], haunch[1], 6, ry + 1.5)
    f.part(m, CAT, reach=5)
    # Faint teal stripes across the back and haunch.
    top = cy - ry
    for i, sx in enumerate((cx - 8, cx - 3, cx + 2, cx + 6, cx + 10)):
        for k, (x, y) in enumerate(line_px(sx, top + 1, sx + 1, top + 4)):
            if f.get(x, y) in CAT:
                f.put(x, y, SHALLOW[0] if k == 0 and i % 2 == 0 else JUNGLE[1], CAT)


def cat_tail(f, points):
    m, d = f.mask()
    for i, (a, b) in enumerate(zip(points, points[1:])):
        tapered(d, a, b, 3 if i < 2 else 2.4, 2.4)
    f.part(m, CAT, cast=False, reach=3)
    # Glowing rings round the tail and a bright tip.
    for p in points[2:-1]:
        f.put_on(p[0], p[1], JUNGLE[1])
    tx, ty = points[-1]
    f.put_on(tx, ty, SHALLOW[0])


def cat_head(f, cx, cy, open_mouth=False):
    """A round cat head with a short muzzle to the left and small rounded
    ears. Returns where the near eye is."""
    m, d = f.mask()
    d.polygon([(cx + 2, cy - 3), (cx + 4, cy - 7), (cx + 6, cy - 2)], fill=255)
    f.part(m, CAT_FAR)
    m, d = f.mask()
    ell(d, cx, cy, 5, 4.5)
    ell(d, cx - 4, cy + 1.5, 2.8, 2.2)
    d.polygon([(cx - 2, cy - 3), (cx - 0.5, cy - 7.5), (cx + 2, cy - 3)], fill=255)
    if open_mouth:
        d.polygon([(cx - 6.5, cy + 3), (cx - 2, cy + 3), (cx - 3, cy + 6), (cx - 6, cy + 5)],
                  fill=255)
    f.part(m, CAT, reach=4)
    return (cx - 3, cy - 1)


def cat_face(f, cx, cy, eye, open_mouth=False):
    """The details drawn after the outline: eyes, nose, mouth, ear glow."""
    ex, ey = eye
    f.put(ex, ey, EYE)
    f.put(ex + 3, ey - 1, EYE)
    f.put(ex - 1, ey - 1, INK[2])  # a lit brow over the near eye
    f.put(cx - 6, cy, PURPLE[1])  # the nose
    f.put(cx - 1, cy - 5, JUNGLE[1])  # inner ear
    f.put(cx + 1, cy - 3, SHALLOW[0])  # a glowing mark on the brow
    f.put(cx + 2, cy - 2, JUNGLE[1])
    if open_mouth:
        for x in range(cx - 6, cx - 2):
            f.put(x, cy + 4, RED[0])
        f.put(cx - 6, cy + 3, GREY[3])
        f.put(cx - 3, cy + 3, GREY[3])
        f.put(cx - 5, cy + 5, GREY[3])
    else:
        for x, y in ((cx - 6, cy + 2), (cx - 5, cy + 3), (cx - 4, cy + 3), (cx - 3, cy + 3)):
            f.put(x, y, INK[0])
        f.put(cx - 4, cy + 4, GREY[1])  # a fang peeping out


def panther_walk(step):
    f = Frame(56, 36)
    lift = step
    s = 1 if step else -1
    cat_tail(f, [(43, 20 - lift), (48, 22 - lift), (51, 20), (53, 15 + lift), (52, 11 + lift)])
    cat_leg(f, [(20, 23 - lift), (21, 28), (19 + 2 * s, 31), (18 + 3 * s, 33)], CAT_FAR)
    cat_leg(f, [(38, 21 - lift), (35 - s, 27), (39 - 2 * s, 30), (38 - 3 * s, 33)], CAT_FAR,
            (6, 4, 2.6, 2.4))
    cat_body(f, 29, 20 - lift, 13, 4, (19, 21 - lift), (37, 20 - lift))
    m, d = f.mask()
    tapered(d, (18, 19 - lift), (12, 16 - lift), 7, 6)
    f.part(m, CAT)
    cat_leg(f, [(22, 24 - lift), (23, 28), (21 - 2 * s, 32), (20 - 3 * s, 34)], CAT)
    cat_leg(f, [(36, 22 - lift), (33 + s, 27), (37 + 2 * s, 31), (36 + 3 * s, 34)], CAT,
            (6, 4, 2.6, 2.4))
    eye = cat_head(f, 10, 15 - lift)
    f.outline()
    cat_face(f, 10, 15 - lift, eye)
    return f.img, eye


def panther_crouch():
    f = Frame(56, 36)
    cat_tail(f, [(43, 25), (47, 22), (49, 16), (51, 11), (53, 9)])
    cat_leg(f, [(19, 28), (19, 31), (15, 32), (13, 33)], CAT_FAR)
    cat_leg(f, [(38, 27), (34, 30), (40, 31), (40, 33)], CAT_FAR, (6, 4, 2.6, 2.4))
    cat_body(f, 29, 27, 13, 3.5, (19, 28), (37, 26))
    m, d = f.mask()
    tapered(d, (18, 27), (12, 27), 7, 6)
    f.part(m, CAT)
    cat_leg(f, [(21, 29), (21, 32), (17, 33), (16, 34)], CAT)
    cat_leg(f, [(36, 28), (32, 32), (38, 33), (38, 34)], CAT, (6, 4, 2.6, 2.4))
    eye = cat_head(f, 9, 27)
    f.outline()
    cat_face(f, 9, 27, eye)
    return f.img, eye


def panther_pounce():
    f = Frame(56, 36)
    cat_tail(f, [(43, 17), (47, 18), (50, 17), (52, 15), (53, 12)])
    cat_leg(f, [(38, 19), (42, 23), (47, 25), (51, 27)], CAT_FAR, (6, 4, 2.6, 2.4))
    cat_leg(f, [(19, 19), (15, 22), (11, 25), (8, 27)], CAT_FAR)
    cat_body(f, 29, 17, 15, 3.5, (19, 17), (38, 17))
    m, d = f.mask()
    tapered(d, (17, 16), (11, 13), 7, 6)
    f.part(m, CAT)
    cat_leg(f, [(36, 20), (40, 25), (45, 28), (49, 30)], CAT, (6, 4, 2.6, 2.4))
    cat_leg(f, [(21, 20), (16, 24), (12, 28), (9, 30)], CAT)
    eye = cat_head(f, 9, 12, open_mouth=True)
    f.outline()
    cat_face(f, 9, 12, eye, open_mouth=True)
    # Claws out on the reaching front paws.
    for x, y in ((5, 27), (6, 30), (5, 31)):
        f.put(x, y, GREY[1])
    return f.img, eye


def make_panther():
    frames = [panther_walk(0), panther_walk(1), panther_crouch(), panther_pounce()]
    PANTHER_EYES[:] = [eye for _, eye in frames]
    return sheet([img for img, _ in frames])


# --- Main ----------------------------------------------------------------------

SHEETS = (
    ("shellback.png", make_shellback, 58),
    ("cinder_bat.png", make_cinder_bat, 58),
    ("ember_slime.png", make_ember_slime, 48),
    ("corsair.png", make_corsair, 58),
    ("corsair_gunner.png", make_gunner, 48),
    ("shade_panther.png", make_panther, 56),
)


def palette():
    colours = set()
    with open(PALETTE_FILE, encoding="utf-8") as fh:
        for row in fh:
            parts = row.split()
            if len(parts) >= 3 and all(p.isdigit() for p in parts[:3]):
                colours.add(tuple(int(p) for p in parts[:3]))
    return colours


def check_palette(name, img, allowed):
    """Every pixel is either clear or exactly a palette colour."""
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = img.getpixel((x, y))
            if a == 0:
                continue
            assert a == 255, f"{name}: half-clear pixel at {x}, {y}"
            assert (r, g, b) in allowed, f"{name}: {r, g, b} at {x}, {y} is not a palette colour"


def preview(sheets, path, scale=4):
    """Every sheet enlarged on mid grey, each frame on a slightly lighter
    tile so its edges show."""
    gap = 6 * scale
    rows = []
    for img, fw in sheets:
        n = img.width // fw
        rows.append((img, fw, n, n * fw * scale + (n - 1) * gap, img.height * scale))
    width = max(r[3] for r in rows) + 2 * gap
    height = sum(r[4] for r in rows) + gap * (len(rows) + 1)
    out = Image.new("RGBA", (width, height), (128, 128, 128, 255))
    y = gap
    for img, fw, n, _, h in rows:
        for i in range(n):
            frame = img.crop((i * fw, 0, (i + 1) * fw, img.height))
            big = frame.resize((fw * scale, img.height * scale), Image.Resampling.NEAREST)
            x = gap + i * (fw * scale + gap)
            out.paste((142, 142, 142, 255), (x, y, x + big.width, y + big.height))
            out.alpha_composite(big, (x, y))
        y += h + gap
    out.save(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--preview", help="also save an enlarged preview of every sheet here")
    args = parser.parse_args()
    allowed = palette()
    made = []
    for name, make, fw in SHEETS:
        img = make()
        assert img.width % fw == 0, name
        check_palette(name, img, allowed)
        made.append((name, img, fw))
    for name, img, fw in made:
        path = os.path.join(OUT_DIR, name)
        img.save(path)
        # Read it back: what is on disk must be on the palette too.
        check_palette(name, Image.open(path).convert("RGBA"), allowed)
        frames = img.width // fw
        print(f"Wrote assets/sprites/enemies/{name}: {frames} frames of {fw} x {img.height}")
    print("Shade panther near eye per frame (x, y):", PANTHER_EYES)
    if args.preview:
        preview([(img, fw) for _, img, fw in made], args.preview)
        print("Wrote", args.preview)


if __name__ == "__main__":
    main()
