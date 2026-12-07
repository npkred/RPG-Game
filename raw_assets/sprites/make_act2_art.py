"""Draws the art of the alien mothership.

Run from the project folder:  python3 raw_assets/sprites/make_act2_art.py
Needs Pillow and numpy. Writes into assets/ (overwriting the old pictures):

  assets/sprites/bosses/overmind.png              2 frames of 128 x 128
                                                  (eye shut and shielded, eye open)
  assets/sprites/objects/cracked_alien_wall.png   64 x 32, alien bricks with cracks
  assets/sprites/enemies/alien_sentry.png         2 frames of 32 x 40
                                                  (watching, about to fire)

The portal and the energy gate are drawn by their scripts, not pictures.
"""

import math
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, __file__.rsplit("/", 1)[0] if "/" in __file__ else ".")
from make_bomb_art import add_cracks, tile  # noqa: E402

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

OUTLINE = np.array((22, 14, 32, 255))
METAL_DARK = np.array((52, 44, 74, 255))
METAL = np.array((84, 74, 112, 255))
METAL_LIGHT = np.array((128, 118, 160, 255))
LIGHT = np.array((120, 255, 230, 255))
BRAIN_DARK = np.array((150, 60, 120, 255))
BRAIN = np.array((214, 104, 168, 255))
BRAIN_LIGHT = np.array((250, 160, 210, 255))
GLASS_RIM = np.array((150, 230, 255, 255))
GLASS_SHINE = np.array((220, 250, 255, 255))
TENTACLE = np.array((110, 70, 150, 255))
TENTACLE_DARK = np.array((70, 40, 104, 255))
EYE_WHITE = np.array((240, 236, 220, 255))
IRIS = np.array((120, 230, 60, 255))
IRIS_DARK = np.array((60, 150, 40, 255))
PUPIL = np.array((16, 12, 20, 255))
LID = np.array((176, 76, 138, 255))


def overmind(eye_open):
    img = np.zeros((128, 128, 4), np.uint8)
    yy, xx = np.mgrid[0:128, 0:128]
    # Tentacles hanging down from both sides of the base, drawn first.
    for side in (-1, 1):
        for k in range(3):
            x0 = 64 + side * (30 + k * 9)
            for t in np.linspace(0, 1, 60):
                x = x0 + side * 10 * t + math.sin(t * 7 + k) * 4
                y = 96 + t * (24 - k * 4)
                r = 4.5 * (1 - t) + 1.5
                m = (xx - x) ** 2 + (yy - y) ** 2 <= r * r
                img[m] = TENTACLE_DARK if k == 1 else TENTACLE
    # The base: a wide metal plinth with a row of lights.
    base = (yy >= 92) & (yy <= 116) & (np.abs(xx - 64) <= 46 - (yy - 92) * 0.5)
    img[base] = METAL
    img[base & (yy >= 108)] = METAL_DARK
    img[base & (yy <= 94)] = METAL_LIGHT
    for lx in range(30, 100, 10):
        img[(np.abs(xx - lx) <= 2) & (np.abs(yy - 101) <= 2)] = LIGHT
    # The glass dome.
    cx, cy, r = 64, 56, 44
    d = np.hypot(xx - cx, yy - cy)
    dome = (d <= r) & (yy <= 94)
    img[dome] = (40, 70, 100, 255)
    # The brain inside: lumpy, with folds.
    brain = np.zeros((128, 128), bool)
    rng = random.Random(3)
    lumps = [(64, 54, 30, 22)] + [(64 + rng.uniform(-24, 24), 50 + rng.uniform(-14, 14),
                                   rng.uniform(9, 13), rng.uniform(8, 11)) for _ in range(9)]
    for lx, ly, rx, ry in lumps:
        brain |= ((xx - lx) / rx) ** 2 + ((yy - ly) / ry) ** 2 <= 1.0
    brain &= dome
    img[brain] = BRAIN
    shade = brain & ((xx - 64) + (yy - 54) * 1.4 > 18)
    img[shade] = BRAIN_DARK
    light = brain & ((xx - 64) + (yy - 54) * 1.4 < -26)
    img[light] = BRAIN_LIGHT
    for k in range(7):
        # Folds: wavy dark lines across the brain.
        y0 = 36 + k * 6
        for x in range(30, 98):
            y = int(round(y0 + math.sin(x * 0.35 + k * 1.7) * 2.2))
            if 0 <= y < 128 and brain[y, x] and abs(x - 64) > 18 - k:
                img[y, x] = BRAIN_DARK
    # The eye in the middle.
    ex, ey = 64, 60
    eye = ((xx - ex) / 17.0) ** 2 + ((yy - ey) / 11.0) ** 2 <= 1.0
    rim = ((xx - ex) / 19.0) ** 2 + ((yy - ey) / 13.0) ** 2 <= 1.0
    img[rim] = OUTLINE
    if eye_open:
        img[eye] = EYE_WHITE
        iris = np.hypot(xx - ex, yy - ey) <= 8.5
        img[eye & iris] = IRIS
        img[eye & iris & (yy > ey + 3)] = IRIS_DARK
        pupil = (np.abs(xx - ex) <= 1.5) & (np.abs(yy - ey) <= 7)
        img[eye & pupil] = PUPIL
        img[(np.abs(xx - (ex - 4)) <= 1) & (np.abs(yy - (ey - 4)) <= 1)] = GLASS_SHINE
        # Red veins.
        for vx, vy in [(50, 58), (51, 61), (77, 59), (78, 62), (52, 64)]:
            img[vy, vx] = (210, 60, 70, 255)
    else:
        img[eye] = LID
        img[eye & (np.abs(yy - ey - (xx - ex) ** 2 * 0.012) <= 1.0)] = OUTLINE
        for lx in range(-12, 13, 4):
            y = int(ey + lx * lx * 0.012) + 2
            img[y:y + 3, ex + lx] = OUTLINE
    # Glass rim and shine on top of everything inside.
    img[dome & (d >= r - 1.5)] = GLASS_RIM
    img[(d > r - 0.5) & (d <= r + 1.5) & (yy <= 94)] = OUTLINE
    shine = (np.abs(np.hypot(xx - (cx - 6), yy - (cy - 6)) - (r - 9)) <= 1.4) & (xx < cx - 14)
    shine &= yy < cy - 4
    img[shine & dome] = GLASS_SHINE
    img[(np.abs(xx - 82) <= 1) & (np.abs(yy - 30) <= 3)] = GLASS_SHINE
    # Dark outline round the base.
    solid = img[:, :, 3] > 0
    edge = solid & ~(np.roll(solid, 1, 0) & np.roll(solid, -1, 0) & np.roll(solid, 1, 1)
                     & np.roll(solid, -1, 1))
    img[edge & ~dome] = OUTLINE
    return Image.fromarray(img, "RGBA")


def cracked_alien_wall():
    sheet = Image.open(ROOT + "assets/tilesets/overworld/overworld_top.png").convert("RGBA")
    brick = tile(sheet, 8, 0)
    img = Image.new("RGBA", (64, 32))
    img.paste(brick, (0, 0))
    img.paste(brick, (32, 0))
    # A darker, sunken patch where the bricks have given way a little.
    px = img.load()
    for y in range(32):
        for x in range(64):
            d = ((x - 32) / 22.0) ** 2 + ((y - 20) / 15.0) ** 2
            if d < 1.0:
                r, g, b, a = px[x, y]
                k = 0.6 + 0.4 * d
                px[x, y] = (int(r * k), int(g * k), int(b * k), a)
    # Cracks glowing cyan: light from the machines behind the wall shows
    # through, so they stand out on the dark bricks.
    img = add_cracks(img, 21, (70, 210, 200, 255), (210, 255, 245, 255),
                     [(32, 2, 1.6, 26), (30, 14, 2.9, 18), (34, 15, 0.3, 18), (26, 24, 2.0, 8)])
    # Loose bits of brick at the foot of the wall.
    for x, y in [(22, 30), (23, 30), (40, 29), (41, 29), (40, 30), (41, 30), (30, 31), (36, 31)]:
        px[x, y] = (110, 96, 140, 255)
    return img


def sentry(charging):
    """A squat alien gun turret: metal feet, a round head with one big lens."""
    img = np.zeros((40, 32, 4), np.uint8)
    yy, xx = np.mgrid[0:40, 0:32]
    # Three stubby legs.
    for lx in (6, 16, 26):
        leg = (np.abs(xx - lx) <= 2) & (yy >= 30) & (yy <= 38)
        img[leg] = METAL_DARK
        img[(np.abs(xx - lx) <= 3) & (yy >= 37) & (yy <= 38)] = METAL
    # The body: a wide drum under the head.
    drum = (np.abs(xx - 16) <= 12) & (yy >= 24) & (yy <= 32)
    img[drum] = METAL
    img[drum & (yy >= 30)] = METAL_DARK
    img[drum & (yy <= 25)] = METAL_LIGHT
    for lx in (8, 13, 19, 24):
        img[(np.abs(xx - lx) <= 1) & (np.abs(yy - 28) <= 1)] = (255, 120, 80, 255) \
            if charging else LIGHT
    # The head: a ball of metal with a band round it.
    d = np.hypot(xx - 16, yy - 15)
    head = d <= 10.5
    img[head] = METAL
    img[head & (xx + yy < 26)] = METAL_LIGHT
    img[head & (xx + yy > 38)] = METAL_DARK
    img[head & (np.abs(yy - 19) <= 0)] = METAL_DARK
    # The lens: cyan while watching, red and glowing when about to fire.
    ring = np.hypot(xx - 16, yy - 14) <= 6.0
    lens = np.hypot(xx - 16, yy - 14) <= 4.5
    img[ring] = OUTLINE
    if charging:
        img[lens] = (255, 70, 60, 255)
        img[lens & (np.hypot(xx - 16, yy - 14) <= 2.5)] = (255, 220, 120, 255)
    else:
        img[lens] = (40, 170, 160, 255)
        img[lens & (np.hypot(xx - 16, yy - 14) <= 2.5)] = LIGHT
    img[(xx == 14) & (yy == 12)] = GLASS_SHINE
    # An antenna with a light on top.
    img[(xx == 16) & (yy >= 2) & (yy <= 4)] = METAL_DARK
    img[(np.abs(xx - 16) <= 1) & (yy >= 0) & (yy <= 1)] = (255, 90, 70, 255) if charging \
        else LIGHT
    # Dark outline round everything.
    solid = img[:, :, 3] > 0
    edge = solid & ~(np.roll(solid, 1, 0) & np.roll(solid, -1, 0) & np.roll(solid, 1, 1)
                     & np.roll(solid, -1, 1))
    img[edge & ~ring] = OUTLINE
    return Image.fromarray(img, "RGBA")


def main():
    sheet = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    sheet.paste(overmind(False), (0, 0))
    sheet.paste(overmind(True), (128, 0))
    sheet.save(ROOT + "assets/sprites/bosses/overmind.png")
    cracked_alien_wall().save(ROOT + "assets/sprites/objects/cracked_alien_wall.png")
    turret = Image.new("RGBA", (64, 40), (0, 0, 0, 0))
    turret.paste(sentry(False), (0, 0))
    turret.paste(sentry(True), (32, 0))
    turret.save(ROOT + "assets/sprites/enemies/alien_sentry.png")
    print("Mothership pictures written.")


if __name__ == "__main__":
    main()
