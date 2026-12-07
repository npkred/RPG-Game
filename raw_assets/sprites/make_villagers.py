"""Draws the villagers: front-facing people in the hero's style (dark outline,
flat colours with one shade on the right), 48 x 80 frames, 2 idle frames each
(the second one breathes: everything above the legs one pixel lower).

Writes <folder>/<name>.png (96 x 80: two frames side by side). Needs Python 3
with numpy and Pillow. From the project folder:
    python3 raw_assets/sprites/make_villagers.py assets/sprites/npcs
"""

import math
import sys

import numpy as np
from PIL import Image

W, H = 48, 80
CX = 24
OUTLINE = (6, 6, 8)


def shade(color, f=0.72):
    return tuple(int(c * f) for c in color)


def light(color, f=1.18):
    return tuple(min(255, int(c * f)) for c in color)


class Canvas:
    def __init__(self):
        self.rgb = np.zeros((H, W, 3), np.uint8)
        self.alpha = np.zeros((H, W), bool)
        yy, xx = np.mgrid[0:H, 0:W]
        self.yy = yy
        self.xx = xx

    def part(self, mask, color, shading=True, outline=True, shade_from=None):
        """Paints a body part: dark outline around it, then the fill, with
        the right-hand side in a darker shade."""
        if not mask.any():
            return
        if outline:
            grown = mask.copy()
            grown[1:, :] |= mask[:-1, :]
            grown[:-1, :] |= mask[1:, :]
            grown[:, 1:] |= mask[:, :-1]
            grown[:, :-1] |= mask[:, 1:]
            ring = grown & ~mask
            self.rgb[ring] = OUTLINE
            self.alpha |= ring
        self.rgb[mask] = color
        self.alpha |= mask
        if shading:
            cols = np.nonzero(mask.any(axis=0))[0]
            left, right = cols.min(), cols.max()
            cut = shade_from if shade_from is not None else left + (right - left) * 0.62
            dark = mask & (self.xx > cut)
            self.rgb[dark] = shade(color)

    def pixels(self, points, color):
        for x, y in points:
            if 0 <= x < W and 0 <= y < H:
                self.rgb[y, x] = color
                self.alpha[y, x] = True

    # shapes -----------------------------------------------------------------

    def rect(self, x0, y0, x1, y1):
        return (self.xx >= x0) & (self.xx <= x1) & (self.yy >= y0) & (self.yy <= y1)

    def ellipse(self, cx, cy, rx, ry):
        return ((self.xx - cx) / rx) ** 2 + ((self.yy - cy) / ry) ** 2 <= 1.0

    def trapezoid(self, y0, y1, w0, w1, cx=CX):
        t = (self.yy - y0) / max(y1 - y0, 1)
        half = (w0 + (w1 - w0) * t) / 2.0
        return (self.yy >= y0) & (self.yy <= y1) & (np.abs(self.xx + 0.5 - cx) <= half)

    def image(self):
        out = np.zeros((H, W, 4), np.uint8)
        out[..., :3] = self.rgb
        out[..., 3] = self.alpha * 255
        return out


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

    # Legs and shoes (they do not breathe).
    if not spec.get("long_robe"):
        for side in (-1, 1):
            x0 = CX + (1 if side > 0 else -leg_w - 1)
            c.part(c.rect(x0, hip, x0 + leg_w - 1, foot - 3), spec["legs"])
            c.part(c.rect(x0 - (1 if side < 0 else 0), foot - 3,
                          x0 + leg_w - 1 + (1 if side > 0 else 0), foot), spec["shoes"],
                   shading=False)

    # Body: a shirt, a dress or a robe.
    body_bottom = hip + int(round(3 * s))
    if spec.get("dress"):
        body_bottom = y(64)
        c.part(c.trapezoid(shoulder + b, y(40) + b, torso_top_w, torso_bottom_w), spec["shirt"])
        c.part(c.trapezoid(y(40) + b, body_bottom, torso_bottom_w, torso_bottom_w + 12 * s),
               spec["skirt"])
    elif spec.get("long_robe"):
        body_bottom = foot
        c.part(c.trapezoid(shoulder + b, foot, torso_top_w, torso_bottom_w + 14 * s),
               spec["shirt"])
        c.part(c.rect(CX - 6, foot - 2, CX - 2, foot), spec["shoes"], shading=False)
        c.part(c.rect(CX + 2, foot - 2, CX + 6, foot), spec["shoes"], shading=False)
        c.part(c.trapezoid(shoulder + b, foot, torso_top_w, torso_bottom_w + 14 * s),
               spec["shirt"], outline=False)
    else:
        c.part(c.trapezoid(shoulder + b, body_bottom + b, torso_top_w, torso_bottom_w),
               spec["shirt"])

    # Extras on the body.
    if spec.get("apron"):
        c.part(c.trapezoid(y(30) + b, body_bottom - 2, 12 * s, 18 * s), spec["apron"],
               shading=False)
    if spec.get("overalls"):
        c.part(c.rect(CX - int(6 * s), y(30) + b, CX + int(5 * s), body_bottom + b),
               spec["overalls"], shading=True)
        c.pixels([(CX - int(4 * s), y(31) + b), (CX + int(3 * s), y(31) + b)], (230, 200, 90))
    if spec.get("belt"):
        c.part(c.rect(CX - torso_bottom_w // 2, hip - 2 + b, CX + torso_bottom_w // 2 - 1,
                      hip - 1 + b), spec["belt"], shading=False, outline=False)
    if spec.get("armor"):
        c.part(c.trapezoid(shoulder + b, y(36) + b, torso_top_w - 2, torso_bottom_w - 2),
               spec["armor"])
        c.pixels([(CX - 1, y(27) + b), (CX, y(27) + b), (CX - 1, y(28) + b), (CX, y(28) + b)],
                 light(spec["armor"], 1.3))

    if spec.get("stars"):
        # Little gold stars stitched on the robe.
        for sx, sy in ((-5, 34), (4, 50), (-7, 58), (6, 38), (-2, 66)):
            px, py = CX + sx, y(sy) + b
            c.pixels([(px, py), (px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)],
                     spec["stars"])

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
        c.part(c.ellipse((x0 + x1) / 2.0, arm_bottom + 2 + b, arm_w / 2.0 + 0.2, 2.4), skin,
               shading=False)

    # A held thing: a staff, a spear, or a fishing rod.
    held = spec.get("held")
    if held:
        hx = CX + torso_top_w // 2 + arm_w // 2 + 1
        if held == "staff":
            c.part(c.rect(hx, y(8) + b, hx + 1, foot), (120, 82, 44), shading=False)
            c.part(c.ellipse(hx + 0.5, y(7) + b, 3, 3), (110, 230, 210), shading=False)
        elif held == "spear":
            c.part(c.rect(hx, y(2) + b, hx + 1, foot), (126, 90, 52), shading=False)
            c.part(c.trapezoid(y(-6) + b, y(3) + b, 0, 6, cx=hx + 1), (200, 206, 222))
        elif held == "rod":
            c.part(c.rect(hx, y(10) + b, hx + 1, arm_bottom + 4 + b), (150, 104, 60),
                   shading=False)
            c.pixels([(hx + 2, y(10) + b + i) for i in range(0, 14, 2)], (220, 220, 230))
        elif held == "bow":
            # A tall bow, its back bulging away from the body, and the string.
            for i in range(y(14), y(52) + 1):
                t = (i - y(14)) / max(1, y(52) - y(14))
                bulge = int(round(math.sin(t * math.pi) * 4))
                c.part(c.rect(hx + bulge, i + b, hx + bulge + 1, i + b), (128, 84, 46),
                       shading=False, outline=False)
                c.pixels([(hx - 1, i + b)], (226, 222, 210))
        elif held == "lantern":
            # A small lantern hanging from the hand, glowing yellow.
            top_y = arm_bottom + 3 + b
            c.part(c.rect(hx - 1, top_y, hx + 2, top_y + 1), (70, 64, 60), shading=False)
            c.part(c.rect(hx - 2, top_y + 2, hx + 3, top_y + 8), (90, 80, 70), shading=False)
            c.part(c.rect(hx - 1, top_y + 3, hx + 2, top_y + 7), (255, 214, 90), shading=False,
                   outline=False)
            c.pixels([(hx, top_y + 4), (hx + 1, top_y + 4)], (255, 250, 210))
        elif held == "orb":
            # A crystal ball held up at the hand, glowing violet.
            oy = arm_bottom - 4 + b
            c.part(c.ellipse(hx + 0.5, oy, 4.6, 4.6), (150, 110, 230))
            c.part(c.ellipse(hx + 0.5, oy, 2.6, 2.6), (200, 170, 255), shading=False,
                   outline=False)
            c.pixels([(hx - 1, oy - 2), (hx - 2, oy - 1)], (255, 255, 255))
        # The hand over the pole.
        c.part(c.ellipse(hx + 0.5, arm_bottom + 1 + b, 2.6, 2.4), skin, shading=False)

    # Neck and head.
    c.part(c.rect(CX - 2, neck + b, CX + 1, shoulder + 1 + b), skin, shading=False)
    head_rx = 7.2 * s + 0.3
    head_ry = 8.2 * s + 0.3
    c.part(c.ellipse(CX - 0.5, head_cy + b, head_rx, head_ry), skin, shade_from=CX + 3)

    hair = spec.get("hair")
    style = spec.get("hair_style", "short")
    hy = head_cy + b
    if style == "short":
        c.part(c.ellipse(CX - 0.5, hy - 4 * s, head_rx + 0.6, head_ry * 0.62) &
               (c.yy <= hy - 2 * s), hair)
    elif style == "bun":
        c.part(c.ellipse(CX - 0.5, hy - 10 * s, 4 * s, 3.5 * s), hair)
        c.part(c.ellipse(CX - 0.5, hy - 3 * s, head_rx + 0.8, head_ry * 0.7) &
               (c.yy <= hy - 1 * s), hair)
        c.part(c.rect(CX - head_rx - 1, hy - 4 * s, CX - head_rx + 2, hy + 5 * s), hair)
        c.part(c.rect(CX + head_rx - 3, hy - 4 * s, CX + head_rx, hy + 5 * s), hair)
    elif style == "bald":
        c.part(c.rect(CX - head_rx, hy - 2 * s, CX - head_rx + 2, hy + 3 * s), hair,
               shading=False)
        c.part(c.rect(CX + head_rx - 3, hy - 2 * s, CX + head_rx - 1, hy + 3 * s), hair,
               shading=False)
    elif style == "messy":
        mask = c.ellipse(CX - 0.5, hy - 4 * s, head_rx + 1.2, head_ry * 0.66) & (c.yy <= hy - 1)
        for dx in (-5, -1, 3):
            mask |= c.trapezoid(hy - 13 * s, hy - 7 * s, 0, 5, cx=CX + dx)
        c.part(mask, hair)

    # Face: eyes, brows, mouth.
    eye_y = int(round(hy + 1 * s))
    c.pixels([(CX - 4, eye_y), (CX - 4, eye_y + 1), (CX + 2, eye_y), (CX + 2, eye_y + 1)],
             OUTLINE)
    mouth_y = int(round(hy + 5 * s))
    c.pixels([(CX - 2, mouth_y), (CX - 1, mouth_y), (CX, mouth_y)], shade(skin, 0.55))
    if spec.get("blush"):
        c.pixels([(CX - 6, eye_y + 3), (CX + 4, eye_y + 3)], (230, 130, 120))

    beard = spec.get("beard")
    if beard:
        mask = c.ellipse(CX - 0.5, hy + 7 * s, 6.5 * s, 5.5 * s) & (c.yy >= mouth_y + 1)
        if spec.get("long_beard"):
            mask |= c.trapezoid(mouth_y + 1, mouth_y + int(14 * s), 12 * s, 3)
        c.part(mask, beard, shade_from=CX + 3)
        c.pixels([(CX - 3, mouth_y - 1), (CX - 2, mouth_y - 1), (CX - 1, mouth_y - 1),
                  (CX, mouth_y - 1), (CX + 1, mouth_y - 1)], beard)

    # Hats.
    hat = spec.get("hat")
    if hat == "straw":
        color = spec["hat_color"]
        c.part(c.ellipse(CX - 0.5, hy - 5 * s, 13 * s, 3 * s), color)
        c.part(c.ellipse(CX - 0.5, hy - 8 * s, 6.5 * s, 4.5 * s) & (c.yy <= hy - 5 * s), color)
        c.part(c.rect(CX - 6 * s, hy - 7 * s, CX + 5 * s, hy - 6 * s), (170, 70, 60),
               shading=False, outline=False)
    elif hat == "cap":
        color = spec["hat_color"]
        c.part(c.ellipse(CX - 0.5, hy - 5 * s, head_rx + 0.5, 5 * s) & (c.yy <= hy - 3 * s),
               color)
        c.part(c.rect(CX - head_rx, hy - 4 * s, CX + head_rx - 1, hy - 3 * s), shade(color),
               shading=False)
    elif hat == "helmet":
        color = spec["hat_color"]
        c.part(c.ellipse(CX - 0.5, hy - 3 * s, head_rx + 1.2, head_ry * 0.85) &
               (c.yy <= hy - 1 * s), color)
        c.part(c.rect(CX - 1, hy - 1 * s, CX, hy + 4 * s), shade(color), shading=False)
        c.part(c.trapezoid(hy - 15 * s, hy - 9 * s, 2, 4), (200, 60, 70), shading=False)
    elif hat == "hood":
        color = spec["hat_color"]
        mask = c.ellipse(CX - 0.5, hy - 1 * s, head_rx + 2.5, head_ry + 1.5)
        face = c.ellipse(CX - 0.5, hy + 1.5 * s, head_rx - 1.2, head_ry - 1.5)
        c.part(mask & ~face & (c.yy <= hy + 8 * s), color)
    elif hat == "miner":
        # A hard hat with a brim and a lamp on the front.
        color = spec["hat_color"]
        c.part(c.ellipse(CX - 0.5, hy - 4 * s, head_rx + 1.0, head_ry * 0.75) &
               (c.yy <= hy - 2 * s), color)
        c.part(c.rect(CX - head_rx - 2, hy - 3 * s, CX + head_rx + 1, hy - 2 * s), shade(color),
               shading=False)
        c.part(c.ellipse(CX - 0.5, hy - 7 * s, 2.2, 2.2), (255, 236, 140), shading=False)
        lamp_y = int(round(hy - 8 * s))
        c.pixels([(CX - 1, lamp_y), (CX, lamp_y)], (255, 255, 230))
    elif hat == "bucket":
        color = spec["hat_color"]
        c.part(c.trapezoid(hy - 6 * s, hy - 3 * s, head_rx * 2 + 4, head_rx * 2 + 9), color)
        c.part(c.ellipse(CX - 0.5, hy - 7 * s, head_rx, 4 * s) & (c.yy <= hy - 5 * s), color)
    return c.image()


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
    "seer": dict(
        skin=(226, 176, 132), shirt=(64, 52, 110), sleeves=(64, 52, 110),
        legs=(50, 40, 80), shoes=(60, 40, 50), long_robe=True, hat="hood",
        hat_color=(132, 40, 92), belt=(222, 184, 70), hair=(40, 30, 50),
        hair_style="short", blush=True, held="orb", stars=(236, 200, 90), shoulders=20,
        waist=17,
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
