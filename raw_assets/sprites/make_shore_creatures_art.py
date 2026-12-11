"""Draws the shore and jungle creatures of the Starfall Isles: the sand crab,
the gull, the snapjaw plant, the jungle toad, the burrowing vine and the
jellyfish.

Run from the project folder:  python3 raw_assets/sprites/make_shore_creatures_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures), every sheet
one row of frames side by side, left to right, on a clear background:

  assets/sprites/enemies/sand_crab.png       4 frames of 48 x 36: a sideways
                                             scuttle (0 standing, 1 one set of
                                             legs lifted, 2 standing, 3 the
                                             other set lifted; the claws bob).
                                             Seen from the front, a little
                                             from above. Feet on rows 33-35,
                                             centred.
  assets/sprites/enemies/gull.png            3 frames of 40 x 28: wings up,
                                             wings down (hovering), then the
                                             dive (wings swept back, beak
                                             forward, the eye glowing red).
                                             Faces left.
  assets/sprites/enemies/snapjaw.png         2 frames of 40 x 44: jaws closed,
                                             then jaws wide open with the
                                             throat glowing (about to spit).
                                             The foot of the stem is the
                                             bottom middle (rows 42-43).
  assets/sprites/enemies/jungle_toad.png     3 frames of 40 x 32: sitting,
                                             crouched (eyes narrowed, red
                                             throat: about to leap), leaping.
                                             Faces left. Feet at the bottom
                                             middle.
  assets/sprites/enemies/burrowing_vine.png  4 frames of 52 x 60: buried (a
                                             heap of dirt, a leaf tip), half
                                             out (dirt flying), up (bud
                                             closed), up and spitting (the
                                             head open like a flower, glowing
                                             inside). Base at the bottom
                                             middle.
  assets/sprites/enemies/jellyfish.png       4 frames of 28 x 40: a gentle
                                             pulse (the bell relaxed, squeezing,
                                             squeezed, relaxing). Centred; the
                                             tentacles end on row 38.

The game mirrors the gull and the toad to make them face right.

To check the pictures by eye, add a file name for a preview sheet (every
sheet at 4x on grey, one row per creature):

  python3 raw_assets/sprites/make_shore_creatures_art.py --preview /tmp/shore.png

How the shading works: every body part is a filled shape (a mask) painted
with a ramp of the palette's colours from dark to light. Round parts are lit
like a ball from the top left; thin parts get a light top-left edge and a
dark bottom-right edge. A part can draw a dark line round itself over what
lies behind it, and a dark outline goes round the whole creature at the end
(in the darkest colour of the part it touches). Eyes, teeth, spots and glows
are put on by hand on top. Every colour comes from
raw_assets/palette/starfall_palette.gpl (through island_art.py), and the
script checks every pixel against that file before it saves anything.
"""

import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import (CORAL, GRASS, GREY, INK, JUNGLE, ORANGE, PURPLE,  # noqa: E402
                        RED, SAND, SHALLOW, WOOD, YELLOW)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
PALETTE_FILE = os.path.join(ROOT, "raw_assets", "palette", "starfall_palette.gpl")
CLEAR = (0, 0, 0, 0)
LIGHT = (-0.55, -0.8)  # where the light comes from: the top left


# --- Helpers -----------------------------------------------------------------


def luminance(colour):
    return 0.299 * colour[0] + 0.587 * colour[1] + 0.114 * colour[2]


class Canvas:
    """One frame. Parts are laid on back to front; each remembers which part
    covers each pixel, so the outline can take the colour of the part it
    goes round."""

    def __init__(self, w, h, edge):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), CLEAR)
        self.owner = [[-1] * w for _ in range(h)]
        self.edges = []
        self.ramps = []
        self.edge = edge

    def mask(self):
        m = Image.new("L", (self.w, self.h), 0)
        return m, ImageDraw.Draw(m)

    def part(self, mask, ramp, style="ball", edge=None, ring=None, cast=False, box=None,
             bias=0.0, light=LIGHT, soft=3.0):
        """Paints the shape (an "L" mask, white inside) with the ramp.

        style: "ball" lights it like a ball filling its bounding box (or
        box); "soft" lights any blob shape as if it were puffed up (soft:
        how far in from the edge it stays round, in pixels); "column" lights
        each row like a standing cylinder; "edge" gives it a light top-left
        rim and a dark bottom-right rim; "flat" fills it with one shade.
        bias moves the shades up or down the ramp; light (0, 0) lights it
        from straight ahead, for glows. edge: the colour of the outline
        where it touches this part. ring: a colour for a one-pixel line
        round the part over what is already there. cast: darken what is
        just below and right of it."""
        inside = mask.load()
        pts = [(x, y) for y in range(self.h) for x in range(self.w) if inside[x, y] > 127]
        if not pts:
            return -1
        index = len(self.edges)
        self.edges.append(edge or self.edge)
        self.ramps.append(ramp)
        if ring:
            self._ring(inside, ring)
        if cast:
            self._cast(inside)
        height = mask.filter(ImageFilter.GaussianBlur(soft)).load() if style == "soft" else None
        colours = shade(pts, inside, ramp, style, box, bias, light, (self.w, self.h), height, soft)
        for (x, y), colour in zip(pts, colours):
            self.img.putpixel((x, y), colour)
            self.owner[y][x] = index
        return index

    def _inside(self, inside, x, y):
        return 0 <= x < self.w and 0 <= y < self.h and inside[x, y] > 127

    def _ring(self, inside, colour):
        for y in range(self.h):
            for x in range(self.w):
                if inside[x, y] > 127 or not self.img.getpixel((x, y))[3]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if self._inside(inside, x + dx, y + dy):
                        self.img.putpixel((x, y), colour)
                        break

    def _cast(self, inside):
        for y in range(1, self.h):
            for x in range(1, self.w):
                if inside[x, y] > 127 or inside[x - 1, y - 1] <= 127:
                    continue
                under = self.owner[y][x]
                if under < 0:
                    continue
                ramp = self.ramps[under]
                colour = self.img.getpixel((x, y))
                if colour in ramp:
                    self.img.putpixel((x, y), ramp[max(ramp.index(colour) - 1, 0)])

    def put(self, x, y, colour):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), colour)

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.img.getpixel((x, y))
        return CLEAR

    def put_if(self, x, y, colour, allowed):
        """Puts the colour only where the pixel is one of allowed."""
        if self.get(x, y) in allowed:
            self.put(x, y, colour)

    def outline(self):
        """A one-pixel line round everything, in the edge colour of the part
        it touches (the darkest one if it touches several)."""
        src = self.img.copy()
        pix = src.load()
        for y in range(self.h):
            for x in range(self.w):
                if pix[x, y][3]:
                    continue
                best = None
                for dx, dy in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and pix[nx, ny][3]:
                        o = self.owner[ny][nx]
                        edge = self.edges[o] if o >= 0 else self.edge
                        if best is None or luminance(edge) < luminance(best):
                            best = edge
                if best:
                    self.img.putpixel((x, y), best)


def shade(pts, inside, ramp, style, box, bias, light, size, height, soft):
    """The colour of every point of a part (see Canvas.part)."""
    n = len(ramp)
    lx, ly = light
    w, h = size

    def filled(x, y):
        return 0 <= x < w and 0 <= y < h and inside[x, y] > 127

    def raised(x, y):  # the blurred mask, as a height
        return height[max(0, min(w - 1, x)), max(0, min(h - 1, y))] / 255.0

    if box is None:
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        box = (min(xs), min(ys), max(xs), max(ys))
    cx, cy = (box[0] + box[2] + 1) / 2, (box[1] + box[3] + 1) / 2
    rx, ry = max((box[2] - box[0] + 1) / 2, 1), max((box[3] - box[1] + 1) / 2, 1)
    rows = {}
    for x, y in pts:
        lo, hi = rows.get(y, (x, x))
        rows[y] = (min(lo, x), max(hi, x))
    out = []
    for x, y in pts:
        if style in ("ball", "column", "soft"):
            # Which way the surface faces (nx, ny out of the picture, nz
            # towards the viewer), then how much of the light it catches.
            if style == "soft":
                nx = -(raised(x + 1, y) - raised(x - 1, y)) * soft * 1.4
                ny = -(raised(x, y + 1) - raised(x, y - 1)) * soft * 1.4
                length = math.hypot(nx, ny)
                if length > 1.0:
                    nx, ny = nx / length, ny / length
            elif style == "column":
                lo, hi = rows[y]
                nx = (x + 0.5 - (lo + hi + 1) / 2) / max((hi - lo + 1) / 2, 1)
                ny = -0.25
            else:
                nx = (x + 0.5 - cx) / rx
                ny = (y + 0.5 - cy) / ry
            nz = math.sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
            lum = (nx * lx + ny * ly) * 0.75 + nz * 0.45 + bias
            level = (lum + 0.35) / 1.25 * n
        elif style == "edge":
            level = n - 2
            if not filled(x - 1, y - 1) or not filled(x, y - 1):
                level = n - 1
            if not filled(x + 2, y + 2) or not filled(x, y + 2):
                level = n - 3
            if not filled(x + 1, y + 1) or not filled(x, y + 1):
                level = n - 4
            level += 0.5 + bias
        else:
            level = n - 1.5 + bias
        out.append(ramp[max(0, min(n - 1, int(math.floor(level))))])
    return out


def tapered(draw, a, b, wa, wb):
    """A limb from a (width wa) to b (width wb), round at both ends."""
    ax, ay = a
    bx, by = b
    length = math.hypot(bx - ax, by - ay) or 1.0
    nx, ny = -(by - ay) / length, (bx - ax) / length
    pa, pb = wa / 2, wb / 2
    draw.polygon([(ax + nx * pa, ay + ny * pa), (bx + nx * pb, by + ny * pb),
                  (bx - nx * pb, by - ny * pb), (ax - nx * pa, ay - ny * pa)], fill=255)
    if wa > 1:
        draw.ellipse([ax - pa + 0.5, ay - pa + 0.5, ax + pa - 0.5, ay + pa - 0.5], fill=255)
    if wb > 1:
        draw.ellipse([bx - pb + 0.5, by - pb + 0.5, bx + pb - 0.5, by + pb - 0.5], fill=255)


def oval(draw, cx, cy, rx, ry, angle=0.0, steps=32):
    """A filled oval turned by angle (degrees, clockwise on screen)."""
    a = math.radians(angle)
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        x, y = rx * math.cos(t), ry * math.sin(t)
        pts.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    draw.polygon(pts, fill=255)


def leaf(draw, base, tip, width, bend=0.0, steps=16):
    """A pointed leaf (or petal) from base to tip, widest a little past the
    middle; bend curves it to one side (pixels at the middle)."""
    bx, by = base
    tx, ty = tip
    length = math.hypot(tx - bx, ty - by) or 1.0
    nx, ny = -(ty - by) / length, (tx - bx) / length
    left, right = [], []
    for i in range(steps + 1):
        t = i / steps
        half = width / 2 * math.sin(math.pi * t ** 0.8) ** 0.7
        off = bend * math.sin(math.pi * t)
        px, py = bx + (tx - bx) * t + nx * off, by + (ty - by) * t + ny * off
        left.append((px + nx * half, py + ny * half))
        right.append((px - nx * half, py - ny * half))
    draw.polygon(left + right[::-1], fill=255)


def midrib(c, base, tip, colour, allowed, upto=0.8):
    """A vein down the middle of a leaf."""
    steps = int(math.hypot(tip[0] - base[0], tip[1] - base[1]))
    for i in range(1, int(steps * upto)):
        t = i / steps
        c.put_if(int(base[0] + (tip[0] - base[0]) * t), int(base[1] + (tip[1] - base[1]) * t),
                 colour, allowed)


def both(a, b):
    """The pixels inside both masks."""
    out = Image.new("L", a.size, 0)
    pa, pb, po = a.load(), b.load(), out.load()
    for y in range(a.height):
        for x in range(a.width):
            if pa[x, y] > 127 and pb[x, y] > 127:
                po[x, y] = 255
    return out


def mirror(img):
    return img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def symmetric(mask):
    """The mask made exactly the same on both sides of the middle of the
    frame (drawing rounds the two sides a little differently)."""
    out = mask.copy()
    out.paste(255, (0, 0), mirror(mask))
    return out


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), CLEAR)
    for i, frame in enumerate(frames):
        out.paste(frame, (i * w, 0))
    return out


# --- Sand crab ---------------------------------------------------------------

CRAB_SHELL = [RED[0], RED[1], RED[2], ORANGE[1], ORANGE[2]]
CRAB_FRONT = [RED[0], RED[1], RED[2]]
CRAB_LEG = [RED[0], RED[1], RED[2], ORANGE[1]]
CRAB_BELLY = [SAND[0], SAND[1], SAND[2], SAND[3]]
CRAB_EYE = [GREY[1], GREY[2], GREY[3], GREY[4]]
CRAB_EDGE = INK[0]
# The legs of the left side, back to front: hip, knee, tip of the foot. The
# right side is the mirror image.
CRAB_LEGS = (((13, 21), (6, 20), (3, 32)),
             ((15, 25), (9, 25), (6, 33)),
             ((17, 28), (13, 30), (11, 34)))
# The legs lifted in each frame of the scuttle: (side, leg).
CRAB_LIFTED = ({}, {("l", 0), ("l", 2), ("r", 1)}, {}, {("r", 0), ("r", 2), ("l", 1)})
CRAB_Y = 2  # how far the shell, the eyes and the claws sit below the top


def crab_claw(c, side, dy):
    """The big claw on one side (-1 left, 1 right), held up, the pincer open
    upwards; dy moves it up or down."""
    def fx(m):
        return m if side < 0 else mirror(m)

    def px(x):
        return x if side < 0 else c.w - 1 - x

    y0 = CRAB_Y + dy
    m, d = c.mask()
    tapered(d, (14, 19 + y0), (10, 14 + y0), 4, 4)  # the arm
    c.part(fx(m), CRAB_LEG, style="edge", ring=CRAB_EDGE)
    m, d = c.mask()
    d.ellipse([1, 7 + y0, 12, 17 + y0], fill=255)  # the hand
    d.polygon([(1, 11 + y0), (1, 5 + y0), (2, 2 + y0), (3, 0 + y0), (4, 0 + y0), (5, 3 + y0),
               (5, 8 + y0)], fill=255)  # the outer finger
    d.polygon([(12, 11 + y0), (12, 5 + y0), (11, 2 + y0), (10, 0 + y0), (9, 0 + y0),
               (8, 3 + y0), (8, 8 + y0)], fill=255)  # the inner finger
    box = (0, -1 + y0, 13, 17 + y0) if side < 0 else (c.w - 14, -1 + y0, c.w - 1, 17 + y0)
    c.part(fx(m), CRAB_SHELL, ring=CRAB_EDGE, box=box)
    # Pale finger tips, little teeth inside the pincer, a shine on the hand.
    for x, y, col in ((3, 0, SAND[4]), (4, 0, SAND[3]), (3, 1, ORANGE[2]), (9, 0, SAND[4]),
                      (10, 0, SAND[3]), (10, 1, ORANGE[2]), (5, 4, SAND[4]), (5, 6, SAND[4]),
                      (8, 5, SAND[3]), (8, 7, SAND[3]), (3, 9, YELLOW[1]), (3, 10, ORANGE[2]),
                      (4, 8, ORANGE[2])):
        c.put(px(x), y + y0, col)


def crab_frame(step):
    w, h = 48, 36
    c = Canvas(w, h, CRAB_EDGE)
    bob = (0, -1, 0, -1)[step]
    y0 = CRAB_Y + bob
    claw_dy = ((0, 0), (-1, 1), (0, 0), (1, -1))[step]
    # Legs, back to front, both sides: a thick upper part out to the knee,
    # then a thin pointed foot down to the ground.
    for i, (hip, knee, tip) in enumerate(CRAB_LEGS):
        for side in ("l", "r"):
            up = 2 if (side, i) in CRAB_LIFTED[step] else 0
            m, d = c.mask()
            k = (knee[0] - (1 if up else 0), knee[1] + bob - up)
            tapered(d, (hip[0], hip[1] + bob), k, 3, 3)
            tapered(d, k, (tip[0] - (1 if up else 0), tip[1] - up), 2, 1)
            c.part(m if side == "l" else mirror(m), CRAB_LEG, style="edge", ring=CRAB_EDGE)
            kx = k[0] if side == "l" else w - 1 - k[0]
            c.put_if(kx, k[1] - 1, ORANGE[2], CRAB_LEG)  # a shine on the knee
    # The pale underside, peeking out below the shell.
    m, d = c.mask()
    d.ellipse([14, 20 + y0, 33, 30 + y0], fill=255)
    c.part(m, CRAB_BELLY, ring=CRAB_EDGE)
    # The shell: its darker front face, then the top over it.
    m, d = c.mask()
    d.ellipse([9, 11 + y0, 38, 28 + y0], fill=255)
    c.part(m, CRAB_FRONT, ring=CRAB_EDGE, box=(9, 4 + y0, 38, 28 + y0))
    m, d = c.mask()
    d.ellipse([9, 9 + y0, 38, 24 + y0], fill=255)
    for side in (-1, 1):  # little points on the rim
        for x, y in ((9, 14), (9, 18)):
            px = x if side < 0 else w - 1 - x
            d.polygon([(px + 2 * side, y - 1 + y0), (px - 2 * side, y + y0),
                       (px + 2 * side, y + 2 + y0)], fill=255)
    c.part(m, CRAB_SHELL, box=(9, 7 + y0, 38, 26 + y0))
    # Bumps on the top, a highlight at the top left.
    for x, y in ((15, 13), (16, 12), (17, 12), (18, 11), (19, 11), (14, 14)):
        c.put_if(x, y + y0, YELLOW[1], CRAB_SHELL)
    for x, y in ((24, 12), (29, 14), (21, 15), (33, 17), (27, 18), (16, 18)):
        c.put_if(x, y + y0, ORANGE[2], CRAB_SHELL)
        c.put_if(x + 1, y + 1 + y0, RED[1], CRAB_SHELL)
    # The mouth on the front face: a frown with two little fangs.
    for x, y in ((21, 26), (22, 25), (23, 25), (24, 25), (25, 25), (26, 26)):
        c.put(x, y + y0, INK[0])
    c.put(22, 26 + y0, SAND[4])
    c.put(25, 26 + y0, SAND[4])
    for x in (19, 28):
        c.put_if(x, 26 + y0, ORANGE[1], CRAB_FRONT)
    # Eyes on stalks, with angry lids slanting down to the middle.
    for side in (-1, 1):
        def ex(x):
            return x if side < 0 else w - 1 - x
        m, d = c.mask()
        tapered(d, (ex(20), 11 + y0), (ex(19), 6 + y0), 2, 2)
        c.part(m, CRAB_LEG, style="edge", ring=CRAB_EDGE)
        m, d = c.mask()
        d.ellipse([min(ex(16), ex(21)), 0 + y0, max(ex(16), ex(21)), 6 + y0], fill=255)
        c.part(m, CRAB_EYE, ring=CRAB_EDGE)
        for x, y in ((18, 3), (19, 3), (18, 4), (19, 4), (18, 5), (19, 5)):
            c.put(ex(x), y + y0, INK[0])
        c.put(ex(18), 3 + y0, GREY[4])
        for x, y in ((17, 0), (18, 0), (19, 0), (20, 0), (19, 1), (20, 1), (21, 1), (21, 2)):
            c.put(ex(x), y + y0, RED[1])  # the lid, slanting down to the middle
        for x, y in ((17, 1), (18, 1), (19, 2), (20, 2)):
            c.put(ex(x), y + y0, RED[0])
    # The claws, in front of everything.
    crab_claw(c, -1, claw_dy[0])
    crab_claw(c, 1, claw_dy[1])
    c.outline()
    return c.img


def make_crab():
    return sheet([crab_frame(i) for i in range(4)])


# --- Gull --------------------------------------------------------------------

GULL_BODY = [GREY[1], GREY[2], GREY[3], GREY[4]]
GULL_WING = [GREY[0], GREY[1], GREY[2], GREY[3]]
GULL_FAR = [INK[2], GREY[0], GREY[1], GREY[2]]
GULL_TIP = [INK[1], INK[2], GREY[0]]
GULL_BEAK = [ORANGE[0], ORANGE[2], YELLOW[0], YELLOW[1]]
GULL_FEET = [ORANGE[0], ORANGE[1], ORANGE[2]]
GULL_EDGE = INK[1]

# The wings of each pose: shoulder, wrist and tip, with the width at each.
# The outer half of the hand (from the wrist to the tip) is the dark tip.
GULL_WINGS = {
    "up": {
        "far": (((24, 15), 5), ((29, 7), 4), ((38, 2), 1)),
        "near": (((19, 16), 6), ((23, 7), 5), ((33, 1), 1)),
    },
    "down": {
        "far": None,  # hidden behind the body
        "near": (((20, 16), 6), ((16, 22), 5), ((22, 26), 1)),
    },
    "dive": {
        "far": (((19, 11), 4), ((27, 6), 4), ((38, 1), 1)),
        "near": (((16, 14), 5), ((26, 9), 4), ((38, 4), 1)),
    },
}


def gull_wing(c, joints, ramp, spot=True):
    (shoulder, ws), (wrist, ww), (tip, wt) = joints
    m, d = c.mask()
    tapered(d, shoulder, wrist, ws, ww)
    tapered(d, wrist, tip, ww, wt)
    c.part(m, ramp, style="edge", ring=GULL_EDGE)
    mid = ((wrist[0] + tip[0]) / 2, (wrist[1] + tip[1]) / 2)
    t, d = c.mask()
    tapered(d, (wrist[0] * 0.65 + tip[0] * 0.35, wrist[1] * 0.65 + tip[1] * 0.35), tip,
            ww + 2, wt + 1)
    pix, wing = t.load(), m.load()
    for y in range(c.h):  # the tip only where the wing is
        for x in range(c.w):
            if pix[x, y] and not wing[x, y]:
                pix[x, y] = 0
    c.part(t, GULL_TIP, style="edge", ring=GULL_TIP[1])
    if spot:
        c.put_if(int(mid[0] + (tip[0] - mid[0]) * 0.4), int(mid[1] + (tip[1] - mid[1]) * 0.4),
                 GREY[4], GULL_TIP)
    # A lighter band of small feathers along the front edge, near the body.
    for k in range(1, 6):
        x = shoulder[0] + (wrist[0] - shoulder[0]) * k / 6
        y = shoulder[1] + (wrist[1] - shoulder[1]) * k / 6
        c.put_if(int(x - ws / 2 + 1.5), int(y), GREY[4], ramp)


def gull_frame(pose):
    w, h = 40, 28
    c = Canvas(w, h, GULL_EDGE)
    wings = GULL_WINGS[pose]
    dive = pose == "dive"
    oy = 0 if dive else 2  # hovering, the body sits lower to leave room for the wings
    # The far wing, behind everything.
    if wings["far"]:
        gull_wing(c, wings["far"], GULL_FAR, spot=False)
    if not dive:
        # Orange webbed feet hanging under the body.
        for fx in (24, 27):
            m, d = c.mask()
            tapered(d, (fx, 19 + oy), (fx, 21 + oy), 2, 2)
            d.polygon([(fx - 1, 22 + oy), (fx + 2, 21 + oy), (fx + 2, 23 + oy), (fx, 23 + oy)],
                      fill=255)
            c.part(m, GULL_FEET, style="edge", ring=GULL_EDGE)
    # The tail, then the body and the head.
    m, d = c.mask()
    if dive:
        d.polygon([(26, 13), (35, 13), (36, 16), (27, 18)], fill=255)
    else:
        d.polygon([(26, 13 + oy), (35, 13 + oy), (36, 16 + oy), (27, 19 + oy)], fill=255)
    c.part(m, GULL_WING, style="edge", ring=GULL_EDGE)
    for x, y in ((34, 14), (35, 14), (35, 15)):
        c.put(x, y + oy, GULL_TIP[1])
    m, d = c.mask()
    if dive:
        oval(d, 20, 15, 10, 4.5, angle=-10)
    else:
        oval(d, 21, 15.5 + oy, 10, 5)
    c.part(m, GULL_BODY, ring=GULL_EDGE)
    m, d = c.mask()
    head = (8.5, 14) if dive else (10, 9.5 + oy)
    oval(d, head[0], head[1], 5, 4.5)
    c.part(m, GULL_BODY, ring=GULL_EDGE)
    if dive:
        # The beak forward and open in a screech, the eye glowing red under
        # an angry brow.
        m, d = c.mask()
        d.polygon([(4, 13), (1, 14), (1, 15), (4, 15)], fill=255)
        d.polygon([(4, 17), (2, 17), (2, 18), (4, 18)], fill=255)
        c.part(m, GULL_BEAK, style="edge", ring=GULL_EDGE)
        for x in (2, 3):
            c.put(x, 16, RED[0])
        c.put(4, 16, INK[1])
        c.put(2, 18, RED[2])
        for x, y in ((5, 11), (6, 11), (7, 11), (8, 10), (9, 10), (10, 10)):
            c.put(x, y, INK[1])  # the brow
        for x, y, col in ((6, 12, RED[3]), (7, 12, YELLOW[1]), (8, 12, RED[3]), (9, 11, RED[3]),
                          (6, 13, RED[2]), (7, 13, RED[2]), (8, 13, RED[1]), (5, 12, RED[2])):
            c.put(x, y, col)
    else:
        m, d = c.mask()
        d.polygon([(6, 8 + oy), (1, 9 + oy), (1, 10 + oy), (2, 12 + oy), (6, 12 + oy)], fill=255)
        c.part(m, GULL_BEAK, style="edge", ring=GULL_EDGE)
        c.put(2, 11 + oy, RED[2])
        c.put(2, 12 + oy, ORANGE[0])
        for x, y in ((8, 8), (9, 8), (8, 9), (9, 9)):
            c.put(x, y + oy, INK[0])  # the eye
        c.put(8, 8 + oy, GREY[4])
        for x, y in ((7, 7), (8, 6), (9, 6), (10, 7)):
            c.put(x, y + oy, GREY[1])  # a little frown above it
    # The near wing, over the body.
    gull_wing(c, wings["near"], GULL_WING)
    c.outline()
    return c.img


def make_gull():
    return sheet([gull_frame(p) for p in ("up", "down", "dive")])


# --- Snapjaw -----------------------------------------------------------------

SNAP_HEAD = [GRASS[0], GRASS[1], GRASS[2], GRASS[3], GRASS[4]]
SNAP_STEM = [JUNGLE[0], JUNGLE[1], GRASS[1], GRASS[2]]
SNAP_LEAF = [JUNGLE[0], JUNGLE[1], JUNGLE[2], GRASS[2], GRASS[3]]
SNAP_LIP = [RED[0], RED[1], CORAL[0], CORAL[1], CORAL[2]]
SNAP_THROAT = [RED[0], RED[1], ORANGE[0], ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]]
SNAP_EDGE = JUNGLE[0]
SNAP_CX = 19.5  # the middle of the frame


def snapjaw_base(c):
    """The leaves at the foot and the thick stem: the same in both frames."""
    for base, tip, width, bend in (((18, 39), (3, 35), 7, 2.5), ((18, 41), (7, 41), 4, -1.0)):
        for flip in (False, True):
            m, d = c.mask()
            leaf(d, base, tip, width, bend)
            c.part(mirror(m) if flip else m, SNAP_LEAF, ring=SNAP_EDGE)
            b = (c.w - 1 - base[0], base[1]) if flip else base
            t = (c.w - 1 - tip[0], tip[1]) if flip else tip
            midrib(c, b, t, GRASS[3], SNAP_LEAF[:3])
    m, d = c.mask()
    d.polygon([(16, 42), (23, 42), (22, 37), (22, 28), (17, 28), (17, 37)], fill=255)
    c.part(m, SNAP_STEM, style="column", ring=SNAP_EDGE)
    for y in (33, 38):  # rings round the stem
        for x in range(17, 23):
            c.put_if(x, y, JUNGLE[1], SNAP_STEM[1:])
        c.put_if(17, y - 1, GRASS[3], SNAP_STEM)


def snapjaw_crest(c, top):
    """Three little leaves sprouting from the top of the head."""
    for flip in (False, True):
        m, d = c.mask()
        leaf(d, (18, top + 5), (13, top + 1), 3)
        c.part(mirror(m) if flip else m, SNAP_LEAF, ring=SNAP_EDGE)
    m, d = c.mask()
    leaf(d, (19.5, top + 6), (19.5, top), 4)
    c.part(m, SNAP_LEAF, ring=SNAP_EDGE)


def snapjaw_spots(c, spots):
    for x, y in spots:
        for dx, dy, col in ((0, 0, CORAL[2]), (1, 0, CORAL[1]), (0, 1, CORAL[1]),
                            (1, 1, CORAL[0])):
            c.put_if(x + dx, y + dy, col, SNAP_HEAD)


def snapjaw_closed(c):
    snapjaw_crest(c, 1)
    m, d = c.mask()
    d.ellipse([5, 5, 34, 31], fill=255)
    c.part(m, SNAP_HEAD, ring=SNAP_EDGE)
    # Darker veins running from the top down to the lips.
    for x0 in (9, 14, 25, 30):
        for y in range(9, 19):
            x = x0 + (x0 - SNAP_CX) * (y - 9) / 26
            c.put_if(int(x), y, GRASS[1], SNAP_HEAD[2:])
    snapjaw_spots(c, ((12, 9), (17, 7), (23, 8), (28, 12), (10, 14), (21, 13)))
    # The lips: a wide grin across the head, with interlocking fangs.
    seam = [(x, 19 + round(3 * (1 - ((x + 0.5 - SNAP_CX) / 14.5) ** 2))) for x in range(6, 34)]
    for x, y in seam:
        c.put_if(x, y - 2, CORAL[2], SNAP_HEAD)
        c.put_if(x, y - 1, CORAL[1], SNAP_HEAD + [CORAL[2]])
        c.put(x, y, RED[0])
        c.put_if(x, y + 1, CORAL[0], SNAP_HEAD)
        c.put_if(x, y + 2, RED[1], SNAP_HEAD)
    for x, y in seam[:2] + seam[-2:]:  # the corners of the mouth
        c.put_if(x, y - 2, SNAP_HEAD[2], [CORAL[2]])
        c.put_if(x, y + 2, SNAP_HEAD[1], [RED[1]])
    for i, (x, y) in enumerate(seam[3:-3]):
        if i % 4 == 0:  # a fang down from the top lip
            c.put(x, y - 1, GREY[4])
            c.put(x + 1, y - 1, GREY[3])
            c.put(x, y, GREY[4])
            c.put(x, y + 1, GREY[2])
        elif i % 4 == 2:  # and one up from the bottom lip
            c.put(x, y + 1, GREY[3])
            c.put(x + 1, y + 1, GREY[2])
            c.put(x + 1, y, GREY[4])


def snapjaw_open(c):
    snapjaw_crest(c, 1)
    m, d = c.mask()
    d.ellipse([3, 4, 36, 35], fill=255)
    c.part(m, SNAP_HEAD, ring=SNAP_EDGE)
    snapjaw_spots(c, ((9, 7), (14, 4), (24, 4), (29, 7)))
    # The mouth gaping open, pointed at both corners like a pair of jaws.
    top, bottom, mid = 7.0, 32.0, 19.0
    half = 15.0

    def arc(x, up):
        s = max(0.0, 1 - ((x - SNAP_CX) / half) ** 2) ** 0.6
        return mid - (mid - top) * s if up else mid + (bottom - mid) * s

    pts = [(SNAP_CX + half * (i / 24 * 2 - 1), 0) for i in range(25)]
    outline_pts = [(x, arc(x, True)) for x, _ in pts] + [(x, arc(x, False)) for x, _ in pts[::-1]]
    m, d = c.mask()
    d.polygon(outline_pts, fill=255)
    c.part(m, SNAP_LIP, style="edge", ring=RED[0])
    m, d = c.mask()
    d.ellipse([9, 10, 30, 29], fill=255)
    c.part(m, SNAP_THROAT, box=(8, 9, 31, 30), light=(0.0, 0.0), bias=0.05)
    # Fangs round the mouth, pointing in.
    for x in range(8, 32, 4):
        ty = int(arc(x + 0.5, True)) + 1
        by = int(arc(x + 2.5, False)) - 1
        for px, py, col in ((x, ty, GREY[4]), (x + 1, ty, GREY[3]), (x, ty + 1, GREY[4]),
                            (x, ty + 2, GREY[2])):
            c.put_if(px, py, col, SNAP_LIP + SNAP_THROAT)
        for px, py, col in ((x + 2, by, GREY[3]), (x + 3, by, GREY[2]), (x + 2, by - 1, GREY[4]),
                            (x + 2, by - 2, GREY[3])):
            c.put_if(px, py, col, SNAP_LIP + SNAP_THROAT)
    # The seed about to fly, a bright glint in the middle of the throat.
    for x, y in ((18, 17), (19, 17), (18, 18), (17, 18), (20, 18), (18, 19), (19, 19)):
        c.put(x, y, YELLOW[1])
    c.put(18, 17, GREY[4])


def snapjaw_frame(step):
    c = Canvas(40, 44, SNAP_EDGE)
    snapjaw_base(c)
    if step == 0:
        snapjaw_closed(c)
    else:
        snapjaw_open(c)
    c.outline()
    return c.img


def make_snapjaw():
    return sheet([snapjaw_frame(i) for i in range(2)])


# --- Jungle toad -------------------------------------------------------------

TOAD_SKIN = [JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0], SHALLOW[1]]
TOAD_FAR = [JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0]]
TOAD_BELLY = [ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]]
TOAD_THROAT = [RED[0], RED[1], RED[2], RED[3]]
TOAD_EYE = [ORANGE[0], ORANGE[1], YELLOW[0], YELLOW[1]]
TOAD_EDGE = INK[0]

# Each pose: the body and head (centre, radii, turn), the eyes (near, far),
# the mouth (from the snout back), the folded or kicked back leg, the front
# leg (shoulder, foot) and the orange spots on the back.
TOAD_POSES = {
    "sit": {
        "body": ((21, 20), (12, 8), -12), "head": ((12, 16), (7.5, 6), -8),
        "eyes": ((11, 10), (16, 9)), "mouth": ((5, 17), (16, 19)),
        "thigh": ((27, 22), (6.5, 5), 25), "foot": ((33, 29), (20, 30)),
        "arm": ((13, 22), (10, 29)), "far_arm": ((17, 23), (17, 29)),
        "spots": ((18, 12, 1), (24, 13, 2), (29, 17, 1), (27, 23, 1)),
    },
    "crouch": {
        "body": ((21, 23), (13, 6.5), -5), "head": ((11, 20), (7.5, 5), -4),
        "eyes": ((10, 15), (15, 14)), "mouth": ((4, 21), (15, 22)),
        "thigh": ((28, 24), (7, 4.5), 12), "foot": ((34, 29), (21, 30)),
        "arm": ((13, 25), (9, 29)), "far_arm": ((17, 26), (16, 29)),
        "spots": ((18, 17, 1), (24, 17, 2), (30, 19, 1), (28, 25, 1)),
    },
    "leap": {
        "body": ((20, 14), (12, 6), -18), "head": ((10, 10), (7, 5.5), -18),
        "eyes": ((9, 5), (14, 3)), "mouth": ((3, 12), (13, 13)),
        "spots": ((17, 8, 1), (23, 9, 2), (28, 12, 1)),
    },
}


def toad_eye(c, cx, cy, narrow=False, far=False):
    """A bulging eye: a skin bump with a golden eye and a slit pupil."""
    r = 3 if not far else 2.5
    m, d = c.mask()
    oval(d, cx + 0.5, cy + 0.5, r + 0.5, r)
    c.part(m, TOAD_FAR if far else TOAD_SKIN, ring=TOAD_EDGE)
    m, d = c.mask()
    oval(d, cx + 0.5, cy + 0.5, r - 0.6, r - 1)
    c.part(m, TOAD_EYE, ring=TOAD_EDGE)
    for dx in (-1, 0, 1):
        c.put_if(cx + dx, cy, INK[0], TOAD_EYE)
    c.put_if(cx - 1, cy - 1, GREY[4], TOAD_EYE)
    if narrow:  # the lid pulled down over the top half: a hard stare
        for dx in range(-3, 4):
            for dy in (-3, -2, -1):
                c.put_if(cx + dx, cy + dy, TOAD_SKIN[3] if dy < -1 else TOAD_SKIN[2],
                         TOAD_EYE + [INK[0], GREY[4]])
            c.put_if(cx + dx, cy - 1 if dx > -1 else cy, TOAD_EDGE, TOAD_EYE + TOAD_SKIN[2:])


def toad_spots(c, spots):
    """Round orange spots on the back, each with a shine."""
    for x, y, r in spots:
        m, d = c.mask()
        d.ellipse([x - r, y - r, x + r, y + r - (1 if r == 1 else 0)], fill=255)
        pix = m.load()
        for py in range(c.h):
            for px in range(c.w):
                if pix[px, py] and c.get(px, py) in TOAD_SKIN:
                    low = (px - x) + (py - y) > 0
                    c.put(px, py, ORANGE[0] if low else ORANGE[1])
        c.put_if(x - (1 if r > 1 else 0), y - (1 if r > 1 else 0), ORANGE[2], [ORANGE[1]])


def toad_toes(c, x, y, ramp=TOAD_SKIN):
    """Three splayed toes with pale tips."""
    for dx in (-2, 0, 2):
        c.put(x + dx, y, YELLOW[1] if dx else YELLOW[0])
    c.put(x - 1, y, ramp[1])
    c.put(x + 1, y, ramp[1])


def toad_body(c, pose, puff=False):
    """The back and the head as one soft round shape; returns it, the part of
    it below the mouth line (the pale throat and belly) and the head alone."""
    (bx, by), (brx, bry), ba = pose["body"]
    (hx, hy), (hrx, hry), ha = pose["head"]
    head, d = c.mask()
    oval(d, hx, hy, hrx, hry, ha)
    if puff:  # the throat blown up under the chin
        oval(d, hx - 3, hy + hry - 2, 5, 3.5, -10)
    whole, d = c.mask()
    oval(d, bx, by, brx, bry, ba)
    whole.paste(255, (0, 0), head)
    c.part(whole, TOAD_SKIN, style="soft", soft=4.0, ring=TOAD_EDGE, bias=-0.05)
    (mx0, my0), (mx1, my1) = pose["mouth"]
    below, d = c.mask()
    slope = (my1 - my0) / (mx1 - mx0)
    floor = by + bry * 0.8
    d.polygon([(0, my0 + 1 - mx0 * slope), (mx1, my1 + 1), (mx1 + 1, floor - 1), (c.w, floor),
               (c.w, c.h), (0, c.h)], fill=255)
    return whole, below, head


def toad_frame(name):
    pose = TOAD_POSES[name]
    c = Canvas(40, 32, TOAD_EDGE)
    if name != "leap":
        # The far front leg and the far eye, behind the body.
        m, d = c.mask()
        tapered(d, *pose["far_arm"], 3, 3)
        c.part(m, TOAD_FAR, style="edge", ring=TOAD_EDGE)
        toad_toes(c, pose["far_arm"][1][0], 30, TOAD_FAR)
        toad_eye(c, *pose["eyes"][1], narrow=name == "crouch", far=True)
        # The long back foot flat on the ground, under the folded leg.
        m, d = c.mask()
        tapered(d, *pose["foot"], 4, 3)
        c.part(m, TOAD_FAR, style="edge", ring=TOAD_EDGE)
        toad_toes(c, pose["foot"][1][0] - 1, 30, TOAD_FAR)
        body, below, head = toad_body(c, pose, puff=name == "crouch")
        c.part(both(body, below), TOAD_BELLY, style="edge")
        if name == "crouch":
            # The throat blown up and red under the chin: a warning.
            c.part(both(head, below), TOAD_THROAT, style="edge")
        (tx, ty), (trx, tr_y), ta = pose["thigh"]
        m, d = c.mask()
        oval(d, tx, ty, trx, tr_y, ta)
        c.part(m, TOAD_SKIN, style="soft", soft=2.5, ring=TOAD_EDGE, cast=True, bias=-0.15)
        # The near front leg, propping the front up.
        m, d = c.mask()
        tapered(d, *pose["arm"], 4, 3)
        c.part(m, TOAD_SKIN, style="edge", ring=TOAD_EDGE)
        toad_toes(c, pose["arm"][1][0], 30)
    else:
        # In the air: the far eye behind, a front leg reaching forward and
        # down, a back leg kicked out straight behind.
        toad_eye(c, *pose["eyes"][1], far=True)
        body, below, head = toad_body(c, pose)
        c.part(both(body, below), TOAD_BELLY, style="edge")
        m, d = c.mask()
        tapered(d, (26, 16), (32, 21), 6, 4)
        tapered(d, (32, 21), (35, 26), 4, 3)
        c.part(m, TOAD_SKIN, style="edge", ring=TOAD_EDGE, cast=True)
        m, d = c.mask()
        tapered(d, (35, 26), (37, 28), 3, 2)
        c.part(m, TOAD_SKIN, style="edge", ring=TOAD_EDGE)
        toad_toes(c, 36, 29)
        m, d = c.mask()
        tapered(d, (11, 16), (6, 21), 4, 3)
        c.part(m, TOAD_SKIN, style="edge", ring=TOAD_EDGE)
        toad_toes(c, 5, 22)
    toad_spots(c, pose["spots"])
    # The wide mouth, a nostril and the near eye.
    (mx0, my0), (mx1, my1) = pose["mouth"]
    for x in range(mx0, mx1 + 1):
        y = round(my0 + (my1 - my0) * (x - mx0) / (mx1 - mx0))
        c.put_if(x, y, TOAD_SKIN[0], TOAD_SKIN + TOAD_BELLY + TOAD_THROAT)
    c.put_if(mx1, my1 - 1, TOAD_SKIN[0], TOAD_SKIN)
    c.put_if(mx0 + 1, my0 - 3, TOAD_SKIN[0], TOAD_SKIN)
    toad_eye(c, *pose["eyes"][0], narrow=name == "crouch")
    c.outline()
    return c.img


def make_toad():
    return sheet([toad_frame(p) for p in ("sit", "crouch", "leap")])


# --- Burrowing vine ----------------------------------------------------------

VINE = [JUNGLE[0], JUNGLE[1], JUNGLE[2], GRASS[1], GRASS[2]]
VINE_LEAF = [GRASS[0], GRASS[1], GRASS[2], GRASS[3], GRASS[4]]
VINE_THORN = [SAND[2], SAND[3], SAND[4]]
DIRT = [WOOD[0], WOOD[1], WOOD[2], WOOD[3], SAND[1]]
PETAL = [PURPLE[0], PURPLE[1], PURPLE[2], CORAL[1], CORAL[2]]
PETAL_BACK = [PURPLE[0], PURPLE[1], PURPLE[2], CORAL[1]]
VINE_GLOW = [PURPLE[1], PURPLE[2], CORAL[1], PURPLE[3], CORAL[2], GREY[4]]
VINE_EDGE = INK[0]
VINE_CX = 25.5  # the middle of the frame


def vine_x(y):
    """The middle of the vine at row y: a gentle S curve."""
    return VINE_CX + 3.5 * math.sin((54 - y) / 9.0)


def vine_stalk(c, top, bottom):
    """The thick thorny vine from the ground up to row top."""
    m, d = c.mask()
    pts = [(vine_x(y), y) for y in range(bottom, top - 1, -1)]

    def radius(y):
        return 5.0 - 1.5 * (bottom - y) / max(bottom - top, 1)

    for x, y in pts:
        r = radius(y)
        d.ellipse([x - r, y - 0.5, x + r - 1, y + 0.5], fill=255)
    c.part(m, VINE, style="column", ring=VINE_EDGE)
    # Darker bands twisting round it.
    for y0 in range(top + 3, bottom, 6):
        r = radius(y0)
        for k in range(int(2 * r)):
            x = vine_x(y0) - r + k
            c.put_if(int(x), y0 + k // 3, JUNGLE[1], VINE[2:])
    # Thorns along both sides, pointing out and up.
    for i, y in enumerate(range(top + 4, bottom - 4, 5)):
        side = -1 if i % 2 == 0 else 1
        ex = vine_x(y) + side * (radius(y) - 0.5)
        m, d = c.mask()
        d.polygon([(ex, y - 1), (ex, y + 1.5), (ex + side * 3.5, y - 2)], fill=255)
        c.part(m, VINE_THORN, style="flat", ring=VINE_EDGE)
        c.put_if(int(ex + side * 2.5), y - 2, SAND[4], VINE_THORN)
        c.put_if(int(ex), y + 1, SAND[2], VINE_THORN)


def vine_leaf(c, y, side, length=8):
    """A leaf growing out of the side of the vine at row y."""
    base = (vine_x(y) + side * 2, y)
    tip = (vine_x(y) + side * (length + 3), y - 6)
    m, d = c.mask()
    leaf(d, base, tip, 6, bend=-side * 1.5)
    c.part(m, VINE_LEAF, ring=VINE_EDGE)
    midrib(c, base, tip, GRASS[1], VINE_LEAF[2:])


def vine_mound(c, wide, hole=True):
    """A domed heap of churned dirt, with a dark hole in the top for the vine
    to come out of."""
    half = wide // 2
    hump = round(half * 0.65)
    x0, x1 = int(VINE_CX + 0.5) - half, int(VINE_CX - 0.5) + half
    m, d = c.mask()
    d.ellipse([x0, 50, x1, 58], fill=255)
    d.ellipse([int(VINE_CX + 0.5) - hump, 46, int(VINE_CX - 0.5) + hump, 56], fill=255)
    c.part(m, DIRT, ring=VINE_EDGE)
    if hole:
        m, d = c.mask()
        d.ellipse([int(VINE_CX + 0.5) - 6, 47, int(VINE_CX - 0.5) + 6, 51], fill=255)
        c.part(m, [DIRT[0], WOOD[0]], style="flat", bias=-1)
        for x in range(int(VINE_CX) - 4, int(VINE_CX) + 6):
            c.put_if(x, 51, DIRT[3], DIRT)  # the lit front rim of the hole
    rng = random.Random(int(wide))
    for _ in range(int(wide * 0.6)):  # clods and pebbles
        x = rng.randint(int(VINE_CX - half) + 3, int(VINE_CX + half) - 4)
        y = rng.randint(49, 56)
        if c.get(x, y) in DIRT[1:] and c.get(x + 1, y + 1) in DIRT[1:]:
            c.put(x, y, DIRT[3] if x < VINE_CX + 4 else DIRT[2])
            c.put(x + 1, y + 1, DIRT[1])


def vine_bud(c, cy):
    """The closed head: three petals folded into a pointed bud, fangs
    peeking out where they meet, green sepals clasping it."""
    cx = VINE_CX
    for side in (-1, 1):  # the two back petals
        m, d = c.mask()
        leaf(d, (cx + side * 2, cy + 8), (cx + side * 6, cy - 10), 11, bend=side * 1.0)
        c.part(m, PETAL_BACK, ring=VINE_EDGE)
    m, d = c.mask()
    leaf(d, (cx, cy + 9), (cx, cy - 13), 12)  # the front petal
    c.part(m, PETAL, ring=VINE_EDGE)
    for side in (-1, 1):  # fangs along the seams
        for k, y in enumerate((cy - 6, cy - 3, cy)):
            x = int(cx + side * (4.5 + k * 0.6)) + (0 if side < 0 else -1)
            c.put(x, y, GREY[4])
            c.put(x, y + 1, GREY[3])
    c.put_if(int(cx) - 2, int(cy) - 8, CORAL[2], PETAL)
    for base, tip, width in (((cx - 1, cy + 9), (cx - 9, cy + 1), 5),
                             ((cx + 1, cy + 9), (cx + 9, cy + 1), 5),
                             ((cx, cy + 10), (cx, cy + 3), 5)):
        m, d = c.mask()
        leaf(d, base, tip, width)
        c.part(m, VINE_LEAF, ring=VINE_EDGE)


def vine_flower(c, cy):
    """The open head: petals spread round a mouth glowing inside."""
    cx = VINE_CX
    for k in range(5):  # sepals between the petals, behind them
        a = math.radians(-90 + 36 + 72 * k)
        m, d = c.mask()
        leaf(d, (cx, cy), (cx + 14 * math.cos(a), cy + 13 * math.sin(a)), 5)
        c.part(m, VINE_LEAF, ring=VINE_EDGE)
    for k in range(5):
        a = math.radians(-90 + 72 * k)
        m, d = c.mask()
        leaf(d, (cx + 2 * math.cos(a), cy + 2 * math.sin(a)),
             (cx + 15 * math.cos(a), cy + 14.5 * math.sin(a)), 11)
        c.part(m, PETAL, ring=VINE_EDGE)
        tx, ty = cx + 11 * math.cos(a), cy + 10.5 * math.sin(a)
        c.put_if(int(tx), int(ty), CORAL[2], PETAL[2:])
    m, d = c.mask()
    d.ellipse([cx - 6.5, cy - 6.5, cx + 5.5, cy + 5.5], fill=255)
    c.part(m, [PURPLE[0], RED[0]], style="flat", bias=-1, ring=VINE_EDGE)
    m, d = c.mask()
    d.ellipse([cx - 4.5, cy - 4.5, cx + 3.5, cy + 3.5], fill=255)
    c.part(m, VINE_GLOW, light=(0, 0), bias=0.15)
    for k in range(8):  # fangs round the mouth, pointing in
        a = math.radians(22.5 + 45 * k)
        c.put(int(cx + 5.6 * math.cos(a)), int(cy + 5.6 * math.sin(a)), GREY[4])
    for x, y in ((24, cy - 1), (25, cy - 1), (24, cy), (25, cy), (26, cy)):
        c.put(x, int(y), GREY[4])  # the glob it is about to spit


def vine_frame(step):
    c = Canvas(52, 60, VINE_EDGE)
    if step == 0:
        # Buried: a small heap of churned dirt, a leaf tip poking out.
        m, d = c.mask()
        leaf(d, (26, 50), (31, 41), 5, bend=1.5)
        c.part(m, VINE_LEAF, ring=VINE_EDGE)
        midrib(c, (26, 50), (31, 41), GRASS[1], VINE_LEAF[2:])
        vine_mound(c, 26, hole=False)
        for x, y, r in ((19, 49, 2.5), (24, 47, 3), (32, 49, 2.5)):
            m, d = c.mask()
            d.ellipse([x - r, y - r + 1, x + r, y + r], fill=255)
            c.part(m, DIRT, ring=VINE_EDGE)
    elif step == 1:
        # Bursting out: the bud half up, dirt flying.
        vine_mound(c, 34)
        vine_stalk(c, 44, 50)
        vine_bud(c, 33)
        for x, y, s in ((8, 41, 2), (13, 33, 1), (40, 36, 2), (37, 28, 1), (5, 48, 1),
                        (45, 46, 1), (16, 25, 1), (34, 21, 1), (11, 47, 2), (41, 43, 1)):
            m, d = c.mask()
            d.rectangle([x, y, x + s, y + s - (1 if s == 2 else 0)], fill=255)
            c.part(m, DIRT, style="edge", ring=VINE_EDGE)
    else:
        # All the way up, the head closed (2) or open and spitting (3).
        vine_mound(c, 36)
        vine_stalk(c, 24, 50)
        vine_leaf(c, 44, -1, 9)
        vine_leaf(c, 36, 1, 9)
        if step == 2:
            vine_bud(c, 16)
        else:
            vine_flower(c, 16)
    c.outline()
    return c.img


def make_vine():
    return sheet([vine_frame(i) for i in range(4)])


# --- Jellyfish ---------------------------------------------------------------

BELL = [PURPLE[1], PURPLE[2], PURPLE[3], CORAL[2]]
JELLY_ARM = [CORAL[0], CORAL[1], CORAL[2], GREY[3]]
JELLY_STRING = [PURPLE[2], PURPLE[3], CORAL[2]]
JELLY_EDGE = PURPLE[0]
JELLY_CX = 13.5  # the middle of the frame
JELLY_FOOT = 38  # the row the tentacles end on
# Each frame: the bell's half width, top row, rim row, how much its rim is
# pulled in, and how far the tentacles have swayed.
JELLY_POSES = ((11.5, 4, 17, 0.0, 0.0), (10.0, 3, 17, 0.2, 1.6),
               (8.5, 2, 18, 0.35, 3.1), (10.0, 3, 17, 0.2, 4.7))


def jelly_bell_mask(c, half, top, rim, squeeze):
    """The bell: a dome whose rim is pulled in as it squeezes, with a
    scalloped edge. Returns the mask and the half width at the rim."""
    m, d = c.mask()
    height = rim - top
    pts = []
    for i in range(41):
        t = math.pi * i / 40
        y = rim - height * math.sin(t)
        f = (y - top) / height
        pts.append((JELLY_CX + half * math.cos(t) * (1 - squeeze * f ** 2), y))
    d.polygon(pts, fill=255)
    rim_half = half * (1 - squeeze)
    for k in range(5):  # little scallops along the rim
        x = JELLY_CX - rim_half + 1 + k * (2 * rim_half - 2) / 4
        d.ellipse([x - 1.5, rim - 1, x + 1.5, rim + 1], fill=255)
    return symmetric(m), rim_half


def jelly_tentacles(c, rim, rim_half, phase):
    """Thin beaded strings from the edge of the rim, swaying."""
    for i, f in enumerate((-0.85, -0.4, 0.4, 0.85)):
        m, d = c.mask()
        pts = []
        for y in range(rim, JELLY_FOOT + 1):
            t = (y - rim) / (JELLY_FOOT - rim)
            sway = math.sin(phase + t * 4.5 + i * 1.3) * 1.8 * t
            x = JELLY_CX + f * rim_half + f * 1.5 * t + sway
            pts.append((max(1.5, min(c.w - 2.5, x)), y))
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            d.line([(x1, y1), (x2, y2)], fill=255)
        c.part(m, JELLY_STRING, style="flat", edge=PURPLE[1])
        for j, (x, y) in enumerate(pts):
            if j % 3 == 2:
                c.put_if(int(x), y, CORAL[2], JELLY_STRING)


def jelly_arms(c, rim, phase):
    """Two frilly arms hanging from the middle, wider near the bell."""
    for i, f in enumerate((-2.5, 2.5)):
        m, d = c.mask()
        end = JELLY_FOOT - 5 + 2 * i
        for y in range(rim - 1, end + 1):
            t = (y - rim) / (end - rim)
            x = JELLY_CX + f * (1 - 0.4 * t) + math.sin(phase + t * 5 + i * 2.6) * 2.0 * t
            r = 0.9 - 0.4 * t + (0.7 if (y + i) % 3 == 0 else 0)  # frills
            d.ellipse([x - r, y - 0.5, x + r - 0.5, y + 0.5], fill=255)
        c.part(m, JELLY_ARM, style="edge", edge=PURPLE[1], bias=0.6)


def jelly_frame(step):
    c = Canvas(28, 40, JELLY_EDGE)
    half, top, rim, squeeze, phase = JELLY_POSES[step]
    mask, rim_half = jelly_bell_mask(c, half, top, rim, squeeze)
    jelly_tentacles(c, rim, rim_half, phase)
    jelly_arms(c, rim, phase)
    c.part(mask, BELL, ring=JELLY_EDGE, box=(int(JELLY_CX - half), top, int(JELLY_CX + half),
                                             rim + 4), bias=0.05)
    inside = mask.load()
    # The lower part of the bell, where the inside shows through: violet
    # dithered with lilac, then a light rim.
    for y in range(rim - 3, rim + 2):
        for x in range(c.w):
            if inside[x, y] > 127 and c.get(x, y) in BELL:
                if y >= rim:
                    c.put(x, y, GREY[3] if (x + y) % 2 or y > rim else CORAL[2])
                elif y == rim - 1:
                    c.put(x, y, PURPLE[2])
                elif (x + y) % 2 == 0:
                    c.put(x, y, PURPLE[2])
    # A ring of pale pink in the middle, seen through the bell.
    my = (top + rim) / 2 + 1.5
    for k in range(12):
        a = 2 * math.pi * k / 12
        x, y = int(JELLY_CX + 3.2 * math.cos(a)), int(my + 2.2 * math.sin(a))
        c.put_if(x, y, CORAL[1], BELL)
    # A bright curved shine at the top left.
    sx, sy = int(JELLY_CX - half * 0.5), top + 3
    for dx, dy in ((0, 0), (1, -1), (2, -1), (3, -2), (-1, 1), (-1, 2)):
        c.put_if(sx + dx, sy + dy, GREY[4], BELL)
    c.put_if(sx + 6, sy - 1, GREY[4], BELL)
    c.outline()
    # A few sparks of light round it: it glows a little.
    rng = random.Random(step * 13 + 2)
    placed = 0
    while placed < 2:
        x, y = rng.randint(1, 26), rng.randint(1, 24)
        near = any(c.get(x + dx, y + dy)[3] for dx in range(-4, 5) for dy in range(-4, 5))
        if near and all(c.get(x + dx, y + dy)[3] == 0 for dx in (-2, -1, 0, 1, 2)
                        for dy in (-2, -1, 0, 1, 2)):
            c.put(x, y, CORAL[2] if placed % 2 else GREY[4])
            placed += 1
    return c.img


def make_jelly():
    return sheet([jelly_frame(i) for i in range(4)])


# --- Checks, preview and main ------------------------------------------------


def palette():
    colours = set()
    with open(PALETTE_FILE, encoding="utf-8") as f:
        for line in f:
            parts = line.split()
            if len(parts) >= 3 and all(p.isdigit() for p in parts[:3]):
                colours.add(tuple(int(p) for p in parts[:3]))
    return colours


def check(name, img, allowed):
    for x, y, (r, g, b, a) in ((x, y, img.getpixel((x, y))) for y in range(img.height)
                               for x in range(img.width)):
        assert a in (0, 255), "%s: pixel %d,%d is half see-through" % (name, x, y)
        if a:
            assert (r, g, b) in allowed, "%s: colour %s at %d,%d is not in the palette" % (
                name, (r, g, b), x, y)


def preview(sheets, path):
    """Every sheet at 4x on mid-grey, each frame on its own shade of grey,
    with the file name above it."""
    scale, pad = 4, 10
    font = ImageFont.load_default()
    rows = []
    for name, img, fw in sheets:
        big = img.resize((img.width * scale, img.height * scale), Image.Resampling.NEAREST)
        rows.append((name, big, fw * scale))
    width = max(b.width for _, b, _ in rows) + pad * 2
    height = sum(b.height + 18 + pad for _, b, _ in rows) + pad
    out = Image.new("RGBA", (width, height), (128, 128, 128, 255))
    d = ImageDraw.Draw(out)
    y = pad
    for name, big, fw in rows:
        d.text((pad, y), name, fill=(255, 255, 255, 255), font=font)
        y += 16
        for i in range(big.width // fw):
            shade_ = (120, 120, 120, 255) if i % 2 == 0 else (136, 136, 136, 255)
            d.rectangle([pad + i * fw, y, pad + (i + 1) * fw - 1, y + big.height - 1], fill=shade_)
        out.alpha_composite(big, (pad, y))
        y += big.height + pad
    out.save(path)


def main():
    args = sys.argv[1:]
    preview_path = None
    if "--preview" in args:
        preview_path = args[args.index("--preview") + 1]
    sheets = [
        ("sand_crab.png", make_crab(), 48),
        ("gull.png", make_gull(), 40),
        ("snapjaw.png", make_snapjaw(), 40),
        ("jungle_toad.png", make_toad(), 40),
        ("burrowing_vine.png", make_vine(), 52),
        ("jellyfish.png", make_jelly(), 28),
    ]
    allowed = palette()
    for name, img, _ in sheets:
        check(name, img, allowed)
    for name, img, _ in sheets:
        path = os.path.join(ROOT, "assets", "sprites", "enemies", name)
        img.save(path)
        print("Wrote assets/sprites/enemies/" + name)
    if preview_path:
        preview(sheets, preview_path)
        print("Wrote the preview " + preview_path)


if __name__ == "__main__":
    main()
