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

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import (CORAL, GRASS, GREY, INK, JUNGLE, ORANGE, PURPLE,  # noqa: E402
                        RED, SAND, SHALLOW, WOOD, YELLOW)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
PALETTE_FILE = os.path.join(ROOT, "raw_assets", "palette", "starfall_palette.gpl")
CLEAR = (0, 0, 0, 0)
LIGHT = (-0.55, -0.8)  # where the light comes from: the top left
BAYER = ((0, 2), (3, 1))  # a 2 x 2 pattern for dithering between two shades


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
             bias=0.0, dither=False, light=LIGHT):
        """Paints the shape (an "L" mask, white inside) with the ramp.

        style: "ball" lights it like a ball filling its bounding box (or box);
        "edge" gives it a light top-left rim and a dark bottom-right rim;
        "column" lights each row like a cylinder standing up; "flat" fills
        it with one shade (bias moves it up or down the ramp).
        ring: a colour to draw a one-pixel line round the part over what is
        already there. cast: darken what is just below and right of it."""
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
        colours = shade(pts, inside, ramp, style, box, bias, dither, light, self.w, self.h)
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


def shade(pts, inside, ramp, style, box, bias, dither, light, w, h):
    """The colour of every point of a part (see Canvas.part)."""
    n = len(ramp)
    lx, ly = light

    def filled(x, y):
        return 0 <= x < w and 0 <= y < h and inside[x, y] > 127

    if box is None:
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        box = (min(xs), min(ys), max(xs), max(ys))
    cx, cy = (box[0] + box[2] + 1) / 2, (box[1] + box[3] + 1) / 2
    rx, ry = max((box[2] - box[0] + 1) / 2, 1), max((box[3] - box[1] + 1) / 2, 1)
    rows = {}
    if style == "column":
        for x, y in pts:
            lo, hi = rows.get(y, (x, x))
            rows[y] = (min(lo, x), max(hi, x))
    out = []
    for x, y in pts:
        if style in ("ball", "column"):
            if style == "column":
                lo, hi = rows[y]
                nx = (x + 0.5 - (lo + hi + 1) / 2) / max((hi - lo + 1) / 2, 1)
                ny = -0.25
            else:
                nx = (x + 0.5 - cx) / rx
                ny = (y + 0.5 - cy) / ry
            d = nx * nx + ny * ny
            nz = math.sqrt(max(0.0, 1.0 - d))
            lum = -(nx * lx + ny * ly) * 0.75 + nz * 0.45 + bias
            v = (lum + 0.35) / 1.25 * n
        elif style == "edge":
            level = n - 2
            if not filled(x - 1, y - 1) or not filled(x, y - 1):
                level = n - 1
            if not filled(x + 2, y + 2) or not filled(x, y + 2):
                level = n - 3
            if not filled(x + 1, y + 1) or not filled(x, y + 1):
                level = n - 4
            v = level + 0.5 + bias
        else:
            v = n - 2 + 0.5 + bias
        if dither:
            k = int(math.floor(v + (BAYER[y % 2][x % 2] + 0.5) / 4 - 0.5))
        else:
            k = int(math.floor(v))
        out.append(ramp[max(0, min(n - 1, k))])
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


def curve(draw, pts, width):
    """A thick line through the points, with round joints."""
    for a, b in zip(pts, pts[1:]):
        tapered(draw, a, b, width, width)


def mirror(img):
    return img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def shifted(mask, dx, dy):
    out = Image.new("L", mask.size, 0)
    out.paste(mask, (dx, dy))
    return out


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), CLEAR)
    for i, frame in enumerate(frames):
        out.paste(frame, (i * w, 0))
    return out


# --- Sand crab ---------------------------------------------------------------

CRAB_SHELL = [RED[0], RED[1], RED[2], ORANGE[1], ORANGE[2]]
CRAB_FRONT = [RED[0], RED[1], RED[2], RED[3]]
CRAB_LEG = [RED[0], RED[1], RED[2], ORANGE[1]]
CRAB_BELLY = [SAND[0], SAND[1], SAND[2], SAND[3]]
CRAB_EYE = [GREY[1], GREY[2], GREY[3], GREY[4]]
CRAB_EDGE = INK[0]
# The legs of the left side, back to front: hip, knee, tip of the foot.
CRAB_LEGS = (((14, 19), (5, 16), (3, 32)),
             ((15, 22), (7, 21), (6, 34)),
             ((17, 25), (11, 26), (11, 34)))


def crab_claw(c, side, dy):
    """The big claw on one side (-1 left, 1 right), raised, pincer up."""
    def fx(m):
        return m if side < 0 else mirror(m)

    m, d = c.mask()
    tapered(d, (14, 19 + dy), (8, 14 + dy), 5, 4)  # the arm
    c.part(fx(m), CRAB_LEG, style="edge", ring=CRAB_EDGE)
    m, d = c.mask()
    d.ellipse([1, 5 + dy, 12, 16 + dy], fill=255)  # the hand
    c.part(fx(m), CRAB_SHELL, ring=CRAB_EDGE)
    m, d = c.mask()
    tapered(d, (3, 8 + dy), (4, 1 + dy), 4, 2)  # the fixed finger
    tapered(d, (10, 8 + dy), (8, 2 + dy), 4, 2)  # the moving finger
    c.part(fx(m), CRAB_SHELL, style="edge", ring=CRAB_EDGE)
    for x, y, col in ((4, 1, SAND[4]), (4, 2, ORANGE[2]), (8, 2, SAND[4]), (8, 3, ORANGE[2]),
                      (5, 5, SAND[3]), (7, 5, SAND[3]), (3, 9, YELLOW[1]), (4, 8, ORANGE[2])):
        c.put(x if side < 0 else c.w - 1 - x, y + dy, col)


def crab_frame(step):
    w, h = 48, 36
    c = Canvas(w, h, CRAB_EDGE)
    bob = (0, -1, 0, -1)[step]
    lifted = {0: set(), 1: {("l", 0), ("l", 2), ("r", 1)}, 2: set(),
              3: {("r", 0), ("r", 2), ("l", 1)}}[step]
    claw_dy = {0: (0, 0), 1: (-1, 1), 2: (0, 0), 3: (1, -1)}[step]
    # Legs, back to front, both sides.
    for i, (hip, knee, tip) in enumerate(CRAB_LEGS):
        for side in ("l", "r"):
            up = 2 if (side, i) in lifted else 0
            m, d = c.mask()
            tapered(d, (hip[0], hip[1] + bob), (knee[0], knee[1] + bob - up), 4, 3)
            tapered(d, (knee[0], knee[1] + bob - up), (tip[0] + (1 if up else 0), tip[1] - up), 3, 1)
            c.part(m if side == "l" else mirror(m), CRAB_LEG, style="edge", ring=CRAB_EDGE)
    # The pale underside, peeking out below the shell.
    m, d = c.mask()
    d.ellipse([14, 20 + bob, 33, 30 + bob], fill=255)
    c.part(m, CRAB_BELLY, ring=CRAB_EDGE)
    # The shell: its front face, then the top over it.
    m, d = c.mask()
    d.ellipse([9, 10 + bob, 38, 28 + bob], fill=255)
    c.part(m, CRAB_FRONT, ring=CRAB_EDGE)
    m, d = c.mask()
    d.ellipse([9, 9 + bob, 38, 24 + bob], fill=255)
    for side in (-1, 1):  # little points on the rim
        for x, y in ((8, 15), (9, 19)):
            px = x if side < 0 else w - 1 - x
            d.polygon([(px, y + bob), (px + 3 * -side, y - 2 + bob), (px + 3 * -side, y + 2 + bob)],
                      fill=255)
    c.part(m, CRAB_SHELL, box=(9, 7 + bob, 38, 26 + bob))
    # A lighter crest and bumps on the top, a highlight at the top left.
    for x, y in ((15, 13), (16, 12), (17, 12), (18, 11), (19, 11), (20, 11), (14, 14)):
        c.put_if(x, y + bob, YELLOW[1], CRAB_SHELL)
    for x, y in ((25, 13), (29, 14), (22, 16), (32, 17), (27, 18), (18, 17)):
        c.put_if(x, y + bob, ORANGE[2], CRAB_SHELL)
        c.put_if(x + 1, y + 1 + bob, RED[1], CRAB_SHELL)
    # The mouth on the front face: a little frown.
    for x, y in ((21, 25), (22, 24), (23, 24), (24, 24), (25, 24), (26, 25)):
        c.put(x, y + bob, RED[0])
    c.put(23, 25 + bob, RED[3])
    c.put(24, 25 + bob, RED[3])
    # Eyes on stalks, angry lids slanting down to the middle.
    for side in (-1, 1):
        def ex(x):
            return x if side < 0 else w - 1 - x
        m, d = c.mask()
        tapered(d, (ex(20), 12 + bob), (ex(19), 6 + bob), 2, 2)
        c.part(m, CRAB_LEG, style="edge", ring=CRAB_EDGE)
        m, d = c.mask()
        d.ellipse([ex(17) if side < 0 else ex(21), 1 + bob, ex(21) if side < 0 else ex(17),
                   6 + bob], fill=255)
        c.part(m, CRAB_EYE, ring=CRAB_EDGE)
        for x, y in ((19, 3), (19, 4), (20, 4), (20, 5), (19, 5)):
            c.put(ex(x), y + bob, INK[0])
        c.put(ex(19), 3 + bob, GREY[4])
        for x in (17, 18, 19):  # the lid
            c.put(ex(x), 1 + bob, RED[1])
        c.put(ex(20), 2 + bob, RED[1])
        c.put(ex(21), 2 + bob, RED[1])
        c.put(ex(20), 1 + bob, RED[0])
        c.put(ex(21), 1 + bob, RED[0])
    # The claws, in front of everything.
    crab_claw(c, -1, claw_dy[0] + bob)
    crab_claw(c, 1, claw_dy[1] + bob)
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

# Wing shapes (outline points) for each pose; the tip is the dark part.
GULL_WINGS = {
    "up": {
        "near": [(14, 13), (14, 8), (17, 3), (22, 0), (30, 0), (27, 3), (25, 7), (24, 13)],
        "near_tip": [(22, 0), (30, 0), (27, 3), (23, 4), (21, 2)],
        "far": [(19, 12), (20, 7), (24, 3), (29, 1), (35, 2), (31, 5), (28, 9), (27, 12)],
        "far_tip": [(29, 1), (35, 2), (31, 5), (28, 5), (28, 2)],
    },
    "down": {
        "near": [(13, 14), (24, 14), (25, 17), (23, 21), (20, 27), (16, 26), (13, 21), (11, 17)],
        "near_tip": [(23, 21), (20, 27), (16, 26), (15, 23), (19, 22)],
        "far": [(22, 15), (29, 15), (30, 19), (28, 24), (25, 25), (23, 20)],
        "far_tip": [(28, 21), (28, 24), (25, 25), (25, 22)],
    },
    "dive": {
        "near": [(13, 13), (19, 9), (27, 6), (38, 2), (35, 6), (27, 11), (20, 15), (14, 16)],
        "near_tip": [(31, 4), (38, 2), (35, 6), (30, 8)],
        "far": [(16, 10), (24, 5), (33, 1), (37, 0), (34, 4), (25, 9), (18, 12)],
        "far_tip": [(31, 2), (37, 0), (34, 4), (30, 5)],
    },
}


def gull_frame(pose):
    w, h = 40, 28
    c = Canvas(w, h, GULL_EDGE)
    wings = GULL_WINGS[pose]
    dive = pose == "dive"
    # The far wing, behind the body.
    m, d = c.mask()
    d.polygon(wings["far"], fill=255)
    c.part(m, GULL_FAR, style="edge", ring=GULL_EDGE)
    m, d = c.mask()
    d.polygon(wings["far_tip"], fill=255)
    c.part(m, GULL_TIP, style="flat")
    if not dive:
        # Orange feet hanging under the body.
        for fx in (21, 24):
            m, d = c.mask()
            tapered(d, (fx, 19), (fx + 1, 22), 2, 2)
            d.polygon([(fx - 1, 22), (fx + 3, 22), (fx + 2, 24)], fill=255)
            c.part(m, GULL_FEET, style="edge", ring=GULL_EDGE)
    # The tail, then the body and the head.
    m, d = c.mask()
    if dive:
        d.polygon([(26, 13), (35, 14), (36, 17), (27, 18)], fill=255)
    else:
        d.polygon([(26, 13), (35, 13), (36, 16), (27, 19)], fill=255)
    c.part(m, GULL_WING, style="edge", ring=GULL_EDGE)
    for x, y in ((34, 14), (35, 14), (35, 15)) if not dive else ((34, 15), (35, 15), (35, 16)):
        c.put(x, y, GULL_TIP[1])
    m, d = c.mask()
    if dive:
        oval(d, 20, 15, 10, 4.5, angle=-12)
    else:
        oval(d, 20.5, 15.5, 10, 5)
    c.part(m, GULL_BODY, ring=GULL_EDGE)
    m, d = c.mask()
    head = (8.5, 14.5) if dive else (10, 9.5)
    oval(d, head[0], head[1], 5, 4.5)
    c.part(m, GULL_BODY, ring=GULL_EDGE)
    hx, hy = int(head[0]), int(head[1])
    # The beak: yellow, hooked, with a red spot.
    m, d = c.mask()
    if dive:
        d.polygon([(4, 14), (0, 16), (1, 17), (4, 17)], fill=255)
    else:
        d.polygon([(6, 9), (1, 10), (1, 11), (2, 12), (6, 12)], fill=255)
    c.part(m, GULL_BEAK, style="edge", ring=GULL_EDGE)
    if dive:
        c.put(1, 17, RED[2])
    else:
        c.put(2, 12, RED[2])
        c.put(1, 12, ORANGE[0])
    # The eye.
    if dive:
        for x, y in ((6, 12), (7, 12), (6, 13), (7, 13)):
            c.put(x, y, RED[2])
        c.put(6, 12, YELLOW[1])
        c.put(7, 13, RED[1])
        for x, y in ((5, 11), (6, 11), (7, 10), (8, 10)):  # the angry brow
            c.put(x, y, INK[1])
        c.put(8, 12, RED[3])
        c.put(5, 13, RED[3])
    else:
        c.put(hx - 2, hy - 2, INK[0])
        c.put(hx - 2, hy - 1, INK[0])
        c.put(hx - 1, hy - 1, INK[0])
        c.put(hx - 1, hy - 2, GREY[4])
        c.put(hx - 3, hy - 3, GREY[1])
        c.put(hx - 2, hy - 3, GREY[1])
        c.put(hx - 1, hy - 3, GREY[1])
    # The near wing, over the body.
    m, d = c.mask()
    d.polygon(wings["near"], fill=255)
    c.part(m, GULL_WING, style="edge", ring=GULL_EDGE)
    m, d = c.mask()
    d.polygon(wings["near_tip"], fill=255)
    c.part(m, GULL_TIP, style="edge")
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


def snapjaw_base(c):
    """The leaves at the foot and the thick stem: the same in both frames."""
    w = c.w
    for flip in (False, True):
        m, d = c.mask()
        oval(d, 10.5, 38.5, 9, 3.5, angle=-14)
        c.part(m if not flip else mirror(m), SNAP_LEAF, ring=SNAP_EDGE)
        m, d = c.mask()
        oval(d, 13, 41, 6, 2.5, angle=22)
        c.part(m if not flip else mirror(m), SNAP_LEAF, ring=SNAP_EDGE)
    for x0 in (4, 7, 10, 13):  # leaf veins
        c.put_if(x0, 39 - (x0 - 4) // 4, JUNGLE[1], SNAP_LEAF[2:])
        c.put_if(w - 1 - x0, 39 - (x0 - 4) // 4, JUNGLE[1], SNAP_LEAF[2:])
    m, d = c.mask()
    d.polygon([(16, 43), (23, 43), (22, 36), (22, 28), (17, 28), (17, 36)], fill=255)
    c.part(m, SNAP_STEM, style="column", ring=SNAP_EDGE)
    for y in (33, 38):  # rings round the stem
        for x in range(17, 23):
            c.put_if(x, y, JUNGLE[1], SNAP_STEM[1:])


def snapjaw_frame(step):
    w, h = 40, 44
    c = Canvas(w, h, SNAP_EDGE)
    snapjaw_base(c)
    # Two little leaves sprouting from the top of the head.
    top = 3 if step == 0 else 0
    for flip in (False, True):
        m, d = c.mask()
        oval(d, 16, top + 2, 4, 2, angle=30)
        c.part(m if not flip else mirror(m), SNAP_LEAF, ring=SNAP_EDGE)
    if step == 0:
        m, d = c.mask()
        d.ellipse([5, 4, 34, 31], fill=255)
        c.part(m, SNAP_HEAD, ring=SNAP_EDGE)
        # Darker veins running down to the mouth, light speckles.
        for x0 in (10, 15, 24, 29):
            for y in range(8, 18):
                x = x0 + (x0 - 19.5) * (y - 8) / 30
                c.put_if(int(x), y, GRASS[1], SNAP_HEAD[2:])
        for x, y in ((11, 9), (13, 7), (17, 6), (9, 13), (22, 8), (27, 10), (31, 15)):
            c.put_if(x, y, GRASS[4], SNAP_HEAD[1:])
            c.put_if(x + 1, y, YELLOW[1], SNAP_HEAD[3:])
        # The lips: a wide toothy grin across the head.
        seam = [(x, 19 + round(3 * (1 - ((x - 19.5) / 13.5) ** 2))) for x in range(6, 34)]
        for x, y in seam:
            c.put_if(x, y - 1, CORAL[1], SNAP_HEAD + SNAP_LIP)
            c.put(x, y, RED[0])
            c.put_if(x, y + 1, CORAL[0], SNAP_HEAD + SNAP_LIP)
            c.put_if(x, y + 2, RED[1], SNAP_HEAD)
        for i, (x, y) in enumerate(seam[2:-2]):
            if i % 3 == 0:
                c.put(x, y, GREY[4])
                c.put(x, y + 1, GREY[2])
            elif i % 3 == 1:
                c.put(x, y, GREY[3])
        for x, y in seam[:2] + seam[-2:]:
            c.put_if(x, y - 1, CORAL[0], [CORAL[1]])
    else:
        m, d = c.mask()
        d.ellipse([3, 0, 36, 34], fill=255)
        c.part(m, SNAP_HEAD, ring=SNAP_EDGE)
        for x, y in ((10, 4), (13, 2), (17, 2), (25, 3), (29, 5), (7, 8)):
            c.put_if(x, y, GRASS[4], SNAP_HEAD[1:])
        # The mouth gaping open: pink lips, then the glowing throat.
        m, d = c.mask()
        pts = []
        for i in range(25):
            t = math.pi * i / 24
            pts.append((19.5 - 15 * math.cos(t), 17.5 - 12 * math.sin(t) ** 0.8))
        for i in range(25):
            t = math.pi * i / 24
            pts.append((19.5 + 15 * math.cos(t), 17.5 + 13 * math.sin(t) ** 0.8))
        d.polygon(pts, fill=255)
        c.part(m, SNAP_LIP, style="edge", ring=RED[0])
        m, d = c.mask()
        d.ellipse([9, 9, 30, 28], fill=255)
        c.part(m, SNAP_THROAT, box=(7, 7, 32, 30), light=(0.0, 0.0), bias=0.15)
        # Rows of teeth along the top and bottom of the mouth.
        for x in range(9, 31, 3):
            ty = int(17.5 - 12 * math.sin(math.acos((x + 0.5 - 19.5) / 15.5)) ** 0.8) + 1
            by = int(17.5 + 13 * math.sin(math.acos((x + 0.5 - 19.5) / 15.5)) ** 0.8) - 1
            c.put(x, ty, GREY[4])
            c.put(x, ty + 1, GREY[3])
            c.put(x + 1, ty, GREY[2])
            c.put(x + 1, by, GREY[3])
            c.put(x + 1, by - 1, GREY[4])
            c.put(x, by, GREY[2])
        for x, y in ((18, 15), (19, 15), (20, 16), (18, 16)):
            c.put(x, y, YELLOW[1])
    c.outline()
    return c.img


def make_snapjaw():
    return sheet([snapjaw_frame(i) for i in range(2)])


# --- Jungle toad -------------------------------------------------------------

TOAD_SKIN = [JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0], SHALLOW[1]]
TOAD_DARK = [JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0]]
TOAD_BELLY = [ORANGE[0], ORANGE[2], YELLOW[0], YELLOW[1]]
TOAD_THROAT = [RED[1], RED[2], RED[3], CORAL[2]]
TOAD_EYE = [ORANGE[0], ORANGE[1], YELLOW[0], YELLOW[1]]
TOAD_EDGE = INK[0]


def toad_eye(c, cx, cy, narrow=False, far=False):
    """A bulging eye: a skin bump with a golden eye and a slit pupil."""
    m, d = c.mask()
    d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=255)
    c.part(m, TOAD_DARK if far else TOAD_SKIN, ring=TOAD_EDGE)
    m, d = c.mask()
    d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=255)
    c.part(m, TOAD_EYE, ring=TOAD_EDGE)
    c.put(cx - 1, cy, INK[0])
    c.put(cx, cy, INK[0])
    c.put(cx + 1, cy, INK[0])
    c.put(cx - 1, cy - 1, GREY[4])
    if narrow:  # the lid pulled down over the top half
        for x in range(cx - 2, cx + 3):
            c.put(x, cy - 2, TOAD_SKIN[2])
            c.put(x, cy - 1, TOAD_SKIN[1] if x != cx - 2 else TOAD_SKIN[2])
        c.put(cx + 2, cy - 1, TOAD_SKIN[2])
        c.put(cx - 1, cy, INK[0])


def toad_spots(c, spots):
    for x, y, r in spots:
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                if dx * dx + dy * dy <= r * r + r:
                    low = dy > 0 or dx > 0
                    c.put_if(x + dx, y + dy, ORANGE[0] if low else ORANGE[1], TOAD_SKIN)
        c.put_if(x - r + 1 if r else x, y - r + 1 if r else y, ORANGE[2], [ORANGE[1]])


def toad_toes(c, x, y, colour=YELLOW[0]):
    for dx in (-2, 0, 2):
        c.put(x + dx, y, colour)
    c.put(x - 1, y, TOAD_SKIN[1])
    c.put(x + 1, y, TOAD_SKIN[1])


def toad_frame(pose):
    w, h = 40, 32
    c = Canvas(w, h, TOAD_EDGE)
    if pose == "sit":
        body, thigh, belly = (7, 10, 32, 28), (22, 16, 35, 29), (5, 16, 21, 29)
        eyes = ((19, 7), (12, 8))
        mouth_y, foot_y = 18, 30
    elif pose == "crouch":
        body, thigh, belly = (5, 14, 33, 29), (23, 19, 37, 30), (4, 19, 20, 30)
        eyes = ((18, 11), (11, 12))
        mouth_y, foot_y = 21, 30
    else:
        body, thigh, belly = None, None, None
        eyes = ((16, 4), (10, 6))
        mouth_y, foot_y = 13, 0
    if pose != "leap":
        # The far front leg and the far eye, behind the body.
        m, d = c.mask()
        tapered(d, (15, body[3] - 4), (15, foot_y), 3, 3)
        c.part(m, TOAD_DARK, style="edge", ring=TOAD_EDGE)
        toad_eye(c, eyes[0][0], eyes[0][1], narrow=pose == "crouch", far=True)
        # The big back leg folded under the body, its foot along the ground.
        m, d = c.mask()
        d.polygon([(thigh[0] - 3, foot_y - 2), (thigh[2] + 1, foot_y - 2),
                   (thigh[2] + 1, foot_y), (thigh[0] - 5, foot_y)], fill=255)
        c.part(m, TOAD_DARK, style="edge", ring=TOAD_EDGE)
        m, d = c.mask()
        d.ellipse(body, fill=255)
        c.part(m, TOAD_SKIN, ring=TOAD_EDGE)
        m, d = c.mask()
        d.ellipse(belly, fill=255)
        c.part(m, TOAD_THROAT if pose == "crouch" else TOAD_BELLY, ring=None,
               box=(belly[0] - 4, belly[1] - 4, belly[2], belly[3]))
        m, d = c.mask()
        d.ellipse(thigh, fill=255)
        c.part(m, TOAD_SKIN, ring=TOAD_EDGE, cast=True)
        toad_toes(c, thigh[0] - 4, foot_y)
        # The near front leg.
        m, d = c.mask()
        tapered(d, (11, body[3] - 6), (10, foot_y), 4, 3)
        c.part(m, TOAD_SKIN, style="edge", ring=TOAD_EDGE)
        toad_toes(c, 10, foot_y)
        spots = ((16, body[1] + 3, 1), (23, body[1] + 2, 2), (28, body[1] + 6, 1),
                 (20, body[1] + 7, 1), (29, thigh[1] + 4, 1), (26, thigh[1] + 7, 1))
        x0 = body[0]
    else:
        # Stretched out in the air: front legs reaching, back legs kicked out.
        m, d = c.mask()
        tapered(d, (26, 15), (33, 22), 5, 3)
        tapered(d, (33, 22), (38, 25), 3, 2)
        c.part(m, TOAD_DARK, style="edge", ring=TOAD_EDGE)
        toad_toes(c, 37, 26)
        toad_eye(c, eyes[0][0], eyes[0][1], far=True)
        m, d = c.mask()
        tapered(d, (14, 15), (8, 21), 3, 3)
        c.part(m, TOAD_DARK, style="edge", ring=TOAD_EDGE)
        m, d = c.mask()
        oval(d, 18, 11, 12, 7, angle=-12)
        c.part(m, TOAD_SKIN, ring=TOAD_EDGE)
        m, d = c.mask()
        oval(d, 14, 15, 9, 3.5, angle=-12)
        c.part(m, TOAD_BELLY, ring=None)
        m, d = c.mask()
        oval(d, 27, 14, 5, 4, angle=20)
        c.part(m, TOAD_SKIN, ring=TOAD_EDGE, cast=True)
        m, d = c.mask()
        tapered(d, (29, 17), (35, 25), 4, 3)
        tapered(d, (35, 25), (39, 28), 3, 2)
        c.part(m, TOAD_SKIN, style="edge", ring=TOAD_EDGE)
        toad_toes(c, 38, 29)
        m, d = c.mask()
        tapered(d, (12, 15), (5, 19), 4, 3)
        c.part(m, TOAD_SKIN, style="edge", ring=TOAD_EDGE)
        toad_toes(c, 4, 20)
        spots = ((17, 6, 1), (23, 6, 2), (27, 10, 1), (20, 10, 1), (28, 13, 1))
        x0 = 6
    toad_spots(c, spots)
    # The wide mouth and a nostril.
    for x in range(x0 + 1, x0 + 11):
        y = mouth_y + (1 if x > x0 + 8 else 0) - (1 if pose == "leap" and x < x0 + 5 else 0)
        c.put_if(x, y, TOAD_SKIN[0], TOAD_SKIN + TOAD_BELLY + TOAD_THROAT)
    c.put_if(x0 + 2, mouth_y - 4, TOAD_SKIN[0], TOAD_SKIN)
    toad_eye(c, eyes[1][0], eyes[1][1], narrow=pose == "crouch")
    c.outline()
    return c.img


def make_toad():
    return sheet([toad_frame(p) for p in ("sit", "crouch", "leap")])


# --- Burrowing vine ----------------------------------------------------------

VINE = [JUNGLE[0], JUNGLE[1], GRASS[1], GRASS[2], GRASS[3]]
VINE_LEAF = [GRASS[0], GRASS[1], GRASS[2], GRASS[3], GRASS[4]]
VINE_THORN = [WOOD[1], SAND[2], SAND[4]]
DIRT = [WOOD[0], WOOD[1], WOOD[2], WOOD[3], SAND[2]]
PETAL = [PURPLE[0], PURPLE[1], PURPLE[2], CORAL[1], CORAL[2]]
VINE_GLOW = [PURPLE[1], PURPLE[2], CORAL[1], PURPLE[3], CORAL[2], GREY[4]]
VINE_EDGE = INK[0]


def vine_x(y):
    """The middle of the vine at row y: a gentle S curve."""
    return 25.5 + 3.5 * math.sin((54 - y) / 9.0)


def vine_stalk(c, top, bottom=55):
    m, d = c.mask()
    pts = [(vine_x(y), y) for y in range(bottom, top - 1, -2)]
    for i, (x, y) in enumerate(pts):
        r = 4.5 - 1.5 * i / max(len(pts) - 1, 1)
        d.ellipse([x - r, y - r, x + r - 1, y + r - 1], fill=255)
    c.part(m, VINE, style="column", ring=VINE_EDGE)
    # Twisting stripes and thorns.
    for y in range(top + 2, bottom, 6):
        x = vine_x(y)
        for k in range(4):
            c.put_if(int(x - 2 + k), y + k // 2, JUNGLE[1], VINE[2:])
    for i, y in enumerate(range(top + 4, bottom - 2, 5)):
        side = -1 if i % 2 == 0 else 1
        r = 4 - 1.5 * (bottom - y) / max(bottom - top, 1)
        bx = int(vine_x(y) + side * (r + 0.5))
        c.put(bx, y, VINE_THORN[1])
        c.put(bx + side, y - 1, VINE_THORN[2])
        c.put(bx, y + 1, VINE_THORN[0])


def vine_mound(c, box, hole=True):
    m, d = c.mask()
    d.ellipse(box, fill=255)
    c.part(m, DIRT, ring=VINE_EDGE)
    rng = random.Random(box[0] * 7 + box[1])
    for _ in range(14):  # clods and pebbles
        x = rng.randint(box[0] + 3, box[2] - 3)
        y = rng.randint(box[1] + 2, box[3] - 2)
        if c.get(x, y) in DIRT[1:] and c.get(x + 1, y + 1) in DIRT:
            c.put(x, y, DIRT[3] if x < 26 else DIRT[2])
            c.put(x + 1, y + 1, DIRT[0] if x > 26 else DIRT[1])


def vine_bud(c, cy, peek=False):
    """The closed head: green sepals round a purple bud with a toothy seam."""
    cx = 25.5
    m, d = c.mask()
    oval(d, cx, cy, 8.5, 9)
    d.polygon([(cx - 6, cy - 5), (cx, cy - 15), (cx + 6, cy - 5)], fill=255)
    c.part(m, PETAL, ring=VINE_EDGE, box=(int(cx - 9), int(cy - 14), int(cx + 9), int(cy + 9)))
    for k in range(-13, 6):  # the seam where the petals meet, with teeth
        y = int(cy + k)
        c.put_if(int(cx), y, PURPLE[0], PETAL)
        if k % 3 == 0 and k > -11:
            c.put(int(cx) - 1, y, GREY[4])
            c.put(int(cx) + 1, y + 1, GREY[3])
    for side in (-1, 1):  # the sepals wrapped round it
        m, d = c.mask()
        d.polygon([(cx + side * 1, cy + 9), (cx + side * 10, cy + 2), (cx + side * 8, cy - 6),
                   (cx + side * 5, cy + 1)], fill=255)
        c.part(m, VINE_LEAF, ring=VINE_EDGE)
    m, d = c.mask()
    d.polygon([(cx - 4, cy + 9), (cx + 4, cy + 9), (cx + 1, cy + 2), (cx - 1, cy + 2)], fill=255)
    c.part(m, VINE_LEAF, ring=VINE_EDGE)


def vine_flower(c, cy):
    """The open head: petals spread round a glowing mouth."""
    cx = 25.5
    for k in range(5):  # sepals behind
        a = -90 + 36 + 72 * k
        m, d = c.mask()
        oval(d, cx + 11 * math.cos(math.radians(a)), cy + 11 * math.sin(math.radians(a)),
             6, 2, angle=a)
        c.part(m, VINE_LEAF, ring=VINE_EDGE)
    for k in range(5):
        a = -90 + 72 * k
        m, d = c.mask()
        oval(d, cx + 10 * math.cos(math.radians(a)), cy + 10 * math.sin(math.radians(a)),
             7.5, 5, angle=a)
        c.part(m, PETAL, ring=VINE_EDGE)
    m, d = c.mask()
    d.ellipse([cx - 7, cy - 7, cx + 6, cy + 6], fill=255)
    c.part(m, [PURPLE[0], PURPLE[1]], style="flat", bias=-1, ring=VINE_EDGE)
    m, d = c.mask()
    d.ellipse([cx - 5, cy - 5, cx + 4, cy + 4], fill=255)
    c.part(m, VINE_GLOW, light=(0, 0), bias=0.1)
    for k in range(8):  # teeth round the mouth
        a = math.radians(22.5 + 45 * k)
        c.put(int(cx + 6.5 * math.cos(a)), int(cy + 6.5 * math.sin(a)), GREY[4])


def vine_frame(step):
    w, h = 52, 60
    c = Canvas(w, h, VINE_EDGE)
    if step == 0:
        vine_mound(c, (13, 50, 38, 59))
        for x, y, r in ((18, 51, 3), (24, 49, 4), (31, 51, 3)):
            m, d = c.mask()
            d.ellipse([x - r, y - r + 2, x + r, y + r], fill=255)
            c.part(m, DIRT, ring=VINE_EDGE)
        m, d = c.mask()
        d.polygon([(26, 49), (29, 42), (32, 41), (31, 46), (28, 50)], fill=255)
        c.part(m, VINE_LEAF, ring=VINE_EDGE)
        c.put(29, 46, GRASS[1])
        c.put(30, 44, GRASS[1])
    elif step == 1:
        vine_stalk(c, 40, 54)
        vine_bud(c, 34)
        vine_mound(c, (10, 49, 41, 59))
        for x, y, s in ((8, 40, 2), (12, 33, 1), (41, 37, 2), (38, 30, 1), (5, 47, 1),
                        (45, 45, 1), (17, 28, 1), (35, 24, 1)):
            m, d = c.mask()
            d.rectangle([x, y, x + s, y + s], fill=255)
            c.part(m, DIRT, style="edge", ring=VINE_EDGE)
    else:
        vine_stalk(c, 22, 55)
        for side, y in ((-1, 42), (1, 33)):  # leaves on the vine
            m, d = c.mask()
            x = vine_x(y) + side * 7
            oval(d, x, y - 2, 5.5, 2.5, angle=-25 * side)
            c.part(m, VINE_LEAF, ring=VINE_EDGE)
            c.put_if(int(x - side * 2), y - 2, GRASS[1], VINE_LEAF[2:])
            c.put_if(int(x), y - 2, GRASS[1], VINE_LEAF[2:])
        if step == 2:
            vine_bud(c, 17)
        else:
            vine_flower(c, 15)
        vine_mound(c, (9, 50, 42, 59))
    c.outline()
    return c.img


def make_vine():
    return sheet([vine_frame(i) for i in range(4)])


# --- Jellyfish ---------------------------------------------------------------

BELL = [PURPLE[1], PURPLE[2], CORAL[1], PURPLE[3], CORAL[2], GREY[3]]
JELLY_ARM = [PURPLE[1], CORAL[0], CORAL[1], CORAL[2]]
JELLY_EDGE = PURPLE[0]
# Per frame: bell half-width, top row, bottom row, squeeze, tentacle sway phase.
JELLY_POSES = ((11.5, 5, 18, 0.0, 0.0), (10.0, 4, 18, 0.15, 1.6),
               (8.5, 3, 19, 0.3, 3.1), (10.0, 4, 18, 0.15, 4.7))


def jelly_frame(step):
    w, h = 28, 40
    c = Canvas(w, h, JELLY_EDGE)
    half, top, bottom, squeeze, phase = JELLY_POSES[step]
    cx = 13.5
    # Thin tentacles from the rim, swaying, ending on row 38.
    for i, x0 in enumerate((-0.8, -0.45, 0.45, 0.8)):
        m, d = c.mask()
        start = (cx + x0 * half * (1 - squeeze * 0.6), bottom)
        pts = []
        for y in range(bottom, 39):
            t = (y - bottom) / (38 - bottom)
            x = start[0] + math.sin(phase + t * 4 + i) * 2.0 * t + x0 * 2 * t
            pts.append((x, y))
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            d.line([(x1, y1), (x2, y2)], fill=255)
        c.part(m, [PURPLE[2], PURPLE[3]], style="flat", edge=PURPLE[1])
        for j, (x, y) in enumerate(pts):
            if j % 3 == 1:
                c.put_if(int(x), y, CORAL[2], [PURPLE[3], PURPLE[2]])
    # The frilly oral arms in the middle.
    for i, x0 in enumerate((-2.5, 2.5)):
        m, d = c.mask()
        pts = []
        for y in range(bottom - 1, 37):
            t = (y - bottom) / (37 - bottom)
            pts.append((cx + x0 * (1 - 0.3 * t) + math.sin(phase + t * 5 + i * 2.5) * 2 * t, y))
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            r = 1.5 - 0.5 * (y1 - bottom) / 20
            d.ellipse([x1 - r, y1 - 0.5, x1 + r, y1 + 0.5], fill=255)
        c.part(m, JELLY_ARM, style="edge", ring=JELLY_EDGE)
    # The bell.
    m, d = c.mask()
    pts = []
    height = bottom - top
    for i in range(33):
        t = math.pi * i / 32
        y = bottom - height * math.sin(t)
        f = (y - top) / height
        hw = half * math.cos(t) * (1 - squeeze * f ** 3)
        pts.append((cx + 0.5 + hw - 0.5 * (1 if hw > 0 else -1) * 0, y))
    for k in range(7):  # the scalloped rim
        x = cx + half * (1 - squeeze) * (1 - 2 * k / 6)
        pts.append((x, bottom + (1 if k % 2 else 0)))
    d.polygon(pts, fill=255)
    c.part(m, BELL, dither=True, ring=JELLY_EDGE, box=(int(cx - half), top, int(cx + half), bottom + 6))
    # The inside of the bell showing through: a darker band near the rim and
    # four pale lobes, then a light rim and a bright shine.
    for x in range(int(cx - half) + 2, int(cx + half) + 1):
        y = bottom - 2
        c.put_if(x, y, PURPLE[2] if x % 2 else CORAL[1], BELL[2:])
    for k in range(4):
        a = math.radians(45 + 90 * k)
        lx, ly = cx + 3 * math.cos(a), (top + bottom) / 2 + 1 + 2 * math.sin(a)
        c.put_if(int(lx), int(ly), CORAL[1], BELL)
        c.put_if(int(lx) + 1, int(ly), CORAL[0], BELL)
    for x, y in pts[2:31]:
        c.put_if(int(x - (0.5 if x < cx else 1.5)), int(y + 1), CORAL[2], BELL[:4])
    sx, sy = int(cx - half * 0.45), top + 3
    for dx, dy in ((0, 0), (1, -1), (2, -1), (0, 1), (-1, 2)):
        c.put_if(sx + dx, sy + dy, GREY[4], BELL)
    c.put_if(sx + 4, sy - 1, GREY[3], BELL)
    c.outline()
    # A few sparks of glow round it.
    rng = random.Random(step * 13 + 2)
    for _ in range(3):
        x, y = rng.randint(1, 26), rng.randint(1, 30)
        if all(c.get(x + dx, y + dy)[3] == 0 for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            c.put(x, y, CORAL[2] if rng.random() < 0.5 else GREY[3])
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
