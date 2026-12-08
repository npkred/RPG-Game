"""Draws the Crypt Warden: Captain Aldric, the lost knights' leader, taken
over by an alien parasite. A tall knight in dark steel and a torn red
captain's tabard, purple alien growths over one shoulder and arm, an eye
pod on the chest and a visor that glows purple. 80 x 96 frames, 6 frames:

0, 1  walking (the sword hangs at the side)
2     winding up (the sword raised over the shoulder)
3     the swing (the sword swept down across the front)
4     the charge (the sword held out level)
5     stunned (down on one knee, the sword planted in the ground)

Writes <folder>/crypt_warden.png (480 x 96). Needs Python 3 with numpy and
Pillow, and make_villagers.py next to this script (its shading is used).
From the project folder:
    python3 raw_assets/sprites/make_warden_art.py assets/sprites/bosses
Add a second path to also save an enlarged preview.
"""

import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_villagers as mv  # noqa: E402

W, H = 80, 96
# The villagers' canvas reads its size from its module: a bigger one here.
mv.W, mv.H, mv.CX = W, H, W // 2
CX = W // 2

STEEL = (118, 128, 150)
STEEL_DARK = (78, 84, 104)
TABARD = (150, 36, 46)
CAPE = (96, 24, 40)
GOLD = (226, 182, 70)
LEATHER = (98, 66, 44)
BLADE = (196, 206, 222)
GROWTH = (150, 62, 176)
GROWTH_DARK = (102, 40, 128)
VEIN = (214, 120, 236)
GLOW = (236, 150, 255)
EYE = (255, 226, 60)


def segment(c, x0, y0, x1, y1, width):
    """A thick straight line, as a mask."""
    px, py = c.xx + 0.5, c.yy + 0.5
    dx, dy = x1 - x0, y1 - y0
    length = max(dx * dx + dy * dy, 1e-6)
    t = np.clip(((px - x0) * dx + (py - y0) * dy) / length, 0.0, 1.0)
    qx, qy = x0 + t * dx, y0 + t * dy
    return (px - qx) ** 2 + (py - qy) ** 2 <= (width / 2.0) ** 2


def sword(c, x0, y0, x1, y1):
    """A long sword from its grip (x0, y0) to its tip (x1, y1)."""
    dx, dy = x1 - x0, y1 - y0
    size = max((dx * dx + dy * dy) ** 0.5, 1)
    ux, uy = dx / size, dy / size
    # Crossguard across the blade, then the blade, then the grip and pommel.
    gx, gy = x0 + ux * 3, y0 + uy * 3
    c.part(segment(c, gx - uy * 6, gy + ux * 6, gx + uy * 6, gy - ux * 6, 3), GOLD)
    c.part(segment(c, gx + ux * 2, gy + uy * 2, x1, y1, 4), BLADE, gloss=True)
    c.part(segment(c, x0 - ux * 4, y0 - uy * 4, x0 + ux * 1, y0 + uy * 1, 3), LEATHER)
    c.part(c.ellipse(x0 - ux * 5, y0 - uy * 5, 2, 2), GOLD, shading=False)
    # The fuller: a dark groove down the middle of the blade.
    points = []
    for i in range(int(size * 0.2), int(size * 0.85)):
        points.append((gx + ux * (i - 2), gy + uy * (i - 2)))
    c.line(points, 3)


def growth_blob(c, cx, cy, rx, ry):
    c.part(c.ellipse(cx, cy, rx, ry), GROWTH, gloss=True)


def body(c, drop=0, kneel=False):
    """Cape, legs, tabard, breastplate, pauldrons and head; drop moves
    everything above the legs down."""
    d = drop
    # The torn cape behind.
    cape = c.trapezoid(34 + d, 88, 34, 48) & ~((c.yy > 82) & ((c.xx // 4) % 2 == 0))
    c.part(cape, CAPE)
    # Legs: greaves and boots.
    if kneel:
        c.part(c.rect(29, 76, 38, 88), STEEL_DARK)          # the knee down
        c.part(c.ellipse(33, 90, 6, 4), STEEL_DARK)
        c.part(c.rect(43, 70, 51, 82), STEEL)               # the other leg up
        c.part(c.rect(43, 82, 52, 93), STEEL)
        c.part(c.ellipse(48, 93, 6, 3), STEEL_DARK)
    else:
        for x0 in (29, 43):
            c.part(c.rect(x0, 66 + d, x0 + 8, 88), STEEL)
            c.part(c.rect(x0, 74 + d, x0 + 8, 76 + d), STEEL_DARK, shading=False)
            c.part(c.ellipse(x0 + 4, 91, 6, 4), STEEL_DARK)
    # The captain's tabard, torn at the hem, with a gold border.
    hem = c.trapezoid(46 + d, 76 + d, 26, 32) & ~((c.yy > 72 + d) & ((c.xx // 3) % 3 == 0))
    c.part(hem, TABARD)
    c.part(c.trapezoid(46 + d, 76 + d, 26, 32) & (c.xx >= 39) & (c.xx <= 41)
           & (c.yy <= 72 + d), GOLD, shading=False, outline=False)
    # Breastplate and belt.
    c.part(c.trapezoid(32 + d, 54 + d, 30, 26), STEEL, gloss=True)
    c.part(c.rect(27, 54 + d, 53, 57 + d), LEATHER, shading=False)
    c.part(c.rect(38, 54 + d, 42, 57 + d), GOLD, shading=False)
    # Pauldrons: two steel plates on the sword side, overgrown on the other.
    c.part(c.ellipse(23, 39 + d, 8, 6), STEEL_DARK)
    c.part(c.ellipse(24, 36 + d, 9, 6), STEEL, gloss=True)
    growth_blob(c, 56, 36 + d, 10, 8)
    growth_blob(c, 61, 31 + d, 5, 5)
    # The head: a helmet with a plume and a glowing visor.
    hy = 22 + d + (3 if kneel else 0)
    c.part(c.ellipse(CX, hy - 9, 3, 6) | c.ellipse(CX + 3, hy - 13, 3, 4), TABARD)
    c.part(c.ellipse(CX, hy, 10, 11), STEEL, gloss=True)
    c.part(c.rect(CX - 8, hy + 1, CX + 8, hy + 3), STEEL_DARK, shading=False)
    growth_blob(c, CX + 8, hy - 4, 4, 4)


def finish(c, drop=0, kneel=False):
    """Small things over the shaded parts: the visor's glow, the eye pod,
    veins, rivets and the gold trim."""
    d = drop
    hy = 22 + d + (3 if kneel else 0)
    c.pixels([(x, hy + 2) for x in range(CX - 6, CX + 7) if x != CX], GLOW)
    c.pixels([(CX - 3, hy + 2), (CX + 3, hy + 2)], (255, 255, 255))
    # The eye pod on the chest.
    c.part(c.ellipse(46, 44 + d, 5, 4), GROWTH_DARK)
    c.pixels([(x, y) for x in range(44, 49) for y in range(43 + d, 46 + d)], EYE)
    c.pixels([(46, 44 + d), (46, 45 + d)], (30, 10, 30))
    # Purple veins creeping over the steel from the growths.
    veins = [(52, 40 + d), (50, 41 + d), (49, 43 + d), (51, 47 + d), (52, 49 + d),
             (44, 39 + d), (42, 38 + d), (41, 36 + d), (55, 44 + d), (56, 46 + d)]
    c.pixels(veins, VEIN)
    c.pixels([(57, 34 + d), (59, 36 + d), (55, 38 + d)], VEIN)
    # Tendrils from the eye pod creeping down over the tabard.
    tendril = [(47, 48 + d), (48, 50 + d), (48, 52 + d), (47, 54 + d), (47, 58 + d),
               (48, 60 + d), (49, 62 + d), (49, 64 + d), (44, 48 + d), (43, 50 + d)]
    c.pixels(tendril, GROWTH_DARK)
    c.pixels([(48, 51 + d), (48, 61 + d)], VEIN)
    # Rivets on the breastplate, a gold lion's eye on the tabard.
    c.pixels([(31, 36 + d), (49, 36 + d), (32, 50 + d), (48, 50 + d)], GOLD)
    c.pixels([(40, 62 + d), (39, 63 + d), (41, 63 + d)], GOLD)


def arm_growth(c, cx, cy, d=0):
    """The overgrown arm: a purple mass ending in three claws."""
    growth_blob(c, cx, cy + d, 7, 11)
    growth_blob(c, cx + 2, cy + 9 + d, 6, 6)
    for i, x in enumerate((cx - 3, cx + 1, cx + 5)):
        c.part(segment(c, x, cy + 13 + d, x + (i - 1) * 2, cy + 20 + d, 2), GROWTH_DARK)


def frame(pose):
    c = mv.Canvas()
    kneel = pose == 5
    drop = 6 if kneel else (1 if pose == 1 else 0)
    if pose == 2:
        # The sword raised high over the shoulder, behind the head.
        sword(c, 22, 30, 6, 2)
    if pose == 4:
        pass
    body(c, drop, kneel)
    d = drop
    if pose in (0, 1):
        c.part(c.rect(16, 42 + d, 22, 51 + d), STEEL)
        c.part(c.ellipse(19, 52 + d, 4, 3), STEEL_DARK, gloss=True)
        c.part(c.rect(16, 54 + d, 22, 60 + d), STEEL)
        c.part(c.ellipse(19, 62 + d, 4, 4), STEEL_DARK)
        sword(c, 19, 64 + d, 19, 94)
        arm_growth(c, 60, 48, d)
    elif pose == 2:
        c.part(segment(c, 23, 40, 22, 28, 7), STEEL)
        c.part(c.ellipse(22, 29, 4, 4), STEEL_DARK)
        arm_growth(c, 60, 48)
    elif pose == 3:
        c.part(segment(c, 24, 40, 44, 60, 6), STEEL)
        c.part(c.ellipse(45, 62, 4, 4), STEEL_DARK)
        sword(c, 46, 63, 76, 90)
        arm_growth(c, 60, 46)
    elif pose == 4:
        arm_growth(c, 60, 46)
        c.part(segment(c, 24, 42, 38, 54, 6), STEEL)
        c.part(c.ellipse(40, 55, 4, 4), STEEL_DARK)
        sword(c, 42, 55, 79, 52)
    elif pose == 5:
        c.part(segment(c, 22, 44, 25, 62, 6), STEEL)
        c.part(c.ellipse(26, 64, 4, 4), STEEL_DARK)
        sword(c, 26, 64, 26, 95)
        arm_growth(c, 58, 52, 0)
    finish(c, drop, kneel)
    return c.image()


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else "."
    strip = np.zeros((H, W * 6, 4), np.uint8)
    for pose in range(6):
        strip[:, pose * W:(pose + 1) * W] = frame(pose)
    image = Image.fromarray(strip, "RGBA")
    image.save(os.path.join(folder, "crypt_warden.png"))
    if len(sys.argv) > 2:
        back = Image.new("RGBA", image.size, (40, 36, 52, 255))
        back.alpha_composite(image)
        back.resize((image.width * 3, image.height * 3), Image.NEAREST).save(sys.argv[2])
    print("Crypt Warden picture written.")


if __name__ == "__main__":
    main()
