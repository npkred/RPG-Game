"""Draws the portraits shown in the dialogue box: assets/ui/portraits/*.png.

Each portrait is a 96 x 96 bust of a villager in front of a painted
background, in three frames side by side (288 x 96): mouth shut, mouth open
(talking) and eyes shut (blinking). The dialogue box switches between the
first two while the words appear and blinks now and then
(src/ui/dialogue/dialogue_box.gd). A portrait has the file name of the
villager's picture in assets/sprites/npcs/, so the game finds it by itself.

The colours come from the villagers' own looks (make_villagers.py in
raw_assets/sprites/), so a portrait matches the little figure in the room.
Every part (shoulders, neck, ears, head, hair, hat, beard ...) is drawn in
its own colour with a dark outline, then shaded the way the hero is: lit
from the top left, in five tones, each part on its own. Then come the small
things: eyes with an iris, a pupil and a glint, lids, brows, nose, lips,
cheeks, wrinkles, strands of hair, rivets, buttons, stitches and stars.

Needs Python 3 with numpy and Pillow. From the project folder:
    python3 raw_assets/ui/make_portraits.py assets/ui/portraits
Add a second path to also save an enlarged preview of all of them.
"""

import importlib.util
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

S = 96
CX = 48
OUTLINE = (12, 8, 16)
WHITE = (250, 248, 240)
GOLD = (236, 196, 84)
PUPIL = (20, 14, 22)

# The villagers' colours, from the script that draws them in the rooms.
_SPEC_FILE = Path(__file__).resolve().parent.parent / "sprites" / "make_villagers.py"
_spec = importlib.util.spec_from_file_location("make_villagers", _SPEC_FILE)
villagers = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(villagers)
ramp = villagers.ramp
grown = villagers.grown

# What only the portraits need: the eye colour, the background and touches
# of character.
EXTRA = {
    "elder": dict(eyes=(110, 130, 170), back=(70, 56, 120), old=2, brows_thick=True),
    "guard": dict(eyes=(96, 64, 40), back=(120, 52, 52), stubble=True, scar=True),
    "farmer": dict(eyes=(90, 70, 50), back=(92, 136, 70), old=1),
    "baker": dict(eyes=(70, 130, 80), back=(196, 120, 70), flour=True, lashes=True),
    "child": dict(eyes=(70, 120, 200), back=(110, 170, 220), freckles=True, young=True),
    "fisher": dict(eyes=(110, 120, 120), back=(56, 120, 130), old=1, lashes=True,
                   grey_streaks=True),
    "hunter": dict(eyes=(80, 120, 60), back=(56, 88, 54), quiver=True),
    "miner": dict(eyes=(90, 66, 44), back=(76, 58, 50), soot=True, old=1, glow=True),
    "bosun": dict(eyes=(70, 90, 120), back=(40, 60, 96), stubble=True, scar=True),
    "angler": dict(eyes=(70, 110, 190), back=(70, 130, 180), freckles=True, lashes=True),
    "knight": dict(eyes=(84, 110, 150), back=(86, 46, 70), stubble=True, grey_streaks=True,
                   mark=True, old=1),
    "seer": dict(eyes=(150, 90, 200), back=(46, 30, 76), lashes=True, sparkles=True,
                 earrings=True),
    # The five knights freed from the pods on the mothership.
    "knight_cedric": dict(eyes=(70, 100, 150), back=(40, 64, 120), stubble=True),
    "knight_isolde": dict(eyes=(80, 140, 96), back=(40, 96, 72), lashes=True, freckles=True),
    "knight_gareth": dict(eyes=(60, 40, 30), back=(150, 116, 40), brows_thick=True),
    "knight_brenna": dict(eyes=(90, 130, 60), back=(90, 52, 112), lashes=True, scar=True),
    "knight_osric": dict(eyes=(110, 120, 140), back=(112, 40, 52), old=2, brows_thick=True),
    # Vesper, who comes to the village at night to watch the stars.
    "stargazer": dict(eyes=(120, 150, 220), back=(26, 32, 74), old=2, sparkles=True),
    # Hedda the smith, sooty from the forge, its glow behind her.
    "smith": dict(eyes=(96, 70, 48), back=(150, 66, 40), soot=True, glow=True,
                  brows_thick=True, freckles=True),
    # The keepers of Meadow Harbor and the harbor master.
    "shopkeeper": dict(eyes=(90, 110, 70), back=(70, 120, 90), old=1, brows_thick=True),
    "barkeep": dict(eyes=(70, 110, 160), back=(150, 90, 50), lashes=True, freckles=True,
                    glow=True),
    "innkeeper": dict(eyes=(100, 90, 140), back=(70, 60, 110), old=2),
    "sailor": dict(eyes=(80, 120, 150), back=(40, 90, 130), old=2, stubble=True, scar=True),
    "bard": dict(eyes=(120, 90, 160), back=(120, 70, 40), lashes=True, freckles=True,
                 sparkles=True),
    "dealer": dict(eyes=(90, 70, 50), back=(90, 40, 46), stubble=True, earrings=True,
                   scar=True),
    # Tamsin, the keeper of the lighthouse, its lamp glowing behind.
    "keeper": dict(eyes=(110, 130, 160), back=(40, 62, 104), old=2, freckles=True, glow=True),
    # Viola of the Lucky Star, in front of its purple walls.
    "host": dict(eyes=(70, 120, 90), back=(70, 30, 90), earrings=True),
    # Silas the dealer, in front of the green cloth of his table.
    "croupier": dict(eyes=(90, 70, 50), back=(30, 84, 54), stubble=True),
    # Juniper the carpenter, in front of the warm wood of the furniture shop.
    "carpenter": dict(eyes=(80, 110, 60), back=(150, 100, 60), freckles=True, lashes=True),
}

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


class Canvas:
    """A 96 x 96 picture made of parts, shaded when it is finished."""

    def __init__(self):
        self.part_of = np.full((S, S), -1, int)
        self.line_of = np.full((S, S), -1, int)
        self.alpha = np.zeros((S, S), bool)
        self.detail = np.zeros((S, S, 3), np.uint8)
        self.has_detail = np.zeros((S, S), bool)
        self.parts = []
        self.yy, self.xx = np.mgrid[0:S, 0:S]

    def part(self, mask, color, soft=False, gloss=False, outline=True):
        if not mask.any():
            return
        index = len(self.parts)
        self.parts.append({"ramp": ramp(color), "soft": soft, "gloss": gloss})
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
        for x, y in points:
            x, y = int(round(x)), int(round(y))
            if 0 <= x < S and 0 <= y < S:
                self.detail[y, x] = color
                self.has_detail[y, x] = True
                self.alpha[y, x] = True

    def tone(self, x, y, step):
        x, y = int(round(x)), int(round(y))
        if not (0 <= x < S and 0 <= y < S):
            return None
        index = self.part_of[y, x]
        if index < 0:
            return None
        return self.parts[index]["ramp"][step]

    def line(self, points, step):
        """Details in a tone of whatever part is under each point."""
        for x, y in points:
            color = self.tone(x, y, step)
            if color is not None:
                self.pixels([(x, y)], color)

    def rect(self, x0, y0, x1, y1):
        return (self.xx >= x0) & (self.xx <= x1) & (self.yy >= y0) & (self.yy <= y1)

    def ellipse(self, cx, cy, rx, ry):
        return ((self.xx + 0.5 - cx) / rx) ** 2 + ((self.yy + 0.5 - cy) / ry) ** 2 <= 1.0

    def trapezoid(self, y0, y1, w0, w1, cx=CX):
        t = (self.yy - y0) / max(y1 - y0, 1)
        half = (w0 + (w1 - w0) * t) / 2.0
        return (self.yy >= y0) & (self.yy <= y1) & (np.abs(self.xx + 0.5 - cx) <= half)

    def _run(self, x, y, dx, dy):
        index = self.part_of[y, x]
        count = 0
        while 0 <= x < S and 0 <= y < S and self.part_of[y, x] == index:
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
        dark = 0.64 * across + 0.36 * along
        # Dithered edges between two tones, so bigger parts look rounder.
        dark += (BAYER[y % 4, x % 4] - 0.5) * 0.07
        tones = part["ramp"]
        if left + right <= 3:
            step = 1 if dark < 0.6 else 2
        else:
            step = 0 if dark < 0.13 else 1 if dark < 0.5 else 2 if dark < 0.76 else 3
            if dark >= 0.92:
                step = 4
        if part["soft"]:
            step = min(max(step, 1), 2)
            if dark < 0.13:
                step = 0
        if part["gloss"] and 0.12 < across < 0.3 and 0.1 < along < 0.3:
            return tuple(min(255, c + 60) for c in tones[0])
        return tones[step]

    def image(self, background):
        out = background.copy()
        for y in range(S):
            for x in range(S):
                if not self.alpha[y, x]:
                    continue
                if self.part_of[y, x] >= 0:
                    color = self._shaded(x, y)
                elif self.line_of[y, x] >= 0 and self._inside(x, y):
                    color = tuple(int(c * 0.62) for c in self.parts[self.line_of[y, x]]["ramp"][4])
                else:
                    color = OUTLINE
                out[y, x, :3] = color
                out[y, x, 3] = 255
        out[self.has_detail, :3] = self.detail[self.has_detail]
        return out

    def _inside(self, x, y):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if not (0 <= nx < S and 0 <= ny < S) or not self.alpha[ny, nx]:
                return False
            if self.part_of[ny, nx] < 0 and self.line_of[ny, nx] < 0:
                return False
        return True


def background(color, glow=False, sparkles=False):
    """A painted backdrop: light in the upper left, darker at the edges, in
    four dithered tones of the colour."""
    tones = [villagers.ramp(color)[i] for i in (0, 1, 2, 3)]
    out = np.zeros((S, S, 4), np.uint8)
    yy, xx = np.mgrid[0:S, 0:S]
    d = np.hypot((xx - 34) / 70.0, (yy - 30) / 70.0)
    level = np.clip(d * 3.2 + (BAYER[yy % 4, xx % 4] - 0.5) * 0.9, 0, 3.49).astype(int)
    for i, tone in enumerate(tones):
        out[level == i, :3] = tone
    out[..., 3] = 255
    if glow:
        # The warm light of a miner's lamp from above.
        g = np.hypot(xx - 48, yy - 4) < 26 + BAYER[yy % 4, xx % 4] * 6
        out[g, :3] = np.minimum(255, out[g, :3].astype(int) + (60, 44, 10)).astype(np.uint8)
    if sparkles:
        for x, y in ((10, 12), (84, 18), (16, 70), (80, 60), (70, 8), (6, 40), (88, 84)):
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                out[y + dy, x + dx, :3] = (236, 210, 120) if (dx, dy) == (0, 0) else (150, 120, 200)
    return out


# The parts of a portrait --------------------------------------------------


def shoulders(c, spec, extra):
    shirt = spec["shirt"]
    sleeves = spec.get("sleeves", shirt)
    c.part(c.ellipse(CX, 108, 47, 34), sleeves)
    if sleeves != shirt or spec.get("long_robe"):
        c.part(c.ellipse(CX, 104, 30, 30) & (c.yy >= 74), shirt)
    if spec.get("armor"):
        armor = spec["armor"]
        for side in (-1, 1):
            c.part(c.ellipse(CX + side * 31, 84, 12, 8), spec.get("sleeves", armor), gloss=True)
            c.part(c.ellipse(CX + side * 33, 90, 11, 6), spec.get("sleeves", armor))
            c.pixels([(CX + side * 26, 82), (CX + side * 36, 82)], (230, 232, 240))
        c.part(c.ellipse(CX, 106, 24, 28) & (c.yy >= 80), armor, gloss=True)
        for x in (CX - 14, CX + 14):
            c.pixels([(x, 88)], (230, 232, 240))
        c.line([(CX, y) for y in range(82, 96)], 3)
    if spec.get("overalls") or spec.get("apron"):
        cloth = spec.get("overalls") or spec.get("apron")
        c.part(c.rect(CX - 15, 84, CX + 15, 95), cloth)
        for side in (-1, 1):
            strap = [(CX + side * (12 + i // 3), 84 - i) for i in range(12)]
            mask = np.zeros((S, S), bool)
            for x, y in strap:
                mask[y, x - 2:x + 2] = True
            c.part(mask, cloth, soft=True)
            if spec.get("overalls"):
                c.pixels([(CX + side * 12, 86), (CX + side * 12 + 1, 86)], GOLD)
                c.pixels([(CX + side * 12, 87)], (150, 110, 40))
        c.line([(x, 89) for x in range(CX - 6, CX + 7)], 2)
        c.line([(CX - 6, y) for y in range(89, 96)], 2)
        c.line([(CX + 6, y) for y in range(89, 96)], 2)
    if spec.get("long_robe"):
        trim = spec.get("belt", GOLD)
        for side in (-1, 1):
            c.line([(CX + side * (8 + (y - 76) // 3), y) for y in range(76, 96)], 0)
        c.pixels([(CX + side * (9 + (y - 76) // 3), y) for side in (-1, 1)
                  for y in range(77, 96)], trim)
    if spec.get("dress"):
        c.pixels([(x, 77) for x in range(CX - 10, CX + 11)], (240, 236, 226))
    if extra.get("quiver"):
        # A leather strap across the chest and arrows over the shoulder.
        for i in range(30):
            x, y = CX - 22 + i, 76 + i * 2 // 3
            c.pixels([(x, y), (x, y + 1), (x, y + 2)], (110, 72, 40))
            c.pixels([(x, y + 3)], (70, 44, 26))
        c.pixels([(CX - 12, 83), (CX - 11, 83), (CX - 12, 84), (CX - 11, 84)], GOLD)
        for k, x in enumerate((70, 74, 78)):
            c.pixels([(x, 70 + k), (x + 1, 70 + k), (x, 71 + k)], (220, 60, 60))
            c.pixels([(x + 1, 72 + k), (x, 73 + k)], (240, 236, 226))
    if spec.get("held") == "orb" or extra.get("sparkles"):
        # A gold pendant with a violet stone.
        c.pixels([(CX + dx, 78 + dx * dx // 6) for dx in range(-9, 10)], GOLD)
        c.part(c.ellipse(CX, 88, 4, 4), (150, 110, 230), gloss=True)


def neck(c, skin):
    c.part(c.trapezoid(56, 80, 13, 19), skin, soft=True)
    # The head's shadow on the neck.
    c.line([(x, y) for x in range(CX - 8, CX + 9) for y in (66, 67, 68)], 3)
    c.line([(x, 69) for x in range(CX - 7, CX + 8)], 2)


def head_mask(c, young=False):
    if young:
        return c.ellipse(CX, 44, 21, 23) | c.ellipse(CX, 52, 17, 15)
    return c.ellipse(CX, 41, 20, 24) | c.ellipse(CX, 51, 16, 16)


def ears(c, skin):
    for side in (-1, 1):
        x = CX + side * 20
        c.part(c.ellipse(x, 46, 4.5, 7), skin, soft=True)
        c.line([(x + side * 1, y) for y in range(43, 50)], 3)
        c.line([(x, 44), (x, 49)], 2)


def face(c, spec, extra, mouth_open, eyes_shut):
    skin = spec["skin"]
    young = extra.get("young", False)
    ey = 47 if young else 44
    tones = ramp(skin)
    eye_white = (244, 240, 236)
    lid = tuple(int(v * 0.32) for v in skin)
    for side in (-1, 1):
        ex = CX + side * 8
        if eyes_shut:
            c.pixels([(ex + dx, ey + (1 if abs(dx) < 3 else 0)) for dx in range(-4, 5)], lid)
            c.line([(ex + dx, ey - 1) for dx in range(-3, 4)], 2)
        else:
            # The white, the iris with its pupil and glint, the lids.
            for dx in range(-4, 5):
                for dy in range(-2, 3):
                    if (dx / 4.6) ** 2 + (dy / 2.6) ** 2 <= 1.0:
                        c.pixels([(ex + dx, ey + dy)], eye_white)
            iris = extra["eyes"]
            dark_iris = tuple(int(v * 0.6) for v in iris)
            for dx in range(-2, 2):
                for dy in range(-2, 3):
                    if dx * dx + dy * dy <= 5:
                        c.pixels([(ex + dx - side * 0 + (1 if side > 0 else 0), ey + dy)],
                                 iris if dy > -1 else dark_iris)
            px = ex + (1 if side > 0 else 0)
            c.pixels([(px - 1, ey), (px, ey), (px - 1, ey + 1), (px, ey + 1)], PUPIL)
            c.pixels([(px - 2, ey - 1)], WHITE)
            c.pixels([(ex + dx, ey - 3) for dx in range(-4, 5)], lid)
            c.pixels([(ex + side * 5, ey - 3), (ex + side * 5, ey - 2)], lid)
            if extra.get("lashes"):
                c.pixels([(ex + side * 6, ey - 4), (ex + side * 4, ey - 4)], lid)
            c.line([(ex + dx, ey + 3) for dx in range(-3, 4)], 2)
        # The brow.
        brow = tuple(int(v * 0.55) for v in spec.get("hair", (80, 60, 40)))
        if spec.get("hair_style") == "bald" and spec.get("beard"):
            brow = spec["beard"]
        thick = 3 if extra.get("brows_thick") else 2
        for dx in range(-5, 5):
            arch = 0 if abs(dx) < 3 else 1
            for t in range(thick):
                c.pixels([(ex + dx * side, ey - 7 + arch + t - (1 if dx * side < -3 else 0))],
                         brow if t == 0 else tuple(int(v * 0.8) for v in brow))
    # The nose: lit on the left, a shadow on the right, the nostrils.
    ny = ey + 2
    for i in range(7):
        c.line([(CX + 1, ny + i)], 2)
    c.line([(CX + 2, ny + 5), (CX + 2, ny + 6), (CX + 3, ny + 7)], 3)
    c.pixels([(CX - 1, ny + 6)], tones[0])
    c.pixels([(CX - 3, ny + 8), (CX + 3, ny + 8)], tuple(int(v * 0.45) for v in skin))
    c.line([(x, ny + 9) for x in range(CX - 2, CX + 3)], 2)
    # The mouth.
    my = ey + 15
    lip = (int(skin[0] * 0.78), int(skin[1] * 0.5), int(skin[2] * 0.5))
    if mouth_open:
        for dx in range(-4, 5):
            for dy in range(-1, 3):
                if (dx / 4.4) ** 2 + ((dy - 0.5) / 2.4) ** 2 <= 1.0:
                    c.pixels([(CX + dx, my + dy)], (74, 20, 30))
        c.pixels([(CX + dx, my - 1) for dx in range(-2, 3)], WHITE)
        c.pixels([(CX - 1, my + 2), (CX, my + 2), (CX + 1, my + 2)], (210, 90, 100))
        c.pixels([(CX + dx, my - 2) for dx in range(-3, 4)], lip)
        c.pixels([(CX + dx, my + 3) for dx in range(-2, 3)], lip)
    else:
        c.pixels([(CX + dx, my) for dx in range(-4, 5)], tuple(int(v * 0.7) for v in lip))
        c.pixels([(CX - 5, my - 1), (CX + 5, my - 1)], tuple(int(v * 0.7) for v in lip))
        c.pixels([(CX + dx, my + 1) for dx in range(-3, 4)], lip)
        c.pixels([(CX - 1, my + 1)], tuple(min(255, int(v * 1.25)) for v in lip))
    # Cheeks, and what makes each face their own.
    if spec.get("blush"):
        for side in (-1, 1):
            for dx in range(3):
                c.pixels([(CX + side * (11 + dx), ey + 7 + (dx % 2))], (236, 130, 130))
    if extra.get("freckles"):
        for x, y in ((-6, 6), (-4, 7), (-8, 7), (5, 6), (7, 7), (3, 7)):
            c.pixels([(CX + x, ey + y)], (176, 104, 70))
    old = extra.get("old", 0)
    if old:
        for side in (-1, 1):
            # Lines from the nose to the mouth, and at the eyes' corners.
            c.line([(CX + side * (5 + i // 2), ey + 8 + i) for i in range(6)], 3)
            c.line([(CX + side * 13, ey - 1), (CX + side * 14, ey), (CX + side * 13, ey + 1)], 2)
        if old > 1:
            for y in (ey - 13, ey - 11):
                c.line([(x, y) for x in range(CX - 7, CX + 8) if x % 5 != 0], 2)
            c.line([(CX + side * 14, ey + 2) for side in (-1, 1)], 3)
    if extra.get("stubble"):
        for x in range(CX - 12, CX + 13):
            for y in range(ey + 10, ey + 22):
                if (x * 7 + y * 3) % 5 == 0 and c.tone(x, y, 2) is not None:
                    c.line([(x, y)], 3)
    if extra.get("scar"):
        c.pixels([(CX + 11, ey + 3 + i) for i in range(6)], (176, 96, 86))
    if extra.get("flour"):
        for x, y in ((CX - 12, ey + 9), (CX - 11, ey + 10), (CX - 13, ey + 10), (CX - 12, ey + 11)):
            c.pixels([(x, y)], (250, 246, 236))
    if extra.get("soot"):
        for x, y in ((CX + 10, ey + 8), (CX + 12, ey + 9), (CX + 11, ey + 10), (CX - 13, ey + 6),
                     (CX + 13, ey + 7)):
            c.pixels([(x, y)], (90, 70, 66))
    if extra.get("mark"):
        # Where the parasite held on: purple veins fading down the cheek.
        veins = [(CX - 15, ey + 4), (CX - 16, ey + 5), (CX - 16, ey + 6), (CX - 17, ey + 7),
                 (CX - 17, ey + 8), (CX - 16, ey + 9), (CX - 18, ey + 9), (CX - 19, ey + 10),
                 (CX - 16, ey + 10), (CX - 15, ey + 11), (CX - 14, ey + 12)]
        c.pixels(veins, (150, 70, 176))
        c.pixels([(CX - 16, ey + 4), (CX - 17, ey + 6), (CX - 17, ey + 9)], (204, 140, 226))
    if extra.get("earrings"):
        for side in (-1, 1):
            c.pixels([(CX + side * 20, 54), (CX + side * 20, 55)], GOLD)
            c.pixels([(CX + side * 20, 56)], (150, 110, 230))


def hair(c, spec, extra):
    color = spec.get("hair", (80, 60, 40))
    style = spec.get("hair_style", "short")
    young = extra.get("young", False)
    top = 22 if young else 16
    if style == "bald":
        for side in (-1, 1):
            c.part(c.ellipse(CX + side * 19, 38, 4, 9) & (c.yy < 46), color, soft=True)
        return
    if style == "bun":
        c.part(c.ellipse(CX, top - 2, 10, 8), color)
        c.line([(CX + dx, top - 4 + abs(dx) // 3) for dx in range(-6, 7, 3)], 3)
    cap = c.ellipse(CX, top + 22, 24, 24) & (c.yy < top + 22)
    fringe = np.zeros((S, S), bool)
    for x in range(CX - 23, CX + 24):
        side = abs(x - CX)
        if style == "messy":
            depth = top + 15 + int(4 * abs(math.sin(x * 0.9))) + (side > 14) * 8
        elif style == "bun":
            depth = top + 12 + side // 4 + (side > 15) * 12
        else:
            depth = top + 13 + int(3 * abs(math.sin(x * 0.55))) + (side > 15) * 10
        fringe[top:depth, x] = True
    mask = (cap | fringe) & c.ellipse(CX, top + 24, 24, 27)
    c.part(mask, color)
    # Strands: darker lines down the hair, and a shine across the top.
    for x in range(CX - 18, CX + 19, 5):
        c.line([(x + (y - top) // 6, y) for y in range(top + 4, top + 14)], 3)
    c.line([(CX - 12 + i, top + 4 + i // 4) for i in range(10)], 0)
    if extra.get("grey_streaks"):
        for x in (CX - 10, CX + 4, CX + 14):
            c.pixels([(x + (y - top) // 6, y) for y in range(top + 3, top + 13)], (170, 166, 170))
    if style == "messy":
        for x, y in ((CX - 24, top + 20), (CX + 23, top + 18), (CX - 22, top + 26)):
            c.part(c.ellipse(x, y, 3, 4), color, soft=True)


def hat(c, spec, extra):
    kind = spec.get("hat")
    color = spec.get("hat_color", (120, 90, 60))
    young = extra.get("young", False)
    if kind == "hood":
        rim = c.ellipse(CX, 40, 27, 30) & ~c.ellipse(CX, 46, 19, 23) & (c.yy < 58)
        c.part(rim, color)
        c.line([(CX + side * (22 - i // 3), 22 + i) for side in (-1, 1) for i in range(30)], 3)
        if extra.get("sparkles"):
            stars = spec.get("stars", GOLD)
            for x, y in ((CX - 21, 30), (CX + 20, 24), (CX - 16, 16), (CX + 23, 42)):
                c.pixels([(x, y), (x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)], stars)
        return
    if kind == "pointed":
        # A tall pointed hat, its tip bent over, with a band and stars.
        stars = spec.get("stars", GOLD)
        c.part(c.trapezoid(0, 28, 6, 46), color)
        c.part(c.ellipse(CX + 9, 3, 8, 4), color)
        c.part(c.ellipse(CX, 29, 41, 6), color)
        c.part(c.rect(CX - 22, 22, CX + 22, 25), stars, soft=True)
        for x, y in ((CX - 5, 12), (CX + 7, 17), (CX + 13, 4)):
            c.pixels([(x, y), (x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)], stars)
            c.pixels([(x, y)], WHITE)
        return
    if kind == "helmet":
        c.part(c.ellipse(CX, 9, 4, 8) & (c.yy < 16), (190, 40, 50))
        c.part(c.ellipse(CX, 36, 24, 22) & (c.yy <= 36), color, gloss=True)
        c.part(c.rect(CX - 25, 32, CX + 25, 37), color, gloss=True)
        for side in (-1, 1):
            c.part(c.rect(CX + side * 22 - 3, 37, CX + side * 22 + 3, 56), color)
        c.part(c.rect(CX - 2, 36, CX + 2, 51), color)
        for x in range(CX - 21, CX + 22, 7):
            c.pixels([(x, 34)], (236, 238, 248))
            c.pixels([(x, 35)], (90, 96, 120))
        return
    if kind == "straw":
        c.part(c.ellipse(CX, 18, 18, 13) & (c.yy <= 27), color)
        c.part(c.rect(CX - 17, 22, CX + 17, 26), (190, 56, 50), soft=True)
        c.part(c.ellipse(CX, 28, 42, 7), color)
        for x in range(CX - 38, CX + 39, 3):
            c.line([(x, 26), (x + 1, 28), (x, 30)], 2)
        for x in range(CX - 14, CX + 15, 4):
            c.line([(x, 12 + abs(x - CX) // 6), (x, 15), (x, 19)], 2)
        return
    if kind == "cap":
        top = 22 if young else 18
        c.part(c.ellipse(CX, top + 16, 23, 17) & (c.yy <= top + 16), color)
        c.part(c.ellipse(CX + 4, top + 17, 22, 4.5) & (c.yy >= top + 15), color)
        c.pixels([(CX, top), (CX + 1, top)], tuple(int(v * 0.6) for v in color))
        c.line([(CX + dx, top + 3 + abs(dx) // 2) for dx in range(-12, 13, 4)], 3)
        return
    if kind == "bucket":
        c.part(c.trapezoid(12, 31, 34, 42), color)
        c.part(c.ellipse(CX, 32, 29, 6), color)
        c.part(c.rect(CX - 20, 26, CX + 20, 29), tuple(int(v * 0.7) for v in color), soft=True)
        for x in range(CX - 16, CX + 17, 4):
            c.line([(x, 16), (x, 20), (x, 24)], 2)
        return
    if kind == "miner":
        c.part(c.ellipse(CX, 33, 24, 20) & (c.yy <= 33), color, gloss=True)
        c.part(c.rect(CX - 26, 31, CX + 26, 35), tuple(int(v * 0.8) for v in color))
        c.part(c.ellipse(CX, 22, 6, 6), (90, 84, 96))
        c.part(c.ellipse(CX, 22, 4, 4), (255, 240, 170), gloss=True, outline=False)
        c.pixels([(CX - 2, 20), (CX - 1, 20), (CX - 2, 21)], WHITE)


def beard(c, spec, extra, mouth_open):
    color = spec.get("beard")
    if color is None:
        return
    ey = 44
    if spec.get("long_beard"):
        mask = c.ellipse(CX, 72, 19, 26) & (c.yy >= 54)
        mask |= c.ellipse(CX - 8, 57, 9, 5) | c.ellipse(CX + 8, 57, 9, 5)
        mask &= ~(c.ellipse(CX, 60, 5, 2.4) if mouth_open else c.rect(0, 0, 0, 0))
        c.part(mask, color, soft=True)
        for x in range(CX - 14, CX + 15, 4):
            c.line([(x + (y - 62) // 9, y) for y in range(62, 95)], 2)
        if mouth_open:
            c.pixels([(CX + dx, 60) for dx in range(-3, 4)], (74, 20, 30))
            c.pixels([(CX + dx, 61) for dx in range(-2, 3)], (74, 20, 30))
        return
    mask = (c.ellipse(CX, ey + 18, 15, 10) & (c.yy >= ey + 13)) & ~c.ellipse(CX, ey + 16, 5, 2.6)
    mask |= c.ellipse(CX - 6, ey + 13, 7, 3) | c.ellipse(CX + 6, ey + 13, 7, 3)
    if mouth_open:
        mask &= ~c.ellipse(CX, ey + 16, 4.5, 2.8)
    c.part(mask, color, soft=True)
    for x in range(CX - 10, CX + 11, 3):
        c.line([(x, y) for y in range(ey + 19, ey + 26) if (x + y) % 2 == 0], 2)
    if mouth_open:
        c.pixels([(CX + dx, ey + 16) for dx in range(-3, 4)], (74, 20, 30))
        c.pixels([(CX + dx, ey + 15) for dx in range(-2, 3)], WHITE)


def person(name, mouth_open, eyes_shut):
    spec = villagers.VILLAGERS[name]
    extra = EXTRA[name]
    c = Canvas()
    skin = spec["skin"]
    if spec.get("hat") == "hood":
        # The back of the hood, behind the head and over the shoulders.
        c.part(c.ellipse(CX, 42, 30, 33) | c.trapezoid(58, 84, 58, 80), spec["hat_color"])
    shoulders(c, spec, extra)
    neck(c, skin)
    ears(c, skin)
    c.part(head_mask(c, extra.get("young", False)), skin)
    hair(c, spec, extra)
    hat(c, spec, extra)
    face(c, spec, extra, mouth_open, eyes_shut)
    beard(c, spec, extra, mouth_open)
    return c.image(background(extra["back"], extra.get("glow"), extra.get("sparkles")))


# The goat --------------------------------------------------------------------


def goat(mouth_open, eyes_shut):
    """Bessie, Farmer Bram's goat: cream fur, horns curving back, a bell."""
    c = Canvas()
    fur = (236, 226, 204)
    horn = (176, 156, 124)
    c.part(c.ellipse(CX, 106, 42, 32), (220, 206, 182), soft=True)
    for side in (-1, 1):
        # Horns sweeping up and back from the top of the head.
        horn_mask = np.zeros((S, S), bool)
        for i in range(30):
            t = i / 29.0
            x = CX + side * (7 + 15 * t + 4 * math.sin(t * 3.0))
            y = 24 - 18 * math.sin(t * 1.9)
            r = 4.2 - 2.4 * t
            horn_mask |= c.ellipse(x, y, r, r)
        c.part(horn_mask, horn)
        for i in range(3, 27, 4):
            t = i / 29.0
            c.line([(CX + side * (7 + 15 * t + 4 * math.sin(t * 3.0)),
                     24 - 18 * math.sin(t * 1.9))], 3)
        # Long ears hanging out and down.
        ear = np.zeros((S, S), bool)
        for i in range(16):
            ear |= c.ellipse(CX + side * (17 + i), 34 + i * 0.6, 5 - i * 0.12, 4)
        c.part(ear, fur)
        c.line([(CX + side * (19 + i), 35 + i * 0.6) for i in range(12)], 3)
    # The head: a broad brow narrowing to a long muzzle.
    head = c.ellipse(CX, 36, 18, 16) | c.trapezoid(36, 64, 30, 20)
    c.part(head, fur)
    c.part(c.ellipse(CX, 64, 12, 9), (232, 210, 196), soft=True)
    # The beard under the chin and the collar with its bell.
    c.part(c.trapezoid(70, 86, 12, 3), (250, 246, 236), soft=True)
    c.line([(CX, y) for y in range(72, 84)], 2)
    c.part(c.rect(CX - 20, 82, CX + 20, 86) & c.ellipse(CX, 100, 30, 19), (186, 60, 54), soft=True)
    c.part(c.ellipse(CX + 12, 91, 5, 5), GOLD, gloss=True)
    c.pixels([(CX + 11, 94), (CX + 12, 94), (CX + 13, 94)], (120, 84, 30))
    # A darker blaze down the face.
    c.line([(CX + dx, y) for y in range(26, 50) for dx in (-1, 0, 1)], 1)
    for side in (-1, 1):
        ex = CX + side * 10
        if eyes_shut:
            c.pixels([(ex + dx, 40) for dx in range(-3, 4)], (80, 60, 50))
        else:
            for dx in range(-3, 4):
                for dy in range(-2, 3):
                    if (dx / 3.4) ** 2 + (dy / 2.6) ** 2 <= 1.0:
                        c.pixels([(ex + dx, 40 + dy)], (226, 176, 60))
            c.pixels([(ex + dx, 40) for dx in range(-2, 3)], PUPIL)
            c.pixels([(ex - 2 * side, 39)], WHITE)
            c.pixels([(ex + dx, 37) for dx in range(-3, 4)], (110, 90, 70))
    # Nostrils, and the mouth: a little smile, or a bleat.
    c.pixels([(CX - 5, 62), (CX - 4, 62), (CX + 4, 62), (CX + 5, 62)], (100, 64, 64))
    c.pixels([(CX - 5, 63), (CX + 5, 63)], (130, 90, 86))
    if mouth_open:
        for dx in range(-4, 5):
            for dy in range(0, 5):
                if (dx / 4.4) ** 2 + ((dy - 2) / 2.6) ** 2 <= 1.0:
                    c.pixels([(CX + dx, 66 + dy)], (90, 30, 40))
        c.pixels([(CX - 1, 70), (CX, 70), (CX + 1, 70)], (220, 110, 120))
    else:
        c.pixels([(CX + dx, 68 - (1 if abs(dx) > 3 else 0)) for dx in range(-5, 6)],
                 (120, 80, 76))
    return c.image(background((104, 150, 80)))



# The stray dog ----------------------------------------------------------------


def dog(mouth_open, eyes_shut):
    """The stray dog of the Whispering Woods: scruffy ginger fur, a white
    blaze and chest, floppy brown ears."""
    c = Canvas()
    fur = (204, 138, 74)
    white = (240, 230, 210)
    ear_color = (112, 70, 44)
    c.part(c.ellipse(CX, 108, 38, 30) | c.trapezoid(48, 92, 26, 46), fur)
    c.part(c.ellipse(CX, 100, 14, 26), white, soft=True)
    for side in (-1, 1):
        # Floppy ears hanging down beside the head.
        ear = np.zeros((S, S), bool)
        for i in range(18):
            ear |= c.ellipse(CX + side * (20 + i * 0.45), 28 + i * 1.6, 7 - i * 0.1, 6)
        c.part(ear, ear_color)
        c.line([(CX + side * (21 + i * 0.45), 34 + i * 1.6) for i in range(12)], 3)
    head = c.ellipse(CX, 40, 21, 20) | c.ellipse(CX, 52, 17, 13)
    c.part(head, fur)
    # A white blaze down the brow into the muzzle.
    c.part(c.trapezoid(22, 50, 5, 13), white, soft=True, outline=False)
    c.part(c.ellipse(CX, 61, 13, 10), white, soft=True)
    # Scruffy strands on the top of the head and the cheeks.
    for x, y in ((CX - 12, 26), (CX - 7, 23), (CX + 7, 23), (CX + 12, 26), (CX - 17, 48),
                 (CX + 16, 48)):
        c.line([(x, y), (x + 1, y + 1), (x + 1, y + 2)], 3)
    for side in (-1, 1):
        ex = CX + side * 10
        if eyes_shut:
            c.pixels([(ex + dx, 40 + (1 if abs(dx) > 2 else 0)) for dx in range(-4, 5)],
                     (70, 44, 30))
        else:
            for dx in range(-4, 5):
                for dy in range(-4, 5):
                    if (dx / 4.4) ** 2 + (dy / 4.4) ** 2 <= 1.0:
                        c.pixels([(ex + dx, 40 + dy)], (70, 40, 24))
            for dx in range(-2, 3):
                for dy in range(-2, 3):
                    if dx * dx + dy * dy <= 5:
                        c.pixels([(ex + dx, 40 + dy)], PUPIL)
            c.pixels([(ex - 2, 38), (ex - 1, 38), (ex - 2, 37)], WHITE)
        # Brows that lift in the middle: a hopeful look.
        c.line([(ex - side * 4 + dx * side, 33 - (1 if dx > 2 else 0)) for dx in range(6)], 3)
    c.part(c.ellipse(CX, 55, 6, 4), (34, 26, 28), gloss=True)
    c.pixels([(CX, y) for y in range(59, 63)], (110, 90, 84))
    if mouth_open:
        for dx in range(-6, 7):
            for dy in range(0, 6):
                if (dx / 6.4) ** 2 + ((dy - 2) / 3.4) ** 2 <= 1.0:
                    c.pixels([(CX + dx, 63 + dy)], (90, 30, 40))
        for dx in range(-3, 4):
            for dy in range(0, 7):
                if (dx / 3.4) ** 2 + ((dy - 3) / 4.0) ** 2 <= 1.0:
                    c.pixels([(CX + dx, 66 + dy)], (228, 112, 124))
        c.pixels([(CX, y) for y in range(67, 72)], (190, 80, 96))
    else:
        c.pixels([(CX + dx, 63 + (0 if abs(dx) > 4 else 1 if abs(dx) > 1 else 2))
                  for dx in range(-6, 7)], (110, 90, 84))
    return c.image(background((84, 128, 76)))


def main():
    folder = Path(sys.argv[1])
    names = list(EXTRA) + ["goat", "dog"]
    previews = []
    for name in names:
        frames = []
        for mouth_open, eyes_shut in ((False, False), (True, False), (False, True)):
            if name == "goat":
                frames.append(goat(mouth_open, eyes_shut))
            elif name == "dog":
                frames.append(dog(mouth_open, eyes_shut))
            else:
                frames.append(person(name, mouth_open, eyes_shut))
        strip = np.concatenate(frames, axis=1)
        Image.fromarray(strip, "RGBA").save(folder / f"{name}.png")
        previews.append(strip)
        print("wrote", folder / f"{name}.png")
    if len(sys.argv) > 2:
        rows = [np.concatenate(previews[i:i + 2], axis=1) for i in range(0, len(previews), 2)]
        if rows[-1].shape[1] < rows[0].shape[1]:
            pad = np.zeros((S, rows[0].shape[1] - rows[-1].shape[1], 4), np.uint8)
            rows[-1] = np.concatenate([rows[-1], pad], axis=1)
        sheet = Image.fromarray(np.concatenate(rows, axis=0), "RGBA")
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(sys.argv[2])


if __name__ == "__main__":
    main()
