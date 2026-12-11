"""Draws the villagers: front-facing people in the hero's style, 48 x 80
frames, 2 idle frames each (the second one breathes: everything above the
legs one pixel lower).

Every body part (legs, shirt, sleeves, hands, head, hair, hat ...) is drawn
in its own colour with a dark outline, then shaded the way the hero is: lit
from the top left, in five tones (a warm highlight, the colour itself, and
three cooler shades), each part on its own. Lines between two parts become a
dark shade of the part in front instead of black; the outline round the
whole person stays black. Then come the small things: eyes with a glint,
brows, a nose, ears, strands of hair and beard, buttons, collars, cuffs,
folds, belt buckles, stitches, and the details of what each person holds.

Writes <folder>/<name>.png (96 x 80: two frames side by side). Needs Python 3
with numpy and Pillow. From the project folder:
    python3 raw_assets/sprites/make_villagers.py assets/sprites/npcs
Add a second path to also save an enlarged preview of all of them.
"""

import math
import sys

import numpy as np
from PIL import Image

W, H = 48, 80
CX = 24
OUTLINE = (6, 6, 8)
GOLD = (236, 196, 84)
WHITE = (250, 248, 240)
EYE = (36, 26, 34)


def shade(color, f=0.72):
    return tuple(int(c * f) for c in color)


def light(color, f=1.18):
    return tuple(min(255, int(c * f)) for c in color)


def ramp(color):
    """Five tones of a colour, from the brightest: the light is a little
    warmer, the shadows a little cooler (bluer)."""
    r, g, b = color

    def warm(t):
        return (int(r + (255 - r) * t), int(g + (250 - g) * t * 0.95),
                int(b + max(0, 225 - b) * t * 0.7))

    def cool(f):
        return (int(r * f), int(min(255, g * (f + 0.01))), int(min(255, b * (f + 0.05) + 3)))

    return [warm(0.3), tuple(color), cool(0.82), cool(0.66), cool(0.5)]


def grown(mask):
    """The mask and the pixels touching it on the four sides."""
    out = mask.copy()
    out[1:, :] |= mask[:-1, :]
    out[:-1, :] |= mask[1:, :]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    return out


class Canvas:
    """A 48 x 80 picture made of parts, shaded when it is finished."""

    def __init__(self):
        self.part_of = np.full((H, W), -1, int)  # which part each pixel shows
        self.line_of = np.full((H, W), -1, int)  # for outline pixels: whose
        self.alpha = np.zeros((H, W), bool)
        self.detail = np.zeros((H, W, 3), np.uint8)
        self.has_detail = np.zeros((H, W), bool)
        self.parts = []
        yy, xx = np.mgrid[0:H, 0:W]
        self.yy = yy
        self.xx = xx

    def part(self, mask, color, shading=True, outline=True, shade_from=None, gloss=False):
        """Adds a body part over what is drawn: a dark outline round it, then
        the part, shaded when the picture is finished. shading=False shades
        it gently (for small or flat things); gloss=True adds a shine."""
        del shade_from  # the shading now works out the light by itself
        if not mask.any():
            return
        index = len(self.parts)
        self.parts.append({"ramp": ramp(color), "soft": not shading, "gloss": gloss})
        if outline:
            ring = grown(mask) & ~mask
            self.part_of[ring] = -1
            self.line_of[ring] = index
            self.alpha |= ring
            self.has_detail[ring] = False
        self.part_of[mask] = index
        self.line_of[mask] = -1
        self.alpha |= mask
        self.has_detail[mask] = False

    def pixels(self, points, color):
        """Small details drawn over the shaded parts (a later part covers
        them again)."""
        for x, y in points:
            x, y = int(x), int(y)
            if 0 <= x < W and 0 <= y < H:
                self.detail[y, x] = color
                self.has_detail[y, x] = True
                self.alpha[y, x] = True

    def tone(self, x, y, step):
        """A tone (0 brightest to 4 darkest) of the part at x, y, or None."""
        index = self.part_of[y, x]
        if index < 0:
            return None
        return self.parts[index]["ramp"][step]

    def line(self, points, step, fallback=None):
        """Details in a tone of whatever part is under each point."""
        for x, y in points:
            x, y = int(x), int(y)
            if 0 <= x < W and 0 <= y < H:
                color = self.tone(x, y, step)
                if color is None:
                    color = fallback
                if color is not None:
                    self.pixels([(x, y)], color)

    # shapes -----------------------------------------------------------------

    def rect(self, x0, y0, x1, y1):
        return (self.xx >= x0) & (self.xx <= x1) & (self.yy >= y0) & (self.yy <= y1)

    def ellipse(self, cx, cy, rx, ry):
        return ((self.xx - cx) / rx) ** 2 + ((self.yy - cy) / ry) ** 2 <= 1.0

    def trapezoid(self, y0, y1, w0, w1, cx=CX):
        t = (self.yy - y0) / max(y1 - y0, 1)
        half = (w0 + (w1 - w0) * t) / 2.0
        return (self.yy >= y0) & (self.yy <= y1) & (np.abs(self.xx + 0.5 - cx) <= half)

    # finishing --------------------------------------------------------------

    def _run(self, x, y, dx, dy):
        index = self.part_of[y, x]
        count = 0
        while 0 <= x < W and 0 <= y < H and self.part_of[y, x] == index:
            count += 1
            x += dx
            y += dy
        return count

    def _shaded(self, x, y):
        part = self.parts[self.part_of[y, x]]
        left, right = self._run(x, y, -1, 0), self._run(x, y, 1, 0)
        up, down = self._run(x, y, 0, -1), self._run(x, y, 0, 1)
        across = (left - 0.5) / (left + right - 1) if left + right > 2 else 0.5
        along = (up - 0.5) / (up + down - 1) if up + down > 2 else 0.5
        dark = 0.62 * across + 0.38 * along
        tones = part["ramp"]
        if left + right <= 3:
            step = 1 if dark < 0.6 else 2
        else:
            step = 0 if dark < 0.14 else 1 if dark < 0.55 else 2 if dark < 0.8 else 3
            if dark >= 0.93:
                step = 4
        if part["soft"]:
            step = min(max(step, 1), 2) if left + right > 3 or up + down > 3 else 1
            if dark < 0.14 and left + right > 3:
                step = 0
        if part["gloss"] and left <= 2 and up <= 2 and right >= 2 and down >= 2:
            return tuple(min(255, c + 70) for c in tones[0])
        return tones[step]

    def image(self):
        out = np.zeros((H, W, 4), np.uint8)
        for y in range(H):
            for x in range(W):
                if not self.alpha[y, x]:
                    continue
                if self.part_of[y, x] >= 0:
                    color = self._shaded(x, y)
                elif self.line_of[y, x] >= 0 and self._inside(x, y):
                    # A line between two parts: a dark shade of its part.
                    color = shade(self.parts[self.line_of[y, x]]["ramp"][4], 0.7)
                else:
                    color = OUTLINE
                out[y, x, :3] = color
                out[y, x, 3] = 255
        out[self.has_detail, :3] = self.detail[self.has_detail]
        out[self.has_detail, 3] = 255
        return out

    def _inside(self, x, y):
        """True when nothing round this pixel is empty (not the edge)."""
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if not (0 <= nx < W and 0 <= ny < H) or not self.alpha[ny, nx]:
                return False
        return True


def person(spec, breathe):
    """spec: a dict of colours and looks. breathe: 0 or 1 (pixels down)."""
    c = Canvas()
    b = breathe
    s = spec.get("scale", 1.0)
    skin = spec["skin"]
    top = int(round(H - 2 - 72 * s))  # top of the head

    def y(v):  # a height on a 72-pixel person, from the top of the head
        return int(round(top + v * s))

    foot = H - 3
    hip = y(46)
    shoulder = y(22)
    neck = y(19)
    head_cy = y(11)
    leg_w = max(3, int(round(5 * s)))
    torso_top_w = int(round(spec.get("shoulders", 22) * s))
    torso_bottom_w = int(round(spec.get("waist", 18) * s))
    plain_shirt = not (spec.get("long_robe") or spec.get("overalls") or spec.get("apron")
                       or spec.get("armor") or spec.get("dress"))

    # Legs and shoes (they do not breathe).
    if not spec.get("long_robe"):
        for side in (-1, 1):
            x0 = CX + (1 if side > 0 else -leg_w - 1)
            c.part(c.rect(x0, hip, x0 + leg_w - 1, foot - 3), spec["legs"])
            c.part(c.rect(x0 - (1 if side < 0 else 0), foot - 3,
                          x0 + leg_w - 1 + (1 if side > 0 else 0), foot), spec["shoes"],
                   shading=False)
            # A crease down the leg and a shine on the toe cap.
            c.line([(x0 + leg_w // 2, i) for i in range(hip + 4, foot - 4)], 2)
            toe = x0 - 1 if side < 0 else x0 + leg_w
            c.pixels([(toe if side < 0 else toe - 1, foot - 2)], ramp(spec["shoes"])[0])
            c.line([(i, foot) for i in range(x0 - 1, x0 + leg_w + 1)], 3)

    # Body: a shirt, a dress or a robe.
    body_bottom = hip + int(round(3 * s))
    if spec.get("dress"):
        body_bottom = y(64)
        c.part(c.trapezoid(shoulder + b, y(40) + b, torso_top_w, torso_bottom_w), spec["shirt"])
        c.part(c.trapezoid(y(40) + b, body_bottom, torso_bottom_w, torso_bottom_w + 12 * s),
               spec["skirt"])
        # Folds in the skirt and a pale trim along its hem.
        for fx, lean in ((-5, -1), (0, 0), (5, 1)):
            c.line([(CX + fx + round(lean * (i - y(46)) / 8), i)
                    for i in range(y(46) + b, body_bottom - 1)], 3)
        c.line([(i, body_bottom - 1) for i in range(W)], 0)
    elif spec.get("long_robe"):
        body_bottom = foot
        c.part(c.rect(CX - 6, foot - 2, CX - 2, foot), spec["shoes"], shading=False)
        c.part(c.rect(CX + 2, foot - 2, CX + 6, foot), spec["shoes"], shading=False)
        c.part(c.trapezoid(shoulder + b, foot - 1, torso_top_w, torso_bottom_w + 14 * s),
               spec["shirt"])
        # Long folds down the robe, and a band of trim at its hem.
        for fx in (-6, -2, 3, 7):
            c.line([(CX + fx + (1 if (i // 9) % 2 else 0), i)
                    for i in range(y(44) + b, foot - 3)], 3)
        trim = spec.get("belt", (200, 170, 80))
        hem = c.trapezoid(foot - 3, foot - 2, torso_bottom_w + 13 * s, torso_bottom_w + 14 * s)
        c.pixels(list(zip(c.xx[hem], c.yy[hem])), ramp(trim)[1])
        c.pixels([(x, foot - 3) for x in c.xx[hem & (c.yy == foot - 3)] if x % 3 == 0],
                 ramp(trim)[0])
    else:
        c.part(c.trapezoid(shoulder + b, body_bottom + b, torso_top_w, torso_bottom_w),
               spec["shirt"])

    # Extras on the body.
    if spec.get("apron"):
        apron_top = y(30) + b
        c.part(c.trapezoid(apron_top, body_bottom - 2, 12 * s, 18 * s), spec["apron"],
               shading=False)
        # A pocket, and the strings tied round the waist.
        pocket_y = apron_top + int(9 * s)
        c.line([(i, pocket_y) for i in range(CX - 3, CX + 3)], 3)
        c.line([(CX - 3, pocket_y + 1), (CX + 2, pocket_y + 1), (CX - 3, pocket_y + 2),
                (CX + 2, pocket_y + 2)], 3)
        c.line([(i, apron_top) for i in range(CX - 5, CX + 5) if i % 2 == 0], 2)
    if spec.get("overalls"):
        bib_top = y(30) + b
        left, right = CX - int(6 * s), CX + int(5 * s)
        c.part(c.rect(left, bib_top, right, body_bottom + b), spec["overalls"])
        # Straps over the shoulders, brass buttons, a pocket on the bib.
        for sx in (left + 1, right - 1):
            c.pixels([(sx, i) for i in range(shoulder + 1 + b, bib_top)],
                     ramp(spec["overalls"])[1])
            c.pixels([(sx + (1 if sx < CX else -1), i) for i in range(shoulder + 1 + b, bib_top)],
                     ramp(spec["overalls"])[3])
        c.pixels([(left + 1, bib_top + 1), (right - 1, bib_top + 1)], GOLD)
        c.line([(i, bib_top + 4) for i in range(CX - 2, CX + 2)], 3)
        c.line([(CX - 2, bib_top + 5), (CX + 1, bib_top + 5), (CX - 2, bib_top + 6),
                (CX + 1, bib_top + 6)], 3)
        c.line([(i, bib_top + 7) for i in range(CX - 2, CX + 2)], 3)
    if spec.get("belt"):
        belt_y = hip - 2 + b
        x0, x1 = CX - torso_bottom_w // 2, CX + torso_bottom_w // 2 - 1
        c.part(c.rect(x0, belt_y, x1, belt_y + 1), spec["belt"], shading=False,
               outline=False)
        if not spec.get("long_robe") or spec.get("buckle", True):
            c.pixels([(CX - 2, belt_y), (CX - 1, belt_y), (CX, belt_y), (CX - 2, belt_y + 1),
                      (CX, belt_y + 1)], GOLD)
            c.pixels([(CX - 1, belt_y + 1)], shade(GOLD, 0.6))
            c.pixels([(CX - 2, belt_y)], WHITE)
    if spec.get("armor"):
        plate = c.trapezoid(shoulder + b, y(36) + b, torso_top_w - 2, torso_bottom_w - 2)
        c.part(plate, spec["armor"], gloss=True)
        # A ridge down the middle, a seam across, rivets at the shoulders.
        c.line([(CX - 1, i) for i in range(shoulder + 2 + b, y(35) + b)], 0)
        c.line([(i, y(31) + b) for i in range(CX - 8, CX + 8)], 3)
        c.pixels([(CX - torso_top_w // 2 + 3, shoulder + 2 + b),
                  (CX + torso_top_w // 2 - 4, shoulder + 2 + b)], WHITE)
    if spec.get("stars"):
        # Little gold stars stitched on the robe.
        for sx, sy in ((-5, 34), (4, 50), (-7, 58), (6, 38), (-2, 66)):
            px, py = CX + sx, y(sy) + b
            c.pixels([(px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)], spec["stars"])
            c.pixels([(px, py)], WHITE)
    if plain_shirt:
        # Buttons down the front.
        for by in (27, 33, 39):
            c.pixels([(CX - 1, y(by) + b)], ramp(spec["shirt"])[0])
            c.line([(CX - 1, y(by) + b + 1)], 4)

    # Arms with hands.
    arm_w = max(3, int(round(5 * s)))
    arm_bottom = y(spec.get("arm_length", 40))
    for side in (-1, 1):
        if side < 0:
            x1 = CX - torso_top_w // 2 + 1
            x0 = x1 - arm_w + 1
        else:
            x0 = CX + torso_top_w // 2 - 1
            x1 = x0 + arm_w - 1
        c.part(c.rect(x0, shoulder + 1 + b, x1, arm_bottom + b), spec["sleeves"])
        # A cuff at the wrist and a fold at the elbow.
        c.line([(i, arm_bottom + b) for i in range(x0, x1 + 1)], 3)
        c.line([(i, arm_bottom - 1 + b) for i in range(x0, x1 + 1)], 0)
        c.line([(x0 + 1 if side < 0 else x1 - 1, y(31) + b)], 3)
        c.part(c.ellipse((x0 + x1) / 2.0, arm_bottom + 2 + b, arm_w / 2.0 + 0.2, 2.4), skin,
               shading=False)
        c.line([((x0 + x1) // 2, arm_bottom + 3 + b)], 3)

    # A held thing: a staff, a spear, a fishing rod, a bow, a lantern, an orb.
    held = spec.get("held")
    if held:
        hx = CX + torso_top_w // 2 + arm_w // 2 + 1
        draw_held(c, held, hx, y, b, foot, arm_bottom)
        # The hand over the pole.
        c.part(c.ellipse(hx + 0.5, arm_bottom + 1 + b, 2.6, 2.4), skin, shading=False)
        c.line([(hx, arm_bottom + 1 + b), (hx + 1, arm_bottom + 2 + b)], 3)

    # Neck, ears and head.
    c.part(c.rect(CX - 2, neck + b, CX + 1, shoulder + 1 + b), skin, shading=False)
    c.line([(CX - 2, shoulder + b), (CX - 1, shoulder + 1 + b), (CX, shoulder + 1 + b),
            (CX + 1, shoulder + b)], 3)
    head_rx = 7.2 * s + 0.3
    head_ry = 8.2 * s + 0.3
    hy = head_cy + b
    for side in (-1, 1):
        ear_x = CX - 0.5 + side * (head_rx + 0.4)
        c.part(c.ellipse(ear_x, hy + 1.5 * s, 1.6, 2.2), skin, shading=False)
    c.part(c.ellipse(CX - 0.5, hy, head_rx, head_ry), skin)

    hair = spec.get("hair")
    style = spec.get("hair_style", "short")
    if style == "short":
        mask = c.ellipse(CX - 0.5, hy - 4 * s, head_rx + 0.6, head_ry * 0.62) & (c.yy <= hy - 2 * s)
        c.part(mask, hair)
        strands(c, mask, hy - 9 * s, hy - 2 * s)
    elif style == "bun":
        c.part(c.ellipse(CX - 0.5, hy - 10 * s, 4 * s, 3.5 * s), hair)
        mask = c.ellipse(CX - 0.5, hy - 3 * s, head_rx + 0.8, head_ry * 0.7) & (c.yy <= hy - 1 * s)
        c.part(mask, hair)
        c.part(c.rect(CX - head_rx - 1, hy - 4 * s, CX - head_rx + 2, hy + 5 * s), hair)
        c.part(c.rect(CX + head_rx - 3, hy - 4 * s, CX + head_rx, hy + 5 * s), hair)
        strands(c, mask, hy - 8 * s, hy - 1 * s)
        # A ribbon round the bun.
        c.line([(i, int(hy - 8 * s)) for i in range(CX - 3, CX + 3)], 4)
    elif style == "bald":
        c.part(c.rect(CX - head_rx, hy - 2 * s, CX - head_rx + 2, hy + 3 * s), hair,
               shading=False)
        c.part(c.rect(CX + head_rx - 3, hy - 2 * s, CX + head_rx - 1, hy + 3 * s), hair,
               shading=False)
        # A shine on the bald head.
        c.pixels([(CX - 4, int(hy - 6 * s)), (CX - 3, int(hy - 6 * s)), (CX - 4, int(hy - 5 * s))],
                 ramp(skin)[0])
    elif style == "messy":
        mask = c.ellipse(CX - 0.5, hy - 4 * s, head_rx + 1.2, head_ry * 0.66) & (c.yy <= hy - 1)
        for dx in (-5, -1, 3):
            mask |= c.trapezoid(hy - 13 * s, hy - 7 * s, 0, 5, cx=CX + dx)
        c.part(mask, hair)
        strands(c, mask, hy - 9 * s, hy - 1)

    face(c, spec, skin, hair, hy, s)

    beard = spec.get("beard")
    if beard:
        mouth_y = int(round(hy + 5 * s))
        mask = c.ellipse(CX - 0.5, hy + 7 * s, 6.5 * s, 5.5 * s) & (c.yy >= mouth_y + 1)
        if spec.get("long_beard"):
            mask |= c.trapezoid(mouth_y + 1, mouth_y + int(14 * s), 12 * s, 3)
        c.part(mask, beard)
        moustache = [(CX - 3, mouth_y - 1), (CX - 2, mouth_y - 1), (CX - 1, mouth_y - 1),
                     (CX, mouth_y - 1), (CX + 1, mouth_y - 1)]
        c.pixels(moustache, ramp(beard)[1])
        c.pixels([(CX - 3, mouth_y), (CX + 1, mouth_y)], ramp(beard)[2])
        c.pixels([(CX - 2, mouth_y - 1)], ramp(beard)[0])
        # Strands in the beard.
        rows = np.nonzero(mask.any(axis=1))[0]
        for fx in (-3, 0, 3):
            c.line([(CX + fx - 1 + (i % 2 if fx else 0), i) for i in rows if i > mouth_y + 2
                    and mask[i, CX + fx - 1]], 2)

    hat(c, spec, hy, s, head_rx, head_ry)
    return c.image()


def strands(c, mask, top, bottom):
    """Strands of hair: darker lines down the hair, and a light streak."""
    for fx in (-4, 0, 3):
        points = [(CX + fx + (1 if i > (top + bottom) / 2 else 0), i)
                  for i in range(int(top) + 2, int(bottom) + 1)]
        c.line([(x, yy) for x, yy in points if mask[yy, x]], 3)
    streak = [(CX - 5 + i, int(top) + 2 + (1 if i in (0, 4) else 0)) for i in range(5)]
    c.line([(x, yy) for x, yy in streak if mask[yy, x]], 0)


def face(c, spec, skin, hair, hy, s):
    """Eyes with a glint, brows, a nose, a mouth, rosy cheeks."""
    tones = ramp(skin)
    eye_y = int(round(hy + 1 * s))
    for ex in (CX - 5, CX + 2):
        c.pixels([(ex, eye_y), (ex + 1, eye_y), (ex, eye_y + 1), (ex + 1, eye_y + 1)], EYE)
        c.pixels([(ex, eye_y)], WHITE)
        brow = ramp(hair)[3] if hair and spec.get("hair_style") != "bald" else tones[4]
        if spec.get("beard"):
            brow = ramp(spec["beard"])[2]
        c.pixels([(ex, eye_y - 2), (ex + 1, eye_y - 2)], brow)
    # The nose: lit on the left, a shadow on the right.
    c.pixels([(CX - 1, eye_y + 2), (CX - 1, eye_y + 3)], tones[0])
    c.pixels([(CX, eye_y + 3)], tones[3])
    mouth_y = int(round(hy + 5 * s))
    lips = (int(skin[0] * 0.72), int(skin[1] * 0.45), int(skin[2] * 0.45))
    c.pixels([(CX - 2, mouth_y), (CX - 1, mouth_y), (CX, mouth_y)], lips)
    c.pixels([(CX - 1, mouth_y + 1)], tones[2])
    if spec.get("blush"):
        c.pixels([(CX - 6, eye_y + 3), (CX - 5, eye_y + 3), (CX + 3, eye_y + 3),
                  (CX + 4, eye_y + 3)], (234, 138, 126))


def hat(c, spec, hy, s, head_rx, head_ry):
    kind = spec.get("hat")
    if not kind:
        return
    color = spec["hat_color"]
    tones = ramp(color)
    if kind == "straw":
        brim = c.ellipse(CX - 0.5, hy - 5 * s, 13 * s, 3 * s)
        c.part(brim, color)
        crown = c.ellipse(CX - 0.5, hy - 8 * s, 6.5 * s, 4.5 * s) & (c.yy <= hy - 5 * s)
        c.part(crown, color)
        # Woven straw: little dashes, and a red band.
        for yy in range(H):
            for xx in range(W):
                if (brim[yy, xx] or crown[yy, xx]) and (xx * 2 + yy * 3) % 7 == 0:
                    c.line([(xx, yy)], 2)
        band = c.rect(CX - 6 * s, hy - 7 * s, CX + 5 * s, hy - 6 * s)
        c.part(band, (170, 70, 60), shading=False, outline=False)
    elif kind == "cap":
        c.part(c.ellipse(CX - 0.5, hy - 5 * s, head_rx + 0.5, 5 * s) & (c.yy <= hy - 3 * s),
               color)
        c.part(c.rect(CX - head_rx, hy - 4 * s, CX + head_rx - 1, hy - 3 * s), shade(color),
               shading=False)
        # A button on top and a seam down the middle.
        c.pixels([(CX - 1, int(hy - 10 * s))], tones[0])
        c.line([(CX - 1, i) for i in range(int(hy - 9 * s), int(hy - 4 * s))], 3)
    elif kind == "helmet":
        c.part(c.ellipse(CX - 0.5, hy - 3 * s, head_rx + 1.2, head_ry * 0.85) &
               (c.yy <= hy - 1 * s), color, gloss=True)
        c.part(c.rect(CX - 1, hy - 1 * s, CX, hy + 4 * s), shade(color), shading=False)
        c.part(c.trapezoid(hy - 15 * s, hy - 9 * s, 2, 4), (200, 60, 70), shading=False)
        # A rim round the helmet, rivets, and the plume's feathers.
        rim = int(hy - 2 * s)
        c.line([(i, rim) for i in range(int(CX - head_rx - 1), int(CX + head_rx + 1))], 3)
        c.pixels([(int(CX - head_rx + 1), rim - 1), (int(CX + head_rx - 2), rim - 1)], WHITE)
        c.line([(CX - 1, int(hy - 14 * s) + i) for i in range(0, 5, 2)], 0)
    elif kind == "hood":
        mask = c.ellipse(CX - 0.5, hy - 1 * s, head_rx + 2.5, head_ry + 1.5)
        hole = c.ellipse(CX - 0.5, hy + 1.5 * s, head_rx - 1.2, head_ry - 1.5)
        c.part(mask & ~hole & (c.yy <= hy + 8 * s), color)
        # The hood's shadow on the face, and a fold on top.
        inner = hole & grown(~hole) & (c.yy <= hy - 2 * s)
        c.pixels(list(zip(c.xx[inner], c.yy[inner])), ramp(spec["skin"])[3])
        c.line([(CX - 1, int(hy - head_ry - 1) + i) for i in range(3)], 3)
    elif kind == "miner":
        # A hard hat with a brim and a lamp on the front.
        c.part(c.ellipse(CX - 0.5, hy - 4 * s, head_rx + 1.0, head_ry * 0.75) &
               (c.yy <= hy - 2 * s), color, gloss=True)
        c.part(c.rect(CX - head_rx - 2, hy - 3 * s, CX + head_rx + 1, hy - 2 * s), shade(color),
               shading=False)
        c.part(c.ellipse(CX - 0.5, hy - 7 * s, 2.2, 2.2), (255, 236, 140), shading=False)
        lamp_y = int(round(hy - 8 * s))
        c.pixels([(CX - 1, lamp_y), (CX, lamp_y)], (255, 255, 230))
        c.pixels([(CX - 4, lamp_y + 1), (CX + 3, lamp_y + 1)], (255, 244, 180))
    elif kind == "pointed":
        # A tall pointed hat with a wide brim, its tip bent to one side, a
        # band and a star.
        stars = spec.get("stars", GOLD)
        c.part(c.trapezoid(hy - 15 * s, hy - 4 * s, 2, head_rx * 2 + 3), color)
        c.part(c.ellipse(CX + 2.5, hy - 15 * s, 2.4, 1.6), color)
        c.part(c.ellipse(CX - 0.5, hy - 4 * s, head_rx + 5.5, 2.4 * s), color)
        band = int(hy - 6 * s)
        c.pixels([(i, band) for i in range(int(CX - head_rx), int(CX + head_rx))], stars)
        sx, sy = CX - 1, int(hy - 10 * s)
        c.pixels([(sx - 1, sy), (sx + 1, sy), (sx, sy - 1), (sx, sy + 1)], stars)
        c.pixels([(sx, sy)], WHITE)
    elif kind == "bucket":
        c.part(c.trapezoid(hy - 6 * s, hy - 3 * s, head_rx * 2 + 4, head_rx * 2 + 9), color)
        c.part(c.ellipse(CX - 0.5, hy - 7 * s, head_rx, 4 * s) & (c.yy <= hy - 5 * s), color)
        # Stitches round the brim.
        stitch = int(hy - 4 * s)
        c.line([(i, stitch) for i in range(int(CX - head_rx - 3), int(CX + head_rx + 3))
                if i % 2 == 0], 3)


def draw_held(c, held, hx, y, b, foot, arm_bottom):
    """What a villager holds in the right hand."""
    if held == "staff":
        wood = (120, 82, 44)
        c.part(c.rect(hx, y(8) + b, hx + 1, foot), wood, shading=False)
        c.line([(hx, i) for i in range(y(14) + b, foot, 7)], 3)
        c.part(c.ellipse(hx + 0.5, y(7) + b, 3, 3), (110, 230, 210), gloss=True)
        c.pixels([(hx - 3, y(3) + b), (hx + 4, y(5) + b), (hx - 2, y(11) + b)], (200, 255, 240))
    elif held == "spear":
        c.part(c.rect(hx, y(2) + b, hx + 1, foot), (126, 90, 52), shading=False)
        c.part(c.trapezoid(y(-6) + b, y(3) + b, 0, 6, cx=hx + 1), (200, 206, 222), gloss=True)
        c.line([(hx, y(-3) + b + i) for i in range(4)], 0)
        # Leather wrapped below the blade.
        c.pixels([(hx, y(4) + b), (hx + 1, y(5) + b), (hx, y(6) + b)], (90, 60, 40))
    elif held == "sword":
        # A knight's sword resting point down by the leg: pommel, grip, a
        # gold crossguard under the hand, and the blade.
        top = arm_bottom + 1 + b
        c.part(c.rect(hx, top + 3, hx + 1, foot - 2), (200, 206, 222), gloss=True)
        c.line([(hx, i) for i in range(top + 4, foot - 3)], 0)
        c.part(c.rect(hx - 3, top + 1, hx + 4, top + 2), GOLD, shading=False)
        c.part(c.rect(hx, top - 4, hx + 1, top), (110, 70, 44), shading=False)
        c.part(c.ellipse(hx + 0.5, top - 5, 1.6, 1.6), GOLD, shading=False)
    elif held == "rod":
        c.part(c.rect(hx, y(10) + b, hx + 1, arm_bottom + 4 + b), (150, 104, 60),
               shading=False)
        c.pixels([(hx + 2, y(10) + b + i) for i in range(0, 14, 2)], (220, 220, 230))
        # The reel under the hand.
        c.part(c.ellipse(hx - 1.5, arm_bottom + 5 + b, 1.6, 1.6), (150, 156, 170),
               shading=False)
    elif held == "bow":
        # A tall bow, its back bulging away from the body, and the string.
        for i in range(y(14), y(52) + 1):
            t = (i - y(14)) / max(1, y(52) - y(14))
            bulge = int(round(math.sin(t * math.pi) * 4))
            c.part(c.rect(hx + bulge, i + b, hx + bulge + 1, i + b), (128, 84, 46),
                   shading=False, outline=False)
            c.pixels([(hx - 1, i + b)], (226, 222, 210))
        # Light along the bow's back and a wrapped grip.
        for i in range(y(16), y(50), 3):
            t = (i - y(14)) / max(1, y(52) - y(14))
            c.pixels([(hx + int(round(math.sin(t * math.pi) * 4)), i + b)], (176, 124, 72))
    elif held == "lantern":
        # A small lantern hanging from the hand, glowing yellow.
        top_y = arm_bottom + 3 + b
        c.part(c.rect(hx - 1, top_y, hx + 2, top_y + 1), (70, 64, 60), shading=False)
        c.part(c.rect(hx - 2, top_y + 2, hx + 3, top_y + 8), (90, 80, 70), shading=False)
        c.part(c.rect(hx - 1, top_y + 3, hx + 2, top_y + 7), (255, 214, 90), shading=False,
               outline=False)
        c.pixels([(hx, top_y + 4), (hx + 1, top_y + 4), (hx, top_y + 5)], (255, 250, 210))
        c.pixels([(hx - 1, top_y + 5), (hx + 2, top_y + 5)], (90, 80, 70))
    elif held == "telescope":
        # A brass spyglass held upright: three tubes, each thinner, dark bands
        # where they slide, and a glint of glass at the top.
        brass = (206, 164, 74)
        top = arm_bottom - 11 + b
        c.part(c.rect(hx - 1, arm_bottom - 2 + b, hx + 2, arm_bottom + 6 + b), brass,
               shading=False)
        c.part(c.rect(hx - 1, top + 5, hx + 1, arm_bottom - 3 + b), brass, shading=False)
        c.part(c.rect(hx, top, hx + 1, top + 4), brass, shading=False)
        c.pixels([(hx, top), (hx + 1, top)], (210, 236, 255))
        c.pixels([(i, arm_bottom - 3 + b) for i in range(hx - 1, hx + 3)], shade(brass, 0.5))
        c.pixels([(i, top + 5) for i in range(hx - 1, hx + 2)], shade(brass, 0.5))
        c.pixels([(hx - 1, i) for i in range(arm_bottom + b, arm_bottom + 6 + b, 2)],
                 light(brass))
    elif held == "mug":
        # A wooden tankard of cider held at the hand, foam on top.
        wood = (176, 118, 62)
        top = arm_bottom - 2 + b
        c.part(c.rect(hx - 2, top, hx + 2, top + 6), wood, shading=False)
        c.pixels([(hx + 3, top + 1), (hx + 3, top + 4), (hx + 4, top + 2), (hx + 4, top + 3)],
                 shade(wood, 0.7))
        c.pixels([(i, top + 2) for i in range(hx - 2, hx + 3)], shade(wood, 0.7))
        c.part(c.rect(hx - 2, top - 2, hx + 2, top - 1), WHITE, shading=False)
        c.pixels([(hx - 1, top - 3), (hx + 1, top - 3)], WHITE)
    elif held == "ledger":
        # A shopkeeper's ledger held under the hand: a red cover, cream pages.
        top = arm_bottom - 1 + b
        c.part(c.rect(hx - 2, top, hx + 3, top + 8), (150, 52, 52), shading=False)
        c.pixels([(hx + 3, i) for i in range(top + 1, top + 8)], (240, 230, 200))
        c.pixels([(hx - 1, top + 3), (hx, top + 3), (hx + 1, top + 3)], GOLD)
    elif held == "key":
        # A big brass key hanging from the hand on a ring.
        brass = (214, 172, 70)
        top = arm_bottom + 2 + b
        c.part(c.ellipse(hx + 0.5, top + 1, 2, 2), brass, shading=False)
        c.part(c.rect(hx, top + 3, hx + 1, top + 10), brass, shading=False)
        c.pixels([(hx + 2, top + 8), (hx + 2, top + 10), (hx + 3, top + 10)], brass)
        c.pixels([(hx, top + 4)], light(brass, 1.3))
    elif held == "lute":
        # A lute held across the body at the hand: a round wooden belly, a
        # dark sound hole, the neck pointing up and out.
        wood = (196, 136, 70)
        cy = arm_bottom + 1 + b
        c.part(c.ellipse(hx - 0.5, cy, 4, 4.5), wood, gloss=True)
        c.pixels([(hx - 1, cy), (hx, cy)], (60, 36, 26))
        c.part(c.rect(hx + 2, cy - 12, hx + 3, cy - 4), shade(wood, 0.75), shading=False)
        c.pixels([(hx + 2, cy - 13), (hx + 3, cy - 13), (hx + 4, cy - 13)], shade(wood, 0.5))
    elif held == "hammer":
        # A smith's hammer hanging from the hand: a short handle and an iron
        # head with a bright striking face.
        iron = (110, 114, 128)
        top = arm_bottom + 1 + b
        c.part(c.rect(hx, top, hx + 1, top + 9), (126, 86, 50), shading=False)
        c.part(c.rect(hx - 3, top + 9, hx + 4, top + 13), iron, gloss=True)
        c.pixels([(hx + 4, top + 10), (hx + 4, top + 11), (hx + 4, top + 12)], light(iron, 1.5))
    elif held == "cards":
        # A fan of three playing cards held up at the hand, cream with red
        # and dark marks.
        top = arm_bottom - 6 + b
        for i, dx in enumerate((-3, 0, 3)):
            c.part(c.rect(hx + dx - 1, top + abs(dx) // 3, hx + dx + 2, top + 5 + abs(dx) // 3),
                   (244, 236, 214), shading=False)
            mark = (186, 40, 48) if i != 1 else (40, 36, 52)
            c.pixels([(hx + dx, top + 2 + abs(dx) // 3)], mark)
    elif held == "orb":
        # A crystal ball held up at the hand, glowing violet.
        oy = arm_bottom - 4 + b
        c.part(c.ellipse(hx + 0.5, oy, 4.6, 4.6), (150, 110, 230), gloss=True)
        c.pixels([(hx + 1, oy + 1), (hx + 2, oy), (hx + 2, oy + 2), (hx - 1, oy + 2)],
                 (210, 186, 255))
        c.pixels([(hx - 2, oy - 2), (hx - 1, oy - 3)], WHITE)


VILLAGERS = {
    "elder": dict(
        skin=(236, 196, 150), shirt=(92, 70, 140), sleeves=(92, 70, 140), legs=(60, 50, 90),
        shoes=(70, 50, 40), long_robe=True, hat="hood", hat_color=(74, 56, 118),
        beard=(232, 232, 240), long_beard=True, held="staff", belt=(200, 170, 80),
        shoulders=20, waist=18, hair=(232, 232, 240), hair_style="bald",
    ),
    "guard": dict(
        skin=(224, 168, 120), shirt=(150, 40, 52), sleeves=(140, 146, 170),
        legs=(70, 70, 90), shoes=(60, 44, 36), armor=(170, 176, 200), hat="helmet",
        hat_color=(160, 168, 192), held="spear", belt=(90, 60, 40), shoulders=24, waist=20,
        hair=(80, 50, 30),
    ),
    "farmer": dict(
        skin=(222, 160, 110), shirt=(214, 120, 70), sleeves=(214, 120, 70),
        legs=(64, 90, 150), shoes=(90, 60, 40), overalls=(64, 90, 150), hat="straw",
        hat_color=(232, 198, 102), beard=(150, 130, 120), hair=(150, 130, 120),
        hair_style="bald", shoulders=23, waist=21,
    ),
    "baker": dict(
        skin=(244, 206, 160), shirt=(170, 60, 70), sleeves=(240, 236, 226),
        skirt=(150, 50, 62), legs=(80, 60, 60), shoes=(80, 50, 40), dress=True,
        apron=(244, 240, 230), hair=(150, 70, 40), hair_style="bun", blush=True,
        shoulders=20, waist=16,
    ),
    "child": dict(
        skin=(240, 190, 140), shirt=(70, 160, 110), sleeves=(70, 160, 110),
        legs=(110, 80, 60), shoes=(60, 40, 30), hat="cap", hat_color=(220, 80, 70),
        hair=(90, 60, 30), hair_style="messy", blush=True, scale=0.74, shoulders=22,
        waist=20, arm_length=39,
    ),
    "fisher": dict(
        skin=(200, 140, 96), shirt=(60, 130, 160), sleeves=(60, 130, 160),
        legs=(90, 80, 60), shoes=(60, 50, 40), apron=(190, 160, 90), hat="bucket",
        hat_color=(206, 180, 110), hair=(40, 30, 30), hair_style="short", held="rod",
        shoulders=22, waist=19,
    ),
    "hunter": dict(
        skin=(214, 158, 116), shirt=(76, 112, 60), sleeves=(104, 76, 50),
        legs=(92, 72, 52), shoes=(62, 44, 30), hat="hood", hat_color=(54, 94, 54),
        belt=(130, 90, 52), hair=(110, 70, 40), hair_style="short", held="bow",
        shoulders=22, waist=19,
    ),
    # Bosun Wren of Captain Corwin's old crew, held in a cell in Blackgale
    # Fort: a red bandana, a white shirt gone grey and a blue sailor's coat.
    "bosun": dict(
        skin=(150, 100, 72), shirt=(212, 212, 222), sleeves=(44, 70, 120),
        legs=(56, 64, 100), shoes=(50, 40, 30), belt=(120, 84, 50), hat="cap",
        hat_color=(190, 48, 52), hair=(30, 26, 30), hair_style="messy",
        beard=(30, 26, 30), shoulders=24, waist=20,
    ),
    "miner": dict(
        skin=(214, 160, 120), shirt=(150, 96, 60), sleeves=(150, 96, 60),
        legs=(70, 66, 74), shoes=(52, 40, 32), overalls=(86, 84, 96), hat="miner",
        hat_color=(214, 170, 60), beard=(170, 160, 150), hair=(170, 160, 150),
        hair_style="bald", held="lantern", belt=(70, 50, 36), shoulders=24, waist=21,
    ),
    "angler": dict(
        skin=(232, 182, 138), shirt=(226, 228, 236), sleeves=(60, 84, 150),
        legs=(214, 172, 48), shoes=(52, 60, 70), overalls=(226, 184, 52), hat="cap",
        hat_color=(46, 64, 116), hair=(186, 84, 46), hair_style="bun", blush=True,
        held="rod", shoulders=21, waist=18,
    ),
    "knight": dict(
        skin=(226, 174, 134), shirt=(150, 36, 46), sleeves=(132, 140, 162),
        legs=(84, 88, 108), shoes=(58, 50, 52), armor=(156, 162, 184), belt=(96, 64, 42),
        hair=(96, 66, 44), hair_style="short", beard=(96, 66, 44), held="sword",
        shoulders=25, waist=20,
    ),
    "knight_cedric": dict(
        skin=(232, 184, 144), shirt=(52, 84, 160), sleeves=(132, 140, 162),
        legs=(84, 88, 108), shoes=(58, 50, 52), armor=(156, 162, 184), hat="helmet",
        hat_color=(160, 168, 192), belt=(96, 64, 42), hair=(60, 40, 30), held="sword",
        shoulders=24, waist=20,
    ),
    "knight_isolde": dict(
        skin=(240, 196, 160), shirt=(52, 128, 84), sleeves=(132, 140, 162),
        legs=(84, 88, 108), shoes=(58, 50, 52), armor=(156, 162, 184), belt=(96, 64, 42),
        hair=(214, 172, 92), hair_style="bun", blush=True, held="spear", shoulders=22,
        waist=18,
    ),
    "knight_gareth": dict(
        skin=(176, 118, 82), shirt=(204, 160, 56), sleeves=(132, 140, 162),
        legs=(84, 88, 108), shoes=(58, 50, 52), armor=(156, 162, 184), belt=(96, 64, 42),
        hair=(40, 30, 26), hair_style="short", beard=(40, 30, 26), held="sword",
        shoulders=25, waist=21,
    ),
    "knight_brenna": dict(
        skin=(226, 170, 130), shirt=(112, 60, 142), sleeves=(132, 140, 162),
        legs=(84, 88, 108), shoes=(58, 50, 52), armor=(156, 162, 184), belt=(96, 64, 42),
        hair=(176, 64, 40), hair_style="messy", held="spear", shoulders=22, waist=18,
    ),
    "knight_osric": dict(
        skin=(220, 170, 136), shirt=(150, 36, 46), sleeves=(132, 140, 162),
        legs=(84, 88, 108), shoes=(58, 50, 52), armor=(156, 162, 184), belt=(96, 64, 42),
        hair=(206, 204, 210), hair_style="bald", beard=(206, 204, 210), held="sword",
        shoulders=24, waist=21,
    ),
    "seer": dict(
        skin=(226, 176, 132), shirt=(64, 52, 110), sleeves=(64, 52, 110),
        legs=(50, 40, 80), shoes=(60, 40, 50), long_robe=True, hat="hood",
        hat_color=(132, 40, 92), belt=(222, 184, 70), hair=(40, 30, 50),
        hair_style="short", blush=True, held="orb", stars=(236, 200, 90), shoulders=20,
        waist=17,
    ),
    "stargazer": dict(
        skin=(212, 164, 128), shirt=(38, 48, 108), sleeves=(38, 48, 108),
        legs=(30, 34, 70), shoes=(50, 40, 60), long_robe=True, hat="pointed",
        hat_color=(30, 38, 90), belt=(200, 206, 230), buckle=False, hair=(206, 208, 222),
        hair_style="short", beard=(206, 208, 222), held="telescope",
        stars=(214, 222, 255), shoulders=20, waist=17,
    ),
    # Hedda the smith, who works the forge in Meadow Village: bare arms, a
    # leather apron and her hammer.
    "smith": dict(
        skin=(206, 144, 104), shirt=(150, 62, 46), sleeves=(206, 144, 104),
        legs=(72, 62, 58), shoes=(50, 38, 30), apron=(112, 76, 48), belt=(70, 50, 36),
        hair=(58, 40, 36), hair_style="short", held="hammer", shoulders=25, waist=21,
    ),
    # Tobin, who keeps the general store in Meadow Harbor: a green apron
    # over a cream shirt and his ledger.
    "shopkeeper": dict(
        skin=(226, 176, 136), shirt=(236, 226, 200), sleeves=(236, 226, 200),
        legs=(96, 80, 64), shoes=(70, 50, 40), apron=(80, 128, 88), belt=(110, 76, 46),
        hair=(120, 80, 50), hair_style="short", beard=(120, 80, 50), held="ledger",
        shoulders=24, waist=23,
    ),
    # Greta, who runs the Salty Gull tavern, a tankard in her hand.
    "barkeep": dict(
        skin=(236, 190, 150), shirt=(120, 50, 64), sleeves=(240, 236, 226),
        skirt=(100, 42, 54), legs=(80, 60, 60), shoes=(70, 50, 40), dress=True,
        apron=(236, 228, 210), hair=(222, 170, 84), hair_style="bun", blush=True,
        held="mug", shoulders=21, waist=18,
    ),
    # Old Fenwick, who keeps the inn, the brass key of a room in his hand.
    "innkeeper": dict(
        skin=(220, 170, 130), shirt=(104, 68, 120), sleeves=(230, 226, 214),
        legs=(70, 60, 70), shoes=(50, 40, 36), belt=(90, 60, 40), hair=(206, 206, 212),
        hair_style="bald", beard=(206, 206, 212), held="key", shoulders=22, waist=21,
    ),
    # Captain Corwin, the old harbor master out on the docks.
    "sailor": dict(
        skin=(196, 136, 96), shirt=(54, 74, 130), sleeves=(54, 74, 130),
        legs=(84, 74, 62), shoes=(50, 40, 30), belt=(120, 84, 50), hat="cap",
        hat_color=(36, 44, 74), beard=(196, 196, 202), hair=(196, 196, 202),
        hair_style="short", shoulders=24, waist=21,
    ),
    # Marlow, the old deckhand who deals cards at the Salty Gull: a red
    # bandana, a dark vest over a white shirt and a fan of cards.
    "dealer": dict(
        skin=(200, 150, 112), shirt=(70, 40, 46), sleeves=(236, 230, 218),
        legs=(52, 48, 62), shoes=(40, 32, 30), belt=(120, 84, 50), hat="cap",
        hat_color=(176, 44, 50), hair=(40, 34, 36), hair_style="messy",
        beard=(40, 34, 36), held="cards", shoulders=23, waist=20,
    ),
    # Tamsin, the keeper of the lighthouse on Lighthouse Isle: a yellow oilskin
    # coat and rain hat, grey hair in a bun and a lantern.
    "keeper": dict(
        skin=(222, 172, 132), shirt=(226, 182, 54), sleeves=(226, 182, 54),
        legs=(60, 64, 80), shoes=(46, 40, 38), belt=(90, 70, 50), hat="bucket",
        hat_color=(220, 176, 50), hair=(176, 176, 184), hair_style="bun",
        held="lantern", shoulders=22, waist=21,
    ),
    # Lyra, the bard who sings for coins in the Salty Gull.
    "bard": dict(
        skin=(240, 200, 160), shirt=(56, 120, 112), sleeves=(232, 222, 194),
        legs=(92, 60, 84), shoes=(66, 44, 40), hat="cap", hat_color=(150, 42, 62),
        belt=(120, 84, 50), hair=(70, 44, 80), hair_style="messy", blush=True,
        held="lute", shoulders=21, waist=18,
    ),
    # Viola, who owns the Lucky Star casino on Market Row: a purple gown with
    # gold, red hair in a bun and her ledger of winners.
    "host": dict(
        skin=(236, 190, 150), shirt=(120, 50, 150), sleeves=(120, 50, 150),
        legs=(90, 36, 110), shoes=(40, 30, 40), belt=(226, 176, 64), hair=(170, 50, 40),
        hair_style="bun", blush=True, held="ledger", shoulders=21, waist=18,
    ),
    # Silas, who deals the cards at the Lucky Star: a green waistcoat over a
    # white shirt, a green dealer's cap and a hand of cards.
    "croupier": dict(
        skin=(206, 150, 110), shirt=(40, 100, 64), sleeves=(240, 236, 226),
        legs=(40, 38, 50), shoes=(30, 26, 28), belt=(226, 176, 64), hat="cap",
        hat_color=(50, 130, 80), hair=(60, 44, 36), hair_style="short",
        held="cards", shoulders=22, waist=20,
    ),
    # Juniper the carpenter, who keeps Hearth & Home, the furniture shop on
    # Market Row: a mustard shirt, a leather apron full of tools, a hammer.
    "carpenter": dict(
        skin=(176, 120, 84), shirt=(214, 168, 64), sleeves=(214, 168, 64),
        legs=(70, 84, 110), shoes=(70, 50, 36), apron=(140, 96, 58), belt=(90, 62, 40),
        hair=(150, 64, 36), hair_style="bun", blush=True, held="hammer",
        shoulders=21, waist=18,
    ),
}


def main():
    folder = sys.argv[1]
    sheet = []
    for name, spec in VILLAGERS.items():
        frames = [person(spec, 0), person(spec, 1)]
        strip = np.concatenate(frames, axis=1)
        Image.fromarray(strip, "RGBA").save(f"{folder}/{name}.png")
        sheet.append(strip)
        print(name)
    if len(sys.argv) > 2:
        preview = np.concatenate(sheet, axis=1)
        img = Image.fromarray(preview, "RGBA")
        bg = Image.new("RGBA", img.size, (74, 110, 60, 255))
        bg.alpha_composite(img)
        bg.resize((img.width * 4, img.height * 4), Image.NEAREST).save(sys.argv[2])


if __name__ == "__main__":
    main()
