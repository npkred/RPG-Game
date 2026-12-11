"""Draws Hydra, the hero: assets/sprites/player/hero_*.png and hero_frames.tres.

Run it from the project folder:  python3 raw_assets/sprites/make_hero.py

The design is the owner's (raw_assets/sprites/hero_master.png and the Hydra
sketch): spiky blue hair, a white armoured suit, a dark gunmetal plate over
the shoulders with its lower edge a V, two vents on the chest, small diamonds
on the upper arms, dark bracers and gloves, steel-blue boots with gold bands,
dark eyes with a slash mark on each cheek, and a steel sword with a blue gem.

Every frame is built from the same body: each part is a solid shape (a ball,
a rounded limb, a plate) on a small skeleton, lit from the top left in four
shades, with a dark line round the hero and thinner lines where one part
lies over another. A pose only says where the joints are, so every frame
keeps the same proportions and the walk cycles move smoothly.

Strips: a row of 120 x 96 frames per animation, the hero's boots at (60, 94).
The animations (name, frames, speed, loop) are made in build(); the script
also writes hero_frames.tres to match. The crescent of light behind a swing
is not in the pictures: the game draws it (src/effects/sword_slash.gd).
"""

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path("assets/sprites/player")
W, H = 120, 96
CX, FEET = 60.0, 94.0

LIGHT = np.array([-0.55, -0.68, 0.48])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

OUTLINE = (22, 20, 40)
# Each material: highlight, light, mid, dark.
SKIN = [(255, 230, 200), (250, 206, 168), (228, 164, 132), (178, 110, 98)]
HAIR = [(128, 200, 255), (66, 136, 244), (40, 88, 206), (28, 50, 142)]
SUIT = [(250, 252, 255), (218, 224, 242), (176, 184, 214), (124, 132, 170)]
GUNMETAL = [(146, 152, 188), (110, 116, 152), (82, 86, 120), (56, 58, 88)]
GLOVE = [(130, 122, 148), (98, 90, 116), (72, 66, 92), (48, 44, 64)]
BOOT = [(136, 148, 206), (94, 104, 168), (64, 72, 128), (42, 46, 88)]
GOLD = [(255, 244, 170), (252, 208, 84), (212, 150, 46), (150, 94, 30)]
BLADE = [(255, 255, 255), (226, 236, 252), (168, 184, 220), (104, 116, 160)]
WOOD = [(222, 168, 104), (178, 122, 70), (134, 86, 50), (92, 56, 36)]
EYE = (30, 24, 56)
MARK = (96, 52, 84)
SLAT = (52, 54, 82)
GEM = (96, 206, 255)

YY, XX = np.mgrid[0:H, 0:W].astype(float)
XX += 0.5
YY += 0.5


def _shades(material, lum):
    pal = np.array(material, dtype=np.uint8)
    idx = np.where(lum > 0.62, 0, np.where(lum > 0.22, 1, np.where(lum > -0.2, 2, 3)))
    return pal[idx]


def _lum(nx, ny):
    nz = np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.0, 1.0))
    return nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]


def _dilate(mask):
    out = mask.copy()
    out[1:, :] |= mask[:-1, :]
    out[:-1, :] |= mask[1:, :]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    return out


class Frame:
    def __init__(self):
        self.rgb = np.zeros((H, W, 3), np.uint8)
        self.solid = np.zeros((H, W), bool)

    def paint(self, mask, colors, line=True):
        """Lays a part over the frame. line: a thin dark line where it
        covers something already drawn."""
        if not mask.any():
            return
        if line:
            ring = _dilate(mask) & ~mask & self.solid
            self.rgb[ring] = (self.rgb[ring].astype(float) * 0.5 + np.array(OUTLINE) * 0.5).astype(
                np.uint8
            )
        self.rgb[mask] = colors[mask]
        self.solid |= mask

    def dot(self, x, y, color):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < W and 0 <= y < H:
            self.rgb[y, x] = color
            self.solid[y, x] = True

    def image(self):
        ring = _dilate(self.solid) & ~self.solid
        img = np.zeros((H, W, 4), np.uint8)
        img[..., :3] = self.rgb
        img[..., 3] = np.where(self.solid, 255, 0)
        img[ring, :3] = OUTLINE
        img[ring, 3] = 255
        return Image.fromarray(img, "RGBA")


# Shapes. Each returns (mask, colours).


def ball(c, rx, ry, material, tilt=(0.0, 0.0)):
    nx = (XX - c[0]) / rx
    ny = (YY - c[1]) / ry
    mask = nx * nx + ny * ny <= 1.0
    return mask, _shades(material, _lum(nx + tilt[0], ny + tilt[1]))


def limb(p0, p1, r0, r1, material):
    p0 = np.array(p0, float)
    p1 = np.array(p1, float)
    d = p1 - p0
    length2 = max(float(d @ d), 1e-6)
    t = np.clip(((XX - p0[0]) * d[0] + (YY - p0[1]) * d[1]) / length2, 0.0, 1.0)
    cx = p0[0] + t * d[0]
    cy = p0[1] + t * d[1]
    r = r0 + (r1 - r0) * t
    ox, oy = XX - cx, YY - cy
    mask = ox * ox + oy * oy <= r * r
    return mask, _shades(material, _lum(ox / r, oy / r))


def plate(points, material, centre=None, spread=None):
    """A flat-ish part (a polygon) shaded like a gentle dome round centre."""
    img = Image.new("L", (W, H), 0)
    ImageDraw.Draw(img).polygon([(float(x), float(y)) for x, y in points], fill=255)
    mask = np.array(img) > 0
    pts = np.array(points, float)
    if centre is None:
        centre = pts.mean(axis=0)
    if spread is None:
        spread = (pts.max(axis=0) - pts.min(axis=0)) / 2.0 + 0.5
    nx = np.clip((XX - centre[0]) / spread[0], -1, 1) * 0.9
    ny = np.clip((YY - centre[1]) / spread[1], -1, 1) * 0.9
    return mask, _shades(material, _lum(nx, ny))


def union(*parts):
    mask = np.zeros((H, W), bool)
    colors = np.zeros((H, W, 3), np.uint8)
    for m, c in parts:
        colors[m] = c[m]
        mask |= m
    return mask, colors


def rot(v, degrees):
    a = math.radians(degrees)
    return (v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a))


def add(p, v, scale=1.0):
    return (p[0] + v[0] * scale, p[1] + v[1] * scale)


def toward(p, degrees, length):
    """The point length away from p, at degrees (0: right, 90: down)."""
    a = math.radians(degrees)
    return (p[0] + math.cos(a) * length, p[1] + math.sin(a) * length)


# ---------------------------------------------------------------------------
# Body parts


def draw_sword(f, hand, degrees, golden=False):
    """The sword held at hand, its blade pointing degrees (0: right)."""
    a = math.radians(degrees)
    along = (math.cos(a), math.sin(a))
    across = (-along[1], along[0])
    tip = add(hand, along, 24)
    base = add(hand, along, 4)
    blade = [
        add(base, across, 1.8),
        add(add(base, along, 16), across, 1.8),
        tip,
        add(add(base, along, 16), across, -1.8),
        add(base, across, -1.8),
    ]
    f.paint(*plate(blade, BLADE, centre=add(add(base, along, 8), across, -1.5), spread=(5, 5)))
    # The bright edge along the blade.
    for i in range(5, 19):
        p = add(add(hand, along, i), across, -0.6)
        f.dot(p[0], p[1], BLADE[0])
    guard = [
        add(add(hand, along, 2.5), across, 4.5),
        add(add(hand, along, 4.5), across, 4.5),
        add(add(hand, along, 4.5), across, -4.5),
        add(add(hand, along, 2.5), across, -4.5),
    ]
    f.paint(*plate(guard, GOLD))
    f.paint(*limb(add(hand, along, -3), add(hand, along, 2), 1.3, 1.3, GLOVE))
    f.paint(*ball(add(hand, along, -4), 1.6, 1.6, GOLD))
    gem = add(hand, along, 3.5)
    f.dot(gem[0], gem[1], (90, 200, 255))


def draw_bow(f, hand, degrees, pull=0.0):
    """A bow held at hand, its back towards degrees; pull: how far the
    string is drawn (0 to 1)."""
    a = math.radians(degrees)
    along = (math.cos(a), math.sin(a))
    across = (-along[1], along[0])
    top = add(add(hand, across, -11), along, -2)
    bottom = add(add(hand, across, 11), along, -2)
    mid = add(hand, along, 2.5)
    pts = []
    for i in range(9):
        t = i / 8.0
        # A curve through top, mid and bottom.
        x = (
            (1 - t) ** 2 * top[0]
            + 2 * (1 - t) * t * (mid[0] * 2 - (top[0] + bottom[0]) / 2)
            + t * t * bottom[0]
        )
        y = (
            (1 - t) ** 2 * top[1]
            + 2 * (1 - t) * t * (mid[1] * 2 - (top[1] + bottom[1]) / 2)
            + t * t * bottom[1]
        )
        pts.append((x, y))
    for p0, p1 in zip(pts, pts[1:]):
        f.paint(*limb(p0, p1, 1.2, 1.2, WOOD), line=False)
    nock = add(hand, along, -2 - 9 * pull)
    for p0, p1 in ((top, nock), (nock, bottom)):
        steps = int(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]))) + 1
        for i in range(steps + 1):
            p = (p0[0] + (p1[0] - p0[0]) * i / steps, p0[1] + (p1[1] - p0[1]) * i / steps)
            f.dot(p[0], p[1], (236, 232, 220))
    if pull > 0:
        tail = nock
        head = add(hand, along, 7)
        f.paint(*limb(tail, head, 0.6, 0.6, WOOD), line=False)
        f.paint(
            *plate([add(head, across, 1.6), add(head, along, 3), add(head, across, -1.6)], BLADE)
        )


# ---------------------------------------------------------------------------
# Views. A pose is a dict of numbers; missing ones take the defaults.

DEFAULT = {
    "bob": 0.0,  # the body up (negative) or down
    "lean": 0.0,  # the top of the body forward (side view)
    "hair": 0.0,  # the hair lagging behind the body, up or down
    "legs": (0.0, 0.0),  # side: thigh angles (forward +); front/back: foot lift
    "knees": (0.0, 0.0),  # side: knee bend
    "stride": (0.0, 0.0),  # front/back: foot forward (down the screen)
    "arms": (0.0, 0.0),  # side: arm angles (forward +); front/back: hand swing
    "elbows": (15.0, 15.0),
    "hands": None,  # where the hands are, overriding the arms: ((x, y), (x, y))
    "sword": None,  # which way the blade points (degrees, 0: right, 90: down)
    "bow": None,  # (degrees, pull)
    "blink": False,
}


def pose(**changes):
    p = dict(DEFAULT)
    p.update(changes)
    return p


def _face_front(f, hx, hy, p):
    """Eyes, cheek marks and mouth seen from the front."""
    for ex in (hx - 5, hx + 3):
        if p["blink"]:
            f.dot(ex, hy + 2.5, EYE)
            f.dot(ex + 1, hy + 2.5, EYE)
            continue
        for dx in range(2):
            for dy in range(3):
                f.dot(ex + dx, hy + 1 + dy, EYE)
        f.dot(ex + 1, hy + 1, (255, 255, 255))
    for x, y in ((hx - 7, hy + 5.5), (hx - 6, hy + 4.5), (hx + 5, hy + 4.5), (hx + 6, hy + 5.5)):
        f.dot(x, y, MARK)
    f.dot(hx - 1, hy + 6.5, SKIN[3])
    f.dot(hx, hy + 6.5, SKIN[3])


def head_front(f, hx, hy, p, back=False):
    """The head and hair seen from the front (or the back)."""
    f.paint(*ball((hx, hy), 8.4, 8.8, SKIN))
    if not back:
        for side in (-1, 1):
            f.paint(*ball((hx + side * 8.3, hy + 1.8), 1.7, 2.3, SKIN))
    lag = p["hair"]
    cap = ball((hx, hy - 4.5), 9.8, 7.6, HAIR)
    if not back:
        window = (YY > hy - 2.5) & (np.abs(XX - hx) < 6.8)
        cap = (cap[0] & ~window, cap[1])
    parts = [cap]
    # Spikes up and out, leaning a little to the right.
    for bx, by, tx, ty, w in (
        (-8, -6, -14, -9, 3.5),
        (-5, -10, -8, -15.5, 4.0),
        (0, -11, 2.5, -17, 4.2),
        (5, -9, 10.5, -13.5, 4.0),
        (8, -4, 13.5, -5.5, 3.2),
    ):
        parts.append(
            plate(
                [(hx + bx - w, hy + by + 3), (hx + tx, hy + ty + lag), (hx + bx + w, hy + by + 2)],
                HAIR,
                centre=(hx - 2, hy - 8),
                spread=(12, 10),
            )
        )
    # Locks down the sides of the face, over the ears.
    for side in (-1, 1):
        parts.append(
            plate(
                [
                    (hx + side * 6.5, hy - 4),
                    (hx + side * 10, hy - 2),
                    (hx + side * 9.5, hy + 6 + lag * 0.5),
                    (hx + side * 7.5, hy + 3),
                ],
                HAIR,
                centre=(hx, hy - 6),
                spread=(11, 11),
            )
        )
    if back:
        parts.append(ball((hx, hy + 0.5), 9.4, 8.6, HAIR))
        for x0 in (-5, 0, 5):
            parts.append(
                plate(
                    [
                        (hx + x0 - 3.5, hy + 5),
                        (hx + x0 + 0.5, hy + 10.5 + lag * 0.5),
                        (hx + x0 + 3.5, hy + 5),
                    ],
                    HAIR,
                    centre=(hx, hy - 2),
                    spread=(10, 12),
                )
            )
    else:
        # The fringe: points that end above the eyes.
        for x0, tip in ((-5.5, -0.5), (-1.5, 0.5), (2.5, 0.0), (6.0, -1.0)):
            parts.append(
                plate(
                    [
                        (hx + x0 - 2.8, hy - 3.5),
                        (hx + x0 + 0.3, hy + tip),
                        (hx + x0 + 2.8, hy - 3.5),
                    ],
                    HAIR,
                    centre=(hx - 2, hy - 7),
                    spread=(10, 9),
                )
            )
    f.paint(*union(*parts))
    if not back:
        _face_front(f, hx, hy, p)


def head_side(f, hx, hy, p):
    """The head and hair seen from the side, facing right."""
    f.paint(*ball((hx, hy), 8.0, 8.8, SKIN))
    f.paint(*ball((hx + 7.8, hy + 2.5), 1.3, 1.5, SKIN), line=False)
    lag = p["hair"]
    cap = ball((hx - 1.5, hy - 4.5), 9.6, 7.6, HAIR)
    window = (YY > hy - 2.5) & (XX > hx + 0.5)
    parts = [(cap[0] & ~window, cap[1])]
    parts.append(
        plate(
            [
                (hx - 9, hy - 5),
                (hx + 1, hy - 4),
                (hx + 0.5, hy + 3),
                (hx - 3, hy + 8 + lag * 0.5),
                (hx - 8.5, hy + 6),
            ],
            HAIR,
            centre=(hx - 2, hy - 4),
            spread=(10, 10),
        )
    )
    for bx, by, tx, ty, w in (
        (-7, -1, -15, -1, 3.0),
        (-7, -5, -15.5, -8, 3.5),
        (-5, -9, -11, -15.5, 3.8),
        (0, -11, -1, -17, 4.0),
        (4, -10, 8, -14.5, 3.5),
    ):
        parts.append(
            plate(
                [(hx + bx - w, hy + by + 3), (hx + tx, hy + ty + lag), (hx + bx + w, hy + by + 2)],
                HAIR,
                centre=(hx - 2, hy - 8),
                spread=(12, 10),
            )
        )
    # The fringe, swept forward over the brow.
    parts.append(
        plate(
            [
                (hx + 1, hy - 6),
                (hx + 10.5, hy - 1.5),
                (hx + 7, hy - 2.5),
                (hx + 5, hy + 0.5),
                (hx + 2, hy - 2),
            ],
            HAIR,
            centre=(hx, hy - 6),
            spread=(10, 9),
        )
    )
    f.paint(*union(*parts))
    ex = hx + 4
    if p["blink"]:
        f.dot(ex, hy + 2.5, EYE)
        f.dot(ex + 1, hy + 2.5, EYE)
    else:
        for dx in range(2):
            for dy in range(3):
                f.dot(ex + dx, hy + 1 + dy, EYE)
        f.dot(ex + 1, hy + 1, (255, 255, 255))
    f.dot(hx + 2, hy + 5.5, MARK)
    f.dot(hx + 3, hy + 4.5, MARK)
    f.dot(hx + 6, hy + 6.5, SKIN[3])


def _dim(part, k):
    return part[0], (part[1].astype(float) * k).astype(np.uint8)


def _boot(ankle, foot, dim=1.0):
    """A boot from the ankle to the toe, with a gold band round the top."""
    top = (ankle[0], ankle[1] - 3.5)
    boot = union(limb(top, ankle, 3.1, 3.1, BOOT), ball(foot, 4.0, 2.4, BOOT))
    band = limb((top[0], top[1] + 0.8), (top[0], top[1] + 0.8), 3.3, 3.3, GOLD)
    band = (band[0] & (np.abs(YY - (top[1] + 0.8)) < 0.8), band[1])
    return _dim(boot, dim), _dim(band, dim)


def _diamond(f, c, size=1.6, color=None):
    color = color or GUNMETAL[2]
    mask = (np.abs(XX - c[0]) + np.abs(YY - c[1])) <= size
    colors = np.zeros((H, W, 3), np.uint8)
    colors[:] = color
    f.paint(mask, colors, line=False)


def draw_side(p):
    """Facing right. Light comes from the top left."""
    f = Frame()
    bob = p["bob"]
    hip = (CX + 0.5, FEET - 20.5 + bob)
    lean = p["lean"]
    chest = (CX + 1 + lean, FEET - 30.5 + bob)
    neck = (CX + 1.5 + lean * 1.3, FEET - 36 + bob)
    head = (CX + 2 + lean * 1.6, FEET - 45 + bob)
    shoulder = (chest[0] - 0.5, chest[1] - 3)

    def leg(i, dim):
        thigh = p["legs"][i]
        bend = p["knees"][i]
        knee = toward(hip, 90 - thigh, 10.1)
        shin = 90 - thigh + bend
        ankle = toward(knee, shin, 8.8)
        foot = toward(ankle, shin - 90, 2.6)
        foot = (foot[0], foot[1] - 0.6)
        legs = union(limb(hip, knee, 3.2, 2.8, SUIT), limb(knee, ankle, 2.8, 2.6, SUIT))
        f.paint(*_dim(legs, dim))
        boot, band = _boot(ankle, foot, dim)
        f.paint(*boot)
        f.paint(*band, line=False)

    def arm(i, dim):
        if p["hands"] is not None:
            hand = p["hands"][i]
            elbow = ((shoulder[0] + hand[0]) / 2 - 1.5, (shoulder[1] + hand[1]) / 2 + 1)
        else:
            angle = p["arms"][i]
            elbow = toward(shoulder, 90 - angle, 7.5)
            hand = toward(elbow, 90 - angle - p["elbows"][i], 6.5)
        wrist = (elbow[0] + (hand[0] - elbow[0]) * 0.62, elbow[1] + (hand[1] - elbow[1]) * 0.62)
        f.paint(
            *_dim(
                union(limb(shoulder, elbow, 2.8, 2.5, SUIT), limb(elbow, hand, 2.5, 2.3, SUIT)), dim
            )
        )
        f.paint(*_dim(limb(wrist, hand, 2.6, 2.6, GUNMETAL), dim))
        f.paint(*_dim(ball(hand, 2.3, 2.3, GLOVE), dim))
        return hand

    arm(1, 0.78)
    leg(1, 0.8)
    body = union(
        limb(chest, (hip[0], hip[1] - 2), 6.0, 5.0, SUIT),
        plate(
            [
                (hip[0] - 5, hip[1] - 4),
                (hip[0] + 5, hip[1] - 4),
                (hip[0] + 4.5, hip[1] + 2.5),
                (hip[0] - 5, hip[1] + 2.5),
            ],
            SUIT,
        ),
    )
    f.paint(*body)
    leg(0, 1.0)
    # The dark plate over the shoulders and the top of the chest.
    f.paint(
        *plate(
            [
                (chest[0] - 5.5, chest[1] - 6),
                (chest[0] + 5.5, chest[1] - 5.5),
                (chest[0] + 6.5, chest[1] - 1),
                (chest[0] + 2, chest[1] + 2),
                (chest[0] - 5.5, chest[1] - 1),
            ],
            GUNMETAL,
        )
    )
    belt_y = hip[1] - 4
    f.paint(
        *plate(
            [
                (hip[0] - 5.5, belt_y),
                (hip[0] + 6, belt_y - 0.5),
                (hip[0] + 6, belt_y + 2),
                (hip[0] - 5.5, belt_y + 2.5),
            ],
            GUNMETAL,
        )
    )
    f.dot(hip[0] + 4.5, belt_y + 0.8, GEM)
    # A collar.
    f.paint(*ball((neck[0], neck[1] + 0.5), 4.2, 2.4, SUIT))
    head_side(f, head[0], head[1], p)
    f.paint(*ball((shoulder[0], shoulder[1] + 0.5), 4.2, 3.6, GUNMETAL))
    _diamond(f, (shoulder[0], shoulder[1] + 0.5), 1.2, GUNMETAL[0])
    near_hand = arm(0, 1.0)
    if p["sword"] is not None:
        draw_sword(f, near_hand, p["sword"])
        f.paint(*ball(near_hand, 2.4, 2.4, GLOVE))
    if p["bow"] is not None:
        degrees, pull = p["bow"]
        draw_bow(f, near_hand, degrees, pull)
        f.paint(*ball(near_hand, 2.4, 2.4, GLOVE))
    return f


def draw_front(p, back=False):
    """Facing the viewer (down the screen), or away from them (back)."""
    f = Frame()
    bob = p["bob"]
    hip_y = FEET - 20.5 + bob
    chest_y = FEET - 30.5 + bob
    neck_y = FEET - 36.5 + bob
    head_y = FEET - 45.5 + bob

    def leg(side):
        i = 0 if side < 0 else 1
        lift = p["legs"][i]
        ahead = p["stride"][i]
        hip = (CX + side * 3.6, hip_y)
        foot_y = FEET - 2.2 - lift * 3.0 + ahead
        knee = (CX + side * 4.0, (hip_y + foot_y) / 2 - lift * 0.8)
        ankle = (CX + side * 4.2, foot_y - 2.2)
        f.paint(*union(limb(hip, knee, 3.3, 2.9, SUIT), limb(knee, ankle, 2.9, 2.6, SUIT)))
        boot, band = _boot(ankle, (ankle[0] + side * 0.3, foot_y + 0.2))
        f.paint(*boot)
        f.paint(*band, line=False)

    def arm(side):
        i = 0 if side < 0 else 1
        shoulder = (CX + side * 9.2, chest_y - 3)
        if p["hands"] is not None:
            hand = p["hands"][i]
            elbow = ((shoulder[0] + hand[0]) / 2 + side * 1.5, (shoulder[1] + hand[1]) / 2)
        else:
            swing = p["arms"][i]
            elbow = (shoulder[0] + side * 1.0, shoulder[1] + 7 - abs(swing) * 0.3)
            hand = (elbow[0] - side * 0.3 * swing, elbow[1] + 6.0 + swing * 0.8)
        wrist = (elbow[0] + (hand[0] - elbow[0]) * 0.6, elbow[1] + (hand[1] - elbow[1]) * 0.6)
        f.paint(*union(limb(shoulder, elbow, 2.8, 2.5, SUIT), limb(elbow, hand, 2.5, 2.3, SUIT)))
        _diamond(
            f, ((shoulder[0] + elbow[0]) / 2 + side * 0.3, (shoulder[1] + elbow[1]) / 2 + 1), 1.3
        )
        f.paint(*limb(wrist, hand, 2.6, 2.6, GUNMETAL))
        f.paint(*ball(hand, 2.3, 2.3, GLOVE))
        return hand

    leg(-1)
    leg(1)
    torso = [
        (CX - 8.5, chest_y - 5.5),
        (CX + 8.5, chest_y - 5.5),
        (CX + 6.5, hip_y - 3),
        (CX + 6.5, hip_y + 2.5),
        (CX - 6.5, hip_y + 2.5),
        (CX - 6.5, hip_y - 3),
    ]
    f.paint(*plate(torso, SUIT, centre=(CX - 1.5, chest_y), spread=(9, 12)))
    # The dark plate over the shoulders, its lower edge a V.
    f.paint(
        *plate(
            [
                (CX - 9, chest_y - 6),
                (CX + 9, chest_y - 6),
                (CX + 8, chest_y - 1.5),
                (CX, chest_y + 3.5),
                (CX - 8, chest_y - 1.5),
            ],
            GUNMETAL,
            centre=(CX - 2, chest_y - 4),
            spread=(9, 6),
        )
    )
    if not back:
        # Two vents on the chest, slanting in towards the waist.
        for side in (-1, 1):
            for k in range(3):
                y = chest_y + 4 + k * 1.6
                x0 = CX + side * (6.0 - k * 0.6)
                for j in range(3):
                    f.dot(x0 - side * j, y, SLAT)
    belt_y = hip_y - 3.5
    f.paint(
        *plate(
            [(CX - 7, belt_y), (CX + 7, belt_y), (CX + 7, belt_y + 2.4), (CX - 7, belt_y + 2.4)],
            GUNMETAL,
        )
    )
    if not back:
        f.paint(
            *plate(
                [
                    (CX - 1.8, belt_y - 0.4),
                    (CX + 1.8, belt_y - 0.4),
                    (CX + 1.8, belt_y + 2.8),
                    (CX - 1.8, belt_y + 2.8),
                ],
                GOLD,
            )
        )
        f.dot(CX - 0.5, belt_y + 1, GEM)
    for side in (-1, 1):
        f.paint(*ball((CX + side * 8.8, chest_y - 4), 4.0, 3.2, GUNMETAL))
    f.paint(*ball((CX, neck_y + 1), 4.6, 2.2, SUIT))
    head_front(f, CX, head_y, p, back=back)
    hands = [arm(-1), arm(1)]
    if p["sword"] is not None:
        hand = hands[1]
        draw_sword(f, hand, p["sword"])
        f.paint(*ball(hand, 2.4, 2.4, GLOVE))
    if p["bow"] is not None:
        degrees, pull = p["bow"]
        hand = hands[0]
        draw_bow(f, hand, degrees, pull)
        f.paint(*ball(hand, 2.4, 2.4, GLOVE))
    return f


# ---------------------------------------------------------------------------
# Animations


def walk_side(frames=8):
    out = []
    for i in range(frames):
        a = 2 * math.pi * i / frames
        s, c = math.sin(a), math.cos(a)
        out.append(
            pose(
                bob=-round(abs(c) * 1.0) + 0.0,
                lean=1.0,
                hair=round(abs(s) * 1.0),
                legs=(26 * s, -26 * s),
                knees=(50 * max(0.0, c) + 6, 50 * max(0.0, -c) + 6),
                arms=(-24 * s, 24 * s),
                elbows=(20, 20),
            )
        )
    return out


def walk_front(frames=8):
    out = []
    for i in range(frames):
        a = 2 * math.pi * i / frames
        s, c = math.sin(a), math.cos(a)
        out.append(
            pose(
                bob=-round(abs(s) * 1.0),
                hair=round(abs(c) * 1.0) - 0.0,
                legs=(max(0.0, s), max(0.0, -s)),
                stride=(c * 1.5, -c * 1.5),
                arms=(-c * 2.5, c * 2.5),
            )
        )
    return out


def idle(frames=4):
    out = []
    for i in range(frames):
        breathe = [0, 0, 1, 1][i % 4]
        out.append(pose(bob=breathe, hair=[0, 1, 1, 0][i % 4], blink=(i == 3)))
    return out


ANIMATIONS = {}


def build():
    side_idle = [draw_side(pz) for pz in idle()]
    ANIMATIONS["idle_side"] = (side_idle, 5.0, True)
    ANIMATIONS["idle_down"] = ([draw_front(pz) for pz in idle()], 5.0, True)
    ANIMATIONS["idle_up"] = ([draw_front(pz, back=True) for pz in idle()], 5.0, True)
    ANIMATIONS["walk_side"] = ([draw_side(pz) for pz in walk_side()], 14.0, True)
    ANIMATIONS["walk_down"] = ([draw_front(pz) for pz in walk_front()], 12.0, True)
    ANIMATIONS["walk_up"] = ([draw_front(pz, back=True) for pz in walk_front()], 12.0, True)
    # The sword: a wind-up, the swing (with a crescent of light), the blow and
    # the follow-through.
    hand_side = [
        (CX - 6, FEET - 42),
        (CX + 9, FEET - 36),
        (CX + 12, FEET - 29),
        (CX + 8, FEET - 25),
    ]
    sword_side = [-130, -40, 20, 65]
    leans = [-1.5, 1.5, 3, 2]
    ANIMATIONS["attack_side"] = (
        [
            draw_side(
                pose(
                    hands=((hand_side[i]), (CX - 2, FEET - 27)),
                    sword=sword_side[i],
                    lean=leans[i],
                    legs=(14, -14),
                    knees=(4, 10),
                )
            )
            for i in range(4)
        ],
        18.0,
        False,
    )
    hand_down = [
        (CX + 10, FEET - 44),
        (CX + 13, FEET - 30),
        (CX + 4, FEET - 24),
        (CX - 7, FEET - 26),
    ]
    sword_down = [-110, 10, 95, 150]
    ANIMATIONS["attack_down"] = (
        [
            draw_front(
                pose(
                    hands=((CX - 10, FEET - 27), hand_down[i]),
                    sword=sword_down[i],
                    bob=[0, 0, 1, 1][i],
                )
            )
            for i in range(4)
        ],
        18.0,
        False,
    )
    hand_up = [(CX + 11, FEET - 28), (CX + 12, FEET - 40), (CX + 3, FEET - 46), (CX - 9, FEET - 41)]
    sword_up = [70, -30, -95, -160]
    ANIMATIONS["attack_up"] = (
        [
            draw_front(
                pose(
                    hands=((CX - 10, FEET - 27), hand_up[i]),
                    sword=sword_up[i],
                    bob=[0, 0, -1, 0][i],
                ),
                back=True,
            )
            for i in range(4)
        ],
        18.0,
        False,
    )
    ANIMATIONS["shoot_side"] = (
        [
            draw_side(
                pose(hands=((CX + 11, FEET - 33), (CX + 2, FEET - 33)), bow=(0, 0.8), lean=-0.5)
            )
        ],
        1.0,
        False,
    )
    ANIMATIONS["shoot_down"] = (
        [draw_front(pose(hands=((CX - 1, FEET - 27), (CX + 9, FEET - 30)), bow=(90, 0.6)))],
        1.0,
        False,
    )
    ANIMATIONS["shoot_up"] = (
        [
            draw_front(
                pose(hands=((CX - 2, FEET - 42), (CX + 9, FEET - 33)), bow=(-90, 0.6)), back=True
            )
        ],
        1.0,
        False,
    )
    ANIMATIONS["jump_side"] = (
        [
            draw_side(
                pose(bob=-3, legs=(40, 10), knees=(70, 60), arms=(40, -30), elbows=(40, 30), hair=2)
            )
        ],
        1.0,
        False,
    )
    # The plunge: knees drawn up, both hands on the hilt, the blade straight down.
    ANIMATIONS["plunge_side"] = (
        [
            draw_side(
                pose(
                    bob=-6,
                    legs=(55, 35),
                    knees=(95, 85),
                    hands=((CX + 12, FEET - 31), (CX + 9, FEET - 32)),
                    sword=90,
                    hair=-3,
                )
            )
        ],
        1.0,
        False,
    )
    ANIMATIONS["fall_side"] = (
        [
            draw_side(
                pose(
                    bob=-2,
                    legs=(15, -10),
                    knees=(25, 20),
                    arms=(150 + i * 10, 120),
                    elbows=(20, 20),
                    hair=-2 - i,
                )
            )
            for i in range(2)
        ],
        8.0,
        True,
    )


ORDER = [
    "attack_down",
    "attack_side",
    "attack_up",
    "fall_side",
    "idle_down",
    "idle_side",
    "idle_up",
    "jump_side",
    "plunge_side",
    "shoot_down",
    "shoot_side",
    "shoot_up",
    "walk_down",
    "walk_side",
    "walk_up",
]
RES_IDS = {
    "idle_down": "1_idle_down",
    "idle_up": "2_idle_up",
    "idle_side": "3_idle_side",
    "walk_down": "4_walk_down",
    "walk_up": "5_walk_up",
    "walk_side": "6_walk_side",
    "jump_side": "7_jump_side",
    "fall_side": "8_fall_side",
    "attack_down": "9_attack_down",
    "attack_up": "10_attack_up",
    "attack_side": "11_attack_side",
    "shoot_down": "12_shoot_down",
    "shoot_up": "13_shoot_up",
    "shoot_side": "14_shoot_side",
    "plunge_side": "15_plunge_side",
}


def write(out_dir):
    out_dir = Path(out_dir)
    for name, (frames, _speed, _loop) in ANIMATIONS.items():
        strip = Image.new("RGBA", (W * len(frames), H), (0, 0, 0, 0))
        for i, fr in enumerate(frames):
            strip.alpha_composite(fr.image(), (i * W, 0))
        strip.save(out_dir / f"hero_{name}.png")
    lines = ['[gd_resource type="SpriteFrames" format=3]', ""]
    by_id = sorted(RES_IDS.items(), key=lambda kv: int(kv[1].split("_")[0]))
    for name, rid in by_id:
        lines.append(
            f'[ext_resource type="Texture2D" path="res://assets/sprites/player/hero_{name}.png" '
            f'id="{rid}"]'
        )
    lines.append("")
    for name, rid in by_id:
        frames = ANIMATIONS[name][0]
        for i in range(len(frames)):
            lines += [
                f'[sub_resource type="AtlasTexture" id="AtlasTexture_{name}_{i}"]',
                f'atlas = ExtResource("{rid}")',
                f"region = Rect2({i * W}, 0, {W}, {H})",
                "",
            ]
    lines.append("[resource]")
    anims = []
    for name in ORDER:
        frames, speed, loop = ANIMATIONS[name]
        entries = ", ".join(
            '{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%s_%d")\n}' % (name, i)
            for i in range(len(frames))
        )
        anims.append(
            '{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
            % (entries, "true" if loop else "false", name, f"{speed:.1f}")
        )
    lines.append("animations = [" + ", ".join(anims) + "]")
    (out_dir / "hero_frames.tres").write_text("\n".join(lines) + "\n")


def main(out_dir=OUT):
    build()
    write(out_dir)
    print("wrote", len(ANIMATIONS), "animations to", out_dir)


if __name__ == "__main__":
    import sys

    main(sys.argv[1] if len(sys.argv) > 1 else OUT)
