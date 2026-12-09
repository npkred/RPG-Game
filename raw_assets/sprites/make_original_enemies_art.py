"""Draws the detailed pictures of the owner's first five creatures: the alien
walker, the wisp, the ghost mage, the blood bat and the horned brute (the
lair's boss). Each keeps the owner's design (colours, shapes, the one big eye,
the pointed hat, the red horns) drawn again at full detail, with shading and
animation frames.

The green one-eyed walker has since been replaced by the owner's crystal
walker (raw_assets/sprites/make_crystal_walker_art.py), so this script no
longer writes alien_walker.png; its drawing stays here (make_walker) and is
written to old_alien_walker.png in the folder given as the second argument,
if one is given.

Run from the project folder:  python3 raw_assets/sprites/make_original_enemies_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/enemies/wisp.png          4 frames of 28 x 40: the flame
                                           flickering.
  assets/sprites/enemies/ghost_mage.png    5 frames of 48 x 64: 4 of the robe
                                           waving, then casting (hand raised,
                                           glowing). Faces left.
  assets/sprites/enemies/blood_bat.png     4 frames of 58 x 40: wings up,
                                           half down, down, half up.
  assets/sprites/bosses/horned_brute.png   4 frames of 80 x 96: two walking,
                                           winding up to charge (head down),
                                           dizzy. Faces right.

How the shading works: every body part is a filled shape (a mask) with a
ramp of colours from dark to light. Light comes from the top left: the edge
of a part facing the light gets the lightest colours, the edge facing away
the darkest. A part drawn over another casts a little shadow on it. A dark
outline goes round everything at the end; then details (eyes, teeth, claws,
glows) are drawn by hand on top.
"""

import math
import random
import sys

from PIL import Image, ImageDraw

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (20, 14, 26, 255)
CLEAR = (0, 0, 0, 0)


# --- Helpers -----------------------------------------------------------------


class Canvas:
    """One frame: parts are shaded and laid on in order, back to front."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), CLEAR)
        # Which part (its number) covers each pixel, for cast shadows.
        self.owner = [[-1] * w for _ in range(h)]
        self.ramps = []

    def part(self, mask, ramp, light=(-1, -1), rim=1, shadow=2, cast=True):
        """Lays a part on: mask is an "L" image (white = inside), ramp the
        colours from darkest to lightest (at least 3)."""
        index = len(self.ramps)
        self.ramps.append(ramp)
        inside = mask.load()
        w, h = self.w, self.h

        def filled(x, y):
            return 0 <= x < w and 0 <= y < h and inside[x, y] > 127

        lx, ly = light
        top = len(ramp) - 1
        for y in range(h):
            for x in range(w):
                if not filled(x, y):
                    continue
                level = top - 1
                if not filled(x + lx * rim, y + ly * rim):
                    level = top
                for step in range(shadow, 0, -1):
                    if not filled(x - lx * step, y - ly * step):
                        level = min(level, top - 1 - (shadow - step + 1))
                level = max(level, 0)
                self.img.putpixel((x, y), ramp[level])
                self.owner[y][x] = index
        if cast:
            self._cast_shadow(mask, index)
        return index

    def _cast_shadow(self, mask, index):
        """Darkens what lies just below and right of the new part."""
        inside = mask.load()
        for y in range(self.h):
            for x in range(self.w):
                if inside[x, y] > 127:
                    continue
                if not (x >= 1 and y >= 1 and inside[x - 1, y - 1] > 127):
                    continue
                under = self.owner[y][x]
                if under < 0 or under == index:
                    continue
                ramp = self.ramps[under]
                colour = self.img.getpixel((x, y))
                if colour in ramp:
                    darker = ramp[max(ramp.index(colour) - 1, 0)]
                    self.img.putpixel((x, y), darker)

    def put(self, x, y, colour):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), colour)

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.img.getpixel((x, y))
        return CLEAR

    def outline(self, colour=OUTLINE):
        src = self.img.copy()
        for y in range(self.h):
            for x in range(self.w):
                if src.getpixel((x, y))[3]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and src.getpixel((nx, ny))[3]:
                        self.img.putpixel((x, y), colour)
                        break


def new_mask(w, h):
    mask = Image.new("L", (w, h), 0)
    return mask, ImageDraw.Draw(mask)


def limb(draw, points, width):
    """A limb through points: a thick line with round joints."""
    for a, b in zip(points, points[1:]):
        draw.line([a, b], fill=255, width=width)
    for x, y in points:
        r = (width - 1) / 2
        draw.ellipse([x - r, y - r, x + r, y + r], fill=255)


def tapered(draw, a, b, wa, wb):
    """A limb from a (width wa) to b (width wb)."""
    ax, ay = a
    bx, by = b
    length = math.hypot(bx - ax, by - ay) or 1.0
    nx, ny = -(by - ay) / length, (bx - ax) / length
    pa, pb = wa / 2, wb / 2
    draw.polygon(
        [
            (ax + nx * pa, ay + ny * pa),
            (bx + nx * pb, by + ny * pb),
            (bx - nx * pb, by - ny * pb),
            (ax - nx * pa, ay - ny * pa),
        ],
        fill=255,
    )
    draw.ellipse([ax - pa, ay - pa, ax + pa, ay + pa], fill=255)
    draw.ellipse([bx - pb, by - pb, bx + pb, by + pb], fill=255)


def mirror(img):
    return img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), CLEAR)
    for i, frame in enumerate(frames):
        out.paste(frame, (i * w, 0))
    return out


# --- Alien walker ------------------------------------------------------------

WALKER_SKIN = [
    (22, 58, 56, 255),
    (36, 92, 84, 255),
    (58, 134, 114, 255),
    (88, 172, 138, 255),
    (138, 214, 170, 255),
]
WALKER_BELLY = [
    (52, 110, 92, 255),
    (90, 156, 120, 255),
    (138, 196, 150, 255),
    (182, 226, 178, 255),
]
WALKER_DARK = [(16, 40, 40, 255), (26, 64, 62, 255), (40, 92, 84, 255), (58, 122, 106, 255)]
CLAW = [(120, 104, 80, 255), (184, 168, 130, 255), (226, 214, 180, 255), (248, 240, 214, 255)]
GLOW_GREEN = (176, 255, 120, 255)
GLOW_GREEN_DARK = (90, 200, 70, 255)
EYE_WHITE = (236, 236, 222, 255)
EYE_SHADE = (190, 196, 184, 255)
VEIN = (196, 64, 76, 255)
IRIS = (214, 236, 70, 255)
IRIS_DARK = (138, 170, 30, 255)
PUPIL = (14, 10, 18, 255)
SHINE = (255, 255, 255, 255)


def walker_frame(step):
    """step 0: standing; 1: left foot up; 2: standing; 3: right foot up."""
    w, h = 48, 64
    c = Canvas(w, h)
    bob = {0: 0, 1: 1, 2: 0, 3: 1}[step]
    lifts = {0: (0, 0), 1: (4, 0), 2: (0, 0), 3: (0, 4)}[step]
    swing = {0: 0, 1: 3, 2: 0, 3: -3}[step]
    rng = random.Random(7)

    def body_y(y):
        return y - bob

    # Far arm (on the right of the picture), behind the body.
    m, d = new_mask(w, h)
    tapered(d, (33, body_y(23)), (39, body_y(33)), 6, 4)
    tapered(d, (39, body_y(33)), (38 - swing, body_y(43)), 4, 4)
    c.part(m, WALKER_DARK)
    hand = (38 - swing, body_y(44))
    m, d = new_mask(w, h)
    for dx, length, bend in ((-2, 6, -1), (0, 8, 0), (2, 6, 1)):
        hx, hy = hand
        d.line([(hx + dx, hy), (hx + dx + bend, hy + length - 2)], fill=255, width=2)
        d.point((hx + dx + bend * 2 - (1 if dx <= 0 else -1), hy + length - 1), fill=255)
    c.part(m, CLAW[:3], cast=False)
    # Legs: short, bowed, with three-clawed feet.
    for side, lift in zip((-1, 1), lifts):
        hip = (24 + side * 5, body_y(44))
        knee = (24 + side * 8, body_y(52) - lift)
        ankle = (24 + side * 7, 60 - lift)
        m, d = new_mask(w, h)
        tapered(d, hip, knee, 8, 6)
        tapered(d, knee, ankle, 6, 4)
        c.part(m, WALKER_SKIN if side < 0 else WALKER_DARK + [WALKER_SKIN[3]])
        fx, fy = ankle[0], 63 - lift
        m, d = new_mask(w, h)
        d.polygon([(fx - 4, fy), (fx - 3, fy - 3), (fx + 3, fy - 3), (fx + 4, fy)], fill=255)
        c.part(m, WALKER_SKIN)
        for tx in (fx - 4, fx, fx + 4):
            c.put(tx, fy, CLAW[3])
            c.put(tx, fy - 1, CLAW[1]) if c.get(tx, fy - 1)[3] == 0 else None
    # Neck and body: pear-shaped, widening to the hips.
    m, d = new_mask(w, h)
    d.polygon(
        [
            (20, body_y(14)), (28, body_y(14)), (29, body_y(19)), (34, body_y(22)),
            (35, body_y(28)), (33, body_y(36)), (34, body_y(42)), (31, body_y(47)),
            (17, body_y(47)), (14, body_y(42)), (15, body_y(36)), (13, body_y(28)),
            (14, body_y(22)), (19, body_y(19)),
        ],
        fill=255,
    )
    c.part(m, WALKER_SKIN, shadow=3)
    # The pale belly plate with its ribs.
    m, d = new_mask(w, h)
    d.ellipse([18, body_y(24), 30, body_y(45)], fill=255)
    c.part(m, WALKER_BELLY, cast=False)
    for i, y in enumerate((27, 30, 33, 36)):
        y = body_y(y)
        for x in range(19, 30):
            if c.get(x, y) in WALKER_BELLY[1:]:
                edge = x < 21 or x > 27
                c.put(x, y, WALKER_BELLY[0] if edge else WALKER_BELLY[1])
    # The glowing sac low in the belly.
    for x, y in ((23, 39), (24, 39), (22, 40), (23, 40), (24, 40), (25, 40), (22, 41),
                 (23, 41), (24, 41), (25, 41), (23, 42), (24, 42)):
        c.put(x, body_y(y), GLOW_GREEN_DARK)
    for x, y in ((23, 40), (24, 40), (23, 41)):
        c.put(x, body_y(y), GLOW_GREEN)
    # Mottled spots on the shoulders and hips.
    for _ in range(14):
        x, y = rng.randint(13, 35), rng.randint(20, 46)
        if c.get(x, body_y(y)) in WALKER_SKIN[2:]:
            c.put(x, body_y(y), WALKER_SKIN[1])
    # Near arm (on the left of the picture): long, with sickle claws.
    m, d = new_mask(w, h)
    tapered(d, (15, body_y(23)), (9, body_y(33)), 7, 5)
    tapered(d, (9, body_y(33)), (10 + swing, body_y(43)), 5, 4)
    c.part(m, WALKER_SKIN)
    # A darker band across the elbow.
    for x in range(7, 12):
        if c.get(x, body_y(34)) in WALKER_SKIN:
            c.put(x, body_y(34), WALKER_SKIN[1])
    hand = (10 + swing, body_y(44))
    m, d = new_mask(w, h)
    for dx, length, bend in ((-2, 6, -1), (0, 8, 0), (2, 6, 1)):
        hx, hy = hand
        d.line([(hx + dx, hy), (hx + dx + bend, hy + length - 2)], fill=255, width=2)
        d.point((hx + dx + bend * 2 + (1 if dx >= 0 else -1), hy + length - 1), fill=255)
    c.part(m, CLAW, cast=False)
    # The hammer head: wide, the top arched, the lobes curling down to points.
    m, d = new_mask(w, h)
    d.ellipse([4, body_y(3), 44, body_y(15)], fill=255)
    d.ellipse([13, body_y(0), 35, body_y(16)], fill=255)
    d.ellipse([0, body_y(4), 15, body_y(18)], fill=255)
    d.ellipse([33, body_y(4), 47, body_y(18)], fill=255)
    c.part(m, WALKER_SKIN, rim=1, shadow=2)
    # A ridge along each lobe and its row of glowing spots.
    for x in list(range(3, 14)) + list(range(34, 45)):
        y = body_y(12 + (1 if x < 6 or x > 41 else 0))
        if c.get(x, y) in WALKER_SKIN:
            c.put(x, y, WALKER_SKIN[1])
        if c.get(x, y - 1) in WALKER_SKIN[2:]:
            c.put(x, y - 1, WALKER_SKIN[3])
    for x, y in ((3, 15), (6, 16), (9, 16), (12, 15), (35, 15), (38, 16), (41, 16), (44, 15)):
        c.put(x, body_y(y), GLOW_GREEN)
    for x, y in ((8, 7), (11, 6), (37, 6), (40, 7), (6, 9), (42, 9)):
        if c.get(x, body_y(y)) in WALKER_SKIN:
            c.put(x, body_y(y), WALKER_SKIN[1])
    # The mouth under the head: a dark slit with little fangs.
    for x in range(20, 29):
        c.put(x, body_y(16), PUPIL)
    for x in (21, 23, 25, 27):
        c.put(x, body_y(17), CLAW[3])
    # The big eye bulging out of the middle of the head.
    m, d = new_mask(w, h)
    d.ellipse([16, body_y(1), 32, body_y(15)], fill=255)
    pix = m.load()
    for y in range(h):
        for x in range(w):
            if pix[x, y] > 127:
                inner = pix[x - 1, y] > 127 and pix[x + 1, y] > 127
                inner = inner and pix[x, y - 1] > 127 and pix[x, y + 1] > 127
                if not inner:
                    c.put(x, y, WALKER_SKIN[0])
                elif y < body_y(4):
                    c.put(x, y, WALKER_SKIN[1])
                elif y < body_y(6) or y > body_y(13) or x > 30:
                    c.put(x, y, EYE_SHADE)
                else:
                    c.put(x, y, EYE_WHITE)
    for x, y in ((18, 8), (19, 9), (18, 11), (19, 12), (30, 8), (29, 10), (30, 11), (21, 13),
                 (27, 13), (20, 6), (28, 6)):
        c.put(x, body_y(y), VEIN)
    look = -1  # The eye looks the way the walker faces (left).
    ix, iy = 24 + look * 2, body_y(9)
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            if dx * dx + dy * dy <= 17 and c.get(ix + dx, iy + dy) in (EYE_WHITE, EYE_SHADE):
                ring = dx * dx + dy * dy > 10
                c.put(ix + dx, iy + dy, IRIS_DARK if ring or dy > 1 else IRIS)
    for dy in range(-3, 4):
        c.put(ix, iy + dy, PUPIL)
    c.put(ix + 1, iy - 1, PUPIL)
    c.put(ix + 1, iy, PUPIL)
    c.put(ix + 1, iy + 1, PUPIL)
    c.put(ix - 2, iy - 3, SHINE)
    c.put(ix - 3, iy - 2, SHINE)
    c.put(ix - 2, iy - 2, SHINE)
    c.put(ix + 3, iy + 2, EYE_WHITE)
    c.outline()
    return c.img


def make_walker():
    return sheet([walker_frame(i) for i in range(4)])


# --- Wisp ------------------------------------------------------------------

WISP_FLAME = [
    (18, 74, 104, 255),
    (28, 144, 158, 255),
    (70, 214, 200, 255),
    (166, 248, 232, 255),
    (240, 255, 250, 255),
]
WISP_OUTLINE = (12, 24, 48, 255)
WISP_HOLLOW = (10, 26, 58, 255)
WISP_HOLLOW_EDGE = (24, 62, 112, 255)


def wisp_frame(step):
    """The flame's tongues sway and flicker from frame to frame."""
    w, h = 28, 40
    c = Canvas(w, h)
    rng = random.Random(step * 31 + 5)
    sway = (0, 1, 0, -1)[step]
    m, d = new_mask(w, h)
    # The round lower part, where the face is.
    d.ellipse([4, 17, 23, 36], fill=255)
    # Tongues of flame rising from it: the middle one tallest.
    tongues = (
        (14 + sway * 2, 2 + (step % 2), 7),
        (8 + sway, 9 + (1 if step in (1, 2) else 0), 4),
        (20 + sway, 8 + (1 if step in (0, 3) else 0), 4),
        (5, 15 - (step % 2), 3),
        (23, 14 + (step % 2), 3),
    )
    for tx, top, half in tongues:
        d.polygon([(tx - half, 24), (tx, top), (tx + half, 24)], fill=255)
        d.ellipse([tx - half, 18, tx + half, 26], fill=255)
    pix = m.load()

    def depth(x, y):
        """How deep inside the flame (0 at the edge), up to 5."""
        for r in range(1, 6):
            for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r), (r, r), (-r, -r), (r, -r), (-r, r)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h) or pix[nx, ny] < 128:
                    return r - 1
        return 5

    for y in range(h):
        for x in range(w):
            if pix[x, y] < 128:
                continue
            level = min(depth(x, y), 4)
            # Hotter (paler) in the upper tongues, a deeper blue low down.
            if y < 16:
                level = min(level + 1, 4)
            if y > 31:
                level = max(level - 1, 0)
            c.put(x, y, WISP_FLAME[level])
    # Flickering specks inside.
    for _ in range(6):
        x, y = rng.randint(6, 21), rng.randint(6, 34)
        if c.get(x, y) in WISP_FLAME[1:3]:
            c.put(x, y, WISP_FLAME[3])
    # The face: big, slanted, hollow eyes with a glint, and a jagged grin.
    for side in (-1, 1):
        cx = 14 + side * 4 - (1 if side > 0 else 0)
        for dx in range(-2, 3):
            for dy in range(-1, 3):
                slant = dx * side < 0 and dy == -1
                if abs(dx) == 2 and dy == 2:
                    continue
                if not slant:
                    c.put(cx + dx, 24 + dy, WISP_HOLLOW)
        for bx, by in ((cx + 2 * side, 22), (cx + side, 22), (cx, 23), (cx - side, 23)):
            c.put(bx, by, WISP_HOLLOW_EDGE)
        c.put(cx + side * -1, 25 + (step % 2), WISP_FLAME[4])
    grin = [(9, 29), (10, 30), (11, 30), (12, 31), (13, 30), (14, 31), (15, 30), (16, 30),
            (17, 29), (12, 30), (13, 31), (14, 30), (15, 31), (11, 31), (16, 31)]
    for x, y in grin:
        c.put(x, y + (1 if step == 2 else 0), WISP_HOLLOW)
    for x in (11, 14, 16):
        c.put(x, 30 + (1 if step == 2 else 0), WISP_FLAME[4])
    c.outline(WISP_OUTLINE)
    # Sparks drifting up beside the flame.
    for i in range(3):
        sx = (3, 24, 13)[i] + ((step + i) % 2)
        sy = (12, 6, 0)[i] - step * 2 + 8 * (1 if step * 2 > (12, 6, 0)[i] else 0)
        if c.get(sx, sy)[3] == 0:
            c.put(sx, sy, WISP_FLAME[3])
    return c.img


def make_wisp():
    return sheet([wisp_frame(i) for i in range(4)])


# --- Ghost mage ----------------------------------------------------------------

MAGE_CLOTH = [
    (70, 72, 104, 255),
    (122, 126, 160, 255),
    (178, 182, 210, 255),
    (222, 226, 242, 255),
    (250, 252, 255, 255),
]
MAGE_TRIM = [(16, 96, 112, 255), (34, 160, 170, 255), (80, 220, 214, 255), (170, 255, 240, 255)]
MAGE_FACE = (30, 58, 64, 255)
MAGE_FACE_LIGHT = (66, 124, 112, 255)
MAGE_CHIN = (112, 196, 160, 255)
MAGE_SOCKET = (16, 24, 34, 255)
MAGE_EYE = (255, 66, 60, 255)
MAGE_EYE_HOT = (255, 210, 150, 255)
MAGE_HAND = [(70, 150, 150, 255), (120, 210, 196, 255), (190, 250, 232, 255)]
ORB = [(40, 150, 120, 255), (110, 240, 170, 255), (220, 255, 230, 255)]


def mage_frame(step):
    """steps 0-3: the robe's hem waving; 4: casting, the near hand raised."""
    w, h = 48, 64
    c = Canvas(w, h)
    casting = step == 4
    wave = step % 4
    # The far sleeve (on the right of the picture), behind the robe.
    m, d = new_mask(w, h)
    d.polygon([(30, 33), (37, 36), (40, 47), (33, 48)], fill=255)
    c.part(m, MAGE_CLOTH[:4])
    # The robe: narrow at the shoulders, flaring out to a tattered hem.
    m, d = new_mask(w, h)
    d.polygon([(17, 31), (31, 31), (37, 44), (41, 56), (7, 56), (11, 44)], fill=255)
    for i, x in enumerate(range(7, 42, 5)):
        drop = (3, 6, 4, 7, 3, 6, 5, 4)[(i + wave) % 8]
        d.polygon([(x, 55), (x + 2 + ((i + wave) % 2), 56 + drop), (x + 5, 55)], fill=255)
    c.part(m, MAGE_CLOTH, shadow=3)
    # Folds running down the robe.
    for x0, x1 in ((19, 15), (24, 23), (29, 33)):
        for y in range(36, 56):
            x = round(x0 + (x1 - x0) * (y - 36) / 20)
            if c.get(x, y) in MAGE_CLOTH[2:]:
                c.put(x, y, MAGE_CLOTH[1] if y > 44 else MAGE_CLOTH[2])
            if c.get(x - 1, y) in MAGE_CLOTH[2:] and y > 40:
                c.put(x - 1, y, MAGE_CLOTH[4] if x0 < 24 else MAGE_CLOTH[3])
    # A glowing cyan band round the hem.
    for x in range(6, 43):
        for y in (52, 53):
            if c.get(x, y) in MAGE_CLOTH:
                c.put(x, y, MAGE_TRIM[2] if y == 52 else MAGE_TRIM[1])
    for x in range(8, 42, 6):
        c.put(x + wave % 2, 52, MAGE_TRIM[3])
    # A sash with a clasp.
    for x in range(13, 36):
        if c.get(x, 38) in MAGE_CLOTH:
            c.put(x, 38, MAGE_TRIM[1])
            c.put(x, 39, MAGE_TRIM[0])
    c.put(23, 38, MAGE_TRIM[3])
    c.put(24, 38, MAGE_TRIM[2])
    # The near sleeve and its skeletal hand.
    m, d = new_mask(w, h)
    if casting:
        tapered(d, (17, 35), (7, 26), 6, 8)
    else:
        d.polygon([(16, 33), (21, 36), (14, 46), (6, 46)], fill=255)
    c.part(m, MAGE_CLOTH)
    if casting:
        cuff = [(3, 24), (4, 23), (5, 22), (6, 21), (7, 21), (4, 24), (5, 23), (6, 22), (7, 22)]
        fingers = [(4, 20), (3, 21), (2, 22), (5, 19), (5, 18), (3, 19), (2, 20), (7, 19)]
    else:
        cuff = [(x, 45) for x in range(7, 15)] + [(x, 46) for x in range(6, 15)]
        fingers = [(8, 47), (8, 48), (10, 47), (10, 48), (10, 49), (12, 47), (12, 48), (7, 49),
                   (13, 49)]
    for i, (x, y) in enumerate(cuff):
        c.put(x, y, MAGE_TRIM[2] if i < len(cuff) // 2 + 1 else MAGE_TRIM[1])
    for x, y in fingers:
        c.put(x, y, MAGE_HAND[1])
    c.put(fingers[0][0], fingers[0][1], MAGE_HAND[2])
    # The hat: a wide brim and a tall, crooked cone, its tip bent back.
    m, d = new_mask(w, h)
    d.polygon([(14, 22), (22, 9), (27, 4), (33, 1), (37, 2), (31, 7), (30, 13), (33, 22)],
              fill=255)
    c.part(m, MAGE_CLOTH)
    # A crease across the bend of the cone.
    for x, y in ((26, 9), (27, 9), (28, 8), (29, 8), (24, 15), (25, 15)):
        if c.get(x, y) in MAGE_CLOTH:
            c.put(x, y, MAGE_CLOTH[1])
    # The cyan band round the cone, with a glowing gem.
    for y in (18, 19, 20):
        for x in range(10, 38):
            if c.get(x, y) in MAGE_CLOTH:
                c.put(x, y, MAGE_TRIM[2] if y == 18 else MAGE_TRIM[1] if y == 19 else MAGE_TRIM[0])
    for x, y in ((19, 18), (20, 18), (18, 19), (19, 19), (20, 19), (21, 19), (19, 20), (20, 20)):
        c.put(x, y, MAGE_TRIM[3])
    c.put(19, 19, (255, 255, 255, 255))
    # The brim.
    m, d = new_mask(w, h)
    d.ellipse([4, 20, 43, 27], fill=255)
    c.part(m, MAGE_CLOTH)
    # The face: deep in shadow under the brim, two burning eyes.
    m, d = new_mask(w, h)
    d.ellipse([14, 25, 32, 36], fill=255)
    pix = m.load()
    for y in range(26, 37):
        for x in range(w):
            if pix[x, y] > 127 and c.get(x, y) in MAGE_CLOTH + [CLEAR]:
                colour = MAGE_FACE if y < 30 else MAGE_FACE_LIGHT if y < 33 else MAGE_CHIN
                c.put(x, y, colour)
    # A thin mouth.
    for x in range(20, 25):
        c.put(x, 34, MAGE_FACE_LIGHT)
    for ex in (17, 23):
        for x, y in ((ex - 1, 28), (ex, 28), (ex + 1, 28), (ex + 2, 28), (ex - 1, 29),
                     (ex + 2, 29), (ex - 1, 30), (ex + 2, 30), (ex, 31), (ex + 1, 31)):
            c.put(x, y, MAGE_SOCKET)
        c.put(ex, 29, MAGE_EYE_HOT)
        c.put(ex + 1, 29, MAGE_EYE)
        c.put(ex, 30, MAGE_EYE)
        c.put(ex + 1, 30, MAGE_EYE_HOT if casting else MAGE_EYE)
    c.outline()
    if casting:
        # A glowing orb gathering in the raised hand.
        for dx in range(-3, 4):
            for dy in range(-3, 4):
                dist = dx * dx + dy * dy
                if dist <= 10:
                    level = 2 if dist <= 2 else 1 if dist <= 5 else 0
                    c.put(5 + dx, 14 + dy, ORB[level])
    # Glints drifting round the mage.
    for i, (sx, sy) in enumerate(((42, 40), (5, 52), (40, 30), (9, 38))):
        y = sy - (wave * 2 + i * 3) % 8
        if c.get(sx, y)[3] == 0 and not (casting and sx < 12):
            c.put(sx, y, MAGE_TRIM[3])
    return c.img


def make_mage():
    return sheet([mage_frame(i) for i in range(5)])


# --- Blood bat ---------------------------------------------------------------

BAT_FUR = [
    (52, 8, 18, 255),
    (98, 18, 30, 255),
    (148, 30, 40, 255),
    (196, 58, 58, 255),
    (232, 112, 96, 255),
]
BAT_WING = [(54, 8, 22, 255), (88, 14, 30, 255), (124, 24, 40, 255), (158, 40, 50, 255)]
BAT_BONE = (206, 76, 70, 255)
BAT_EAR = (226, 120, 120, 255)
BAT_EYE = (255, 226, 90, 255)
BAT_EYE_DARK = (220, 130, 30, 255)
FANG = (250, 244, 226, 255)
BAT_POSES = {
    # wrist, then the three finger tips (outer to inner).
    0: ((15, 5), (1, 1), (4, 13), (15, 22)),
    1: ((13, 14), (0, 10), (3, 22), (14, 28)),
    2: ((15, 22), (3, 31), (10, 36), (19, 34)),
    3: ((14, 12), (1, 6), (3, 19), (14, 27)),
}


def bat_wing_mask(w, h, step):
    wrist, t1, t2, t3 = BAT_POSES[step]
    shoulder, hip = (24, 18), (25, 27)

    def pull(a, b, k=0.35):
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        return (mx + (wrist[0] + 6 - mx) * k, my + (wrist[1] + 4 - my) * k)

    m, d = new_mask(w, h)
    d.polygon(
        [shoulder, wrist, t1, pull(t1, t2), t2, pull(t2, t3), t3, pull(t3, hip, 0.25), hip],
        fill=255,
    )
    return m


def bat_frame(step):
    w, h = 58, 40
    c = Canvas(w, h)
    wrist, t1, t2, t3 = BAT_POSES[step]
    left = bat_wing_mask(w, h, step)
    right = mirror(left)
    c.part(right, BAT_WING)
    c.part(left, BAT_WING)
    # Finger bones and the arm, on both wings.
    for flip in (False, True):
        def fx(x):
            return w - 1 - x if flip else x

        layer = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(layer)
        d.line([(fx(24), 18), (fx(wrist[0]), wrist[1])], fill=255, width=2)
        for tip in (t1, t2, t3):
            d.line([(fx(wrist[0]), wrist[1]), (fx(tip[0]), tip[1])], fill=255)
        pix = layer.load()
        for y in range(h):
            for x in range(w):
                if pix[x, y] > 127:
                    c.put(x, y, BAT_BONE)
        # Veins in the membrane, darker.
        for a, b in ((t1, t2), (t2, t3)):
            mx, my = (a[0] + b[0]) // 2, (a[1] + b[1]) // 2
            vx, vy = (mx + wrist[0]) // 2, (my + wrist[1]) // 2
            if c.get(fx(vx), vy) in BAT_WING:
                c.put(fx(vx), vy, BAT_WING[0])
        # The hooked claw at the wrist.
        c.put(fx(wrist[0]), wrist[1] - 1, FANG)
        c.put(fx(wrist[0] + (-1 if not flip else -1)), wrist[1] - 2, FANG)
    # Little clawed feet.
    for x in (25, 32):
        for dy in range(3):
            c.put(x, 31 + dy, BAT_FUR[1])
        c.put(x - 1, 34, FANG)
        c.put(x + 1, 34, FANG)
    # The furry body, its chest lighter.
    m, d = new_mask(w, h)
    d.ellipse([22, 15, 35, 32], fill=255)
    c.part(m, BAT_FUR)
    rng = random.Random(3)
    for _ in range(16):
        x, y = rng.randint(24, 33), rng.randint(18, 29)
        if c.get(x, y) in BAT_FUR[2:] and c.get(x, y + 1) in BAT_FUR[1:]:
            light = x < 30 and y < 25
            c.put(x, y, BAT_FUR[4] if light else BAT_FUR[3])
            c.put(x, y + 1, BAT_FUR[1])
    # Ears: tall points with a pale inside.
    m, d = new_mask(w, h)
    d.polygon([(22, 11), (21, 1), (27, 8)], fill=255)
    d.polygon([(35, 11), (36, 1), (30, 8)], fill=255)
    c.part(m, BAT_FUR)
    for x, y in ((22, 4), (22, 5), (23, 6), (23, 7), (35, 4), (35, 5), (34, 6), (34, 7)):
        c.put(x, y, BAT_EAR)
    # The head.
    m, d = new_mask(w, h)
    d.ellipse([22, 6, 35, 18], fill=255)
    c.part(m, BAT_FUR)
    # Slanted glowing eyes, a snout and an open mouth with fangs.
    for x, y in ((24, 10), (25, 11), (26, 11), (25, 10), (33, 10), (32, 11), (31, 11), (32, 10)):
        c.put(x, y, BAT_EYE)
    c.put(26, 12, BAT_EYE_DARK)
    c.put(31, 12, BAT_EYE_DARK)
    c.put(24, 11, BAT_EYE_DARK)
    c.put(33, 11, BAT_EYE_DARK)
    for x in (24, 25, 26, 31, 32, 33):
        c.put(x, 9, BAT_FUR[0])
    c.put(28, 12, BAT_FUR[0])
    c.put(29, 12, BAT_FUR[0])
    for x in range(26, 32):
        c.put(x, 14, BAT_FUR[0])
    for x in range(27, 31):
        c.put(x, 15, (120, 10, 24, 255))
    c.put(26, 15, FANG)
    c.put(31, 15, FANG)
    c.put(26, 16, FANG)
    c.put(31, 16, FANG)
    c.outline()
    return c.img


def make_bat():
    return sheet([bat_frame(i) for i in range(4)])


# --- Horned brute ------------------------------------------------------------

BRUTE = [
    (24, 14, 36, 255),
    (46, 30, 66, 255),
    (70, 50, 98, 255),
    (98, 76, 132, 255),
    (132, 110, 168, 255),
]
BRUTE_DARK = [(18, 10, 28, 255), (34, 22, 50, 255), (54, 38, 78, 255), (76, 58, 106, 255)]
BRUTE_BELLY = [(58, 42, 84, 255), (86, 68, 116, 255), (116, 96, 148, 255), (148, 130, 178, 255)]
HORN = [(70, 22, 40, 255), (128, 30, 48, 255), (182, 46, 56, 255), (226, 92, 80, 255)]
HORN_BASE = [(34, 22, 46, 255), (58, 40, 76, 255), (84, 64, 110, 255), (112, 92, 140, 255)]
BRUTE_EYE = (255, 52, 40, 255)
BRUTE_EYE_HOT = (255, 214, 130, 255)
BRUTE_MOUTH = (30, 6, 16, 255)
TONGUE = (196, 70, 96, 255)
STAR = (255, 236, 120, 255)


def brute_frame(step):
    """0, 1: walking (feet and arms swapping); 2: winding up to charge, head
    down; 3: dizzy after hitting a wall."""
    w, h = 80, 96
    c = Canvas(w, h)
    winding = step == 2
    dizzy = step == 3
    crouch = 3 if winding else 0
    lift = {0: (0, 3), 1: (3, 0), 2: (0, 0), 3: (0, 0)}[step]
    swing = {0: 2, 1: -2, 2: 0, 3: 0}[step]
    rng = random.Random(11)

    def y_(y):
        return y + crouch

    # Far arm (the brute faces right: its left arm is on the left, behind).
    m, d = new_mask(w, h)
    tapered(d, (17, y_(38)), (10, y_(58)), 14, 13)
    tapered(d, (10, y_(58)), (12 - swing, y_(76)), 13, 15)
    c.part(m, BRUTE_DARK + [BRUTE[3]])
    # Legs: short and thick, with clawed feet.
    for side, up in zip((-1, 1), lift):
        m, d = new_mask(w, h)
        tapered(d, (40 + side * 11, y_(74)), (40 + side * 13, 88 - up), 15, 13)
        d.ellipse([40 + side * 13 - 9, 86 - up, 40 + side * 13 + 9, 95 - up], fill=255)
        c.part(m, BRUTE if side > 0 else BRUTE_DARK + [BRUTE[3]], shadow=3)
        for tx in (-6, 0, 6):
            x = 40 + side * 13 + tx
            c.put(x, 95 - up, CLAW[3])
            c.put(x, 94 - up, CLAW[2])
    # The huge body: a hunched mass of shoulders over a pot belly.
    m, d = new_mask(w, h)
    d.ellipse([12, y_(30), 68, y_(86)], fill=255)
    d.ellipse([8, y_(24), 72, y_(58)], fill=255)
    c.part(m, BRUTE, shadow=4)
    # The belly, paler, with plates.
    m, d = new_mask(w, h)
    d.ellipse([24, y_(48), 58, y_(82)], fill=255)
    c.part(m, BRUTE_BELLY, cast=False)
    for y in (60, 68, 75):
        for x in range(26, 57):
            yy = y_(y) - (x - 41) * (x - 41) // 40
            if c.get(x, yy) in BRUTE_BELLY[1:] and abs(x - 41) < 13:
                c.put(x, yy, BRUTE_BELLY[1])
                if c.get(x, yy + 1) in BRUTE_BELLY[2:]:
                    c.put(x, yy + 1, BRUTE_BELLY[3])
    # Chest muscles and old scars.
    for x in range(22, 58):
        y = y_(46) + abs(x - 40) // 6
        if c.get(x, y) in BRUTE and x != 40:
            c.put(x, y, BRUTE[1])
    for x, y in ((24, 38), (25, 39), (26, 40), (27, 41), (52, 36), (53, 37), (51, 37), (54, 38)):
        c.put(x, y_(y), BRUTE[4])
        c.put(x + 1, y_(y), BRUTE[1])
    for _ in range(40):
        x, y = rng.randint(14, 66), rng.randint(28, 80)
        if c.get(x, y_(y)) in BRUTE[2:4]:
            c.put(x, y_(y), BRUTE[1] if rng.random() < 0.5 else BRUTE[4])
    # Near arm, in front: a heavy fist with claws.
    m, d = new_mask(w, h)
    tapered(d, (63, y_(38)), (70, y_(58)), 15, 13)
    tapered(d, (70, y_(58)), (68 + swing, y_(76)), 13, 16)
    c.part(m, BRUTE, shadow=3)
    fist = (68 + swing, y_(80))
    for dx in (-5, -1, 3):
        for i in range(4):
            c.put(fist[0] + dx + (1 if i > 1 else 0), fist[1] + i, CLAW[2] if i < 3 else CLAW[3])
    for dx in (-4, 0, 4):
        for i in range(3):
            c.put(12 - swing + dx + (1 if i > 1 else 0), y_(80) + i, CLAW[1])
    # Bands across the near forearm.
    for x in range(60, 78):
        for y in (y_(64), y_(65)):
            if c.get(x, y) in BRUTE:
                c.put(x, y, BRUTE[1] if y % 2 else BRUTE[2])
    # The head, sunk between the shoulders; lowered when winding up.
    head_y = 20 + (8 if winding else 0) + crouch
    look = 3
    m, d = new_mask(w, h)
    d.ellipse([24 + look, head_y, 56 + look, head_y + 28], fill=255)
    c.part(m, BRUTE, shadow=3)
    # Horns: thick at the root, curving up and out, red towards the tips.
    for side in (-1, 1):
        root = (40 + look + side * 11, head_y + 6)
        if winding:
            mid = (40 + look + side * 22, head_y - 2)
            tip = (40 + look + side * 28 + (6 if side > 0 else 0), head_y + 2)
        else:
            mid = (40 + look + side * 20, head_y - 5)
            tip = (40 + look + side * 25, head_y - 16)
        m, d = new_mask(w, h)
        tapered(d, root, mid, 10, 7)
        tapered(d, mid, tip, 7, 2)
        mask_red = Image.new("L", (w, h), 0)
        dr = ImageDraw.Draw(mask_red)
        tapered(dr, mid, tip, 7, 2)
        dr.line([root, mid], fill=255, width=3)
        c.part(m, HORN_BASE)
        pix = mask_red.load()
        for y in range(h):
            for x in range(w):
                if pix[x, y] > 127 and c.get(x, y) in HORN_BASE:
                    level = HORN_BASE.index(c.get(x, y))
                    c.put(x, y, HORN[level])
        # Ridges round the horn.
        for t in (0.25, 0.5, 0.75):
            rx = round(root[0] + (mid[0] - root[0]) * t * 2) if t < 0.5 else round(
                mid[0] + (tip[0] - mid[0]) * (t - 0.5) * 2)
            ry = round(root[1] + (mid[1] - root[1]) * t * 2) if t < 0.5 else round(
                mid[1] + (tip[1] - mid[1]) * (t - 0.5) * 2)
            for dx in (-2, -1, 0, 1, 2):
                col = c.get(rx + dx, ry)
                if col in HORN:
                    c.put(rx + dx, ry, HORN[0])
                elif col in HORN_BASE:
                    c.put(rx + dx, ry, HORN_BASE[0])
    # The heavy brow and the face.
    ey = head_y + 11
    for x in range(29 + look, 52 + look):
        c.put(x, ey - 2, BRUTE[1])
        if c.get(x, ey - 3) in BRUTE:
            c.put(x, ey - 3, BRUTE[4])
    for side in (-1, 1):
        ex = 40 + look + side * 6
        if dizzy:
            # Spiralling eyes.
            for x, y in ((0, 0), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1),
                         (1, -1), (2, -1), (2, 0), (2, 1), (2, 2)):
                c.put(ex + x, ey + y, BRUTE_EYE_HOT if (x, y) == (0, 0) else BRUTE_EYE)
        else:
            for dx in range(-2, 3):
                for dy in range(-1, 2):
                    if dy == -1 and dx * side < 0:
                        continue
                    c.put(ex + dx, ey + dy, BRUTE_EYE)
            c.put(ex, ey, BRUTE_EYE_HOT)
            if winding:
                c.put(ex + side, ey, BRUTE_EYE_HOT)
                c.put(ex - side, ey + 1, BRUTE_EYE_HOT)
            # A dark socket under each eye.
            for dx in range(-2, 3):
                c.put(ex + dx, ey + 2, BRUTE[0])
    # A wide, flat nose.
    nx, ny = 40 + look, ey + 4
    for x, y in ((-2, 0), (-1, 1), (0, 1), (1, 1), (2, 0), (-1, 0), (1, 0), (0, 0)):
        c.put(nx + x, ny + y, BRUTE[1])
    c.put(nx - 1, ny + 1, BRUTE[0])
    c.put(nx + 1, ny + 1, BRUTE[0])
    # The mouth: shut with tusks, roaring when winding up, slack when dizzy.
    my = ey + 8
    if winding or dizzy:
        for x in range(-7, 8):
            for y in range(0, 5 if winding else 3):
                if abs(x) < 7 - y:
                    c.put(nx + x, my + y, BRUTE_MOUTH)
        if winding:
            for x in (-5, -3, -1, 1, 3, 5):
                c.put(nx + x, my, FANG)
        else:
            for x, y in ((-1, 2), (0, 2), (1, 2), (0, 3), (1, 3), (0, 4)):
                c.put(nx + x + 2, my + y, TONGUE)
    else:
        for x in range(-7, 8):
            c.put(nx + x, my + (1 if abs(x) > 4 else 0), BRUTE_MOUTH)
    for side in (-1, 1):
        tx = nx + side * 5
        c.put(tx, my - 1, CLAW[3])
        c.put(tx, my - 2, CLAW[2])
        c.put(tx, my, CLAW[2])
        c.put(tx - side, my - 3, CLAW[3])
    c.outline()
    if dizzy:
        for x, y in ((14, 8), (64, 4), (40, 2)):
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                if c.get(x + dx, y + dy)[3] == 0:
                    c.put(x + dx, y + dy, STAR)
    return c.img


def make_brute():
    return sheet([brute_frame(i) for i in range(4)])


# --- Main --------------------------------------------------------------------


def main():
    out = {
        "assets/sprites/enemies/wisp.png": make_wisp(),
        "assets/sprites/enemies/ghost_mage.png": make_mage(),
        "assets/sprites/enemies/blood_bat.png": make_bat(),
        "assets/sprites/bosses/horned_brute.png": make_brute(),
    }
    for path, img in out.items():
        img.save(ROOT + path)
        print("Wrote " + path)
    if len(sys.argv) > 2:
        make_walker().save(sys.argv[2].rstrip("/") + "/old_alien_walker.png")
        print("Wrote the old green walker to " + sys.argv[2])


if __name__ == "__main__":
    main()
