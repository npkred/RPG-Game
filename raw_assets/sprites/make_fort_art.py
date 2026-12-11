"""Draws the pictures of Blackgale Fort, the corsairs' rock: the locked iron
gate in a fort wall, the cannon and its cannonball.

Run from the project folder:  python3 raw_assets/sprites/make_fort_art.py
Needs Python 3 with Pillow, and island_art.py next to this script (the
palette's colours by name). Reads the fort wall tile from the island tile
sheet (assets/tilesets/overworld/islands_top.png, as island_tiles.json says)
and writes, overwriting them:
  assets/sprites/objects/fort_gate.png  (64 x 32) a locked iron gate filling
      a gap two tiles wide in a fort wall, with its padlock
      (src/entities/objects/locked_gate.tscn)
  assets/sprites/objects/cannon.png  (64 x 32) two frames of 32 x 32 of a
      cannon seen from above, its muzzle down: at rest, and kicked back by a
      shot (src/entities/objects/cannon.tscn)
  assets/sprites/weapons/cannonball.png  (12 x 12) the iron ball it fires
      (src/entities/projectiles/cannonball.tscn)
"""

import json
import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import CLEAR, GREY, INK, ORANGE, WOOD, YELLOW  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SHEET = os.path.join(ROOT, "assets", "tilesets", "overworld", "islands_top.png")
TILES = os.path.join(ROOT, "raw_assets", "maps", "island_tiles.json")


def tile(name):
    with open(TILES, encoding="utf-8") as f:
        cell = json.load(f)["tiles"][name]["cell"]
    sheet = Image.open(SHEET).convert("RGBA")
    return sheet.crop((cell[0] * 32, cell[1] * 32, cell[0] * 32 + 32, cell[1] * 32 + 32))


def fort_gate():
    img = Image.new("RGBA", (64, 32), CLEAR)
    wall = tile("fort_wall")
    img.paste(wall, (0, 0))
    img.paste(wall, (32, 0))
    px = img.load()
    # The dark passage behind the gate, under a stone lintel.
    for y in range(6, 32):
        for x in range(6, 58):
            px[x, y] = INK[0]
    for x in range(4, 60):
        px[x, 4] = GREY[2]
        px[x, 5] = GREY[0]
    # Iron bars, lit from the left, with spikes poking out at the bottom.
    for bx in range(8, 57, 6):
        for y in range(6, 31):
            px[bx, y] = INK[2]
            px[bx + 1, y] = GREY[0]
            px[bx + 2, y] = INK[1]
        px[bx + 1, 31] = GREY[1]
    # Two cross bars, riveted.
    for cy in (11, 24):
        for x in range(6, 58):
            px[x, cy] = GREY[1]
            px[x, cy + 1] = INK[2]
            px[x, cy + 2] = INK[1]
        for bx in range(8, 57, 6):
            px[bx + 1, cy + 1] = GREY[2]
    # The padlock in the middle: a brass body under an iron shackle.
    for y in range(14, 18):
        for x in range(29, 35):
            if (x in (29, 34)) or y == 14:
                px[x, y] = GREY[1] if x == 29 else INK[2]
    for y in range(17, 24):
        for x in range(27, 37):
            edge = x in (27, 36) or y in (17, 23)
            if edge:
                px[x, y] = ORANGE[0]
            elif x < 30 and y < 20:
                px[x, y] = YELLOW[1]
            elif x < 33:
                px[x, y] = YELLOW[0]
            else:
                px[x, y] = ORANGE[1]
    px[31, 20] = INK[0]
    px[32, 20] = INK[0]
    px[31, 21] = INK[0]
    return img


def cannon(kick):
    img = Image.new("RGBA", (32, 32), CLEAR)
    px = img.load()
    # The wooden carriage, seen from above, slides back with the barrel.
    ctop = 4 - kick // 2
    for y in range(ctop, ctop + 15):
        for x in range(8, 24):
            edge = x in (8, 23) or y in (ctop, ctop + 14)
            if edge:
                px[x, y] = WOOD[0]
            elif x < 11:
                px[x, y] = WOOD[3]
            elif x > 20:
                px[x, y] = WOOD[1]
            else:
                px[x, y] = WOOD[2] if (y - ctop) % 4 else WOOD[1]
    # Its two big wheels, iron-rimmed, with spokes.
    for wx in (4, 24):
        for y in range(ctop + 1, ctop + 14):
            for x in range(wx, wx + 4):
                rim = y in (ctop + 1, ctop + 13) or x in (wx, wx + 3)
                if rim:
                    px[x, y] = INK[0] if x == wx + 3 else GREY[0]
                else:
                    px[x, y] = WOOD[1] if (y - ctop) % 3 else WOOD[3]
    # The iron barrel down the middle, round and lit from the top left, with
    # a fat breech at the back and a flared muzzle.
    top = 3 - kick
    bottom = 28 - kick
    ramp = (GREY[2], GREY[1], GREY[0], INK[2], INK[2], INK[1], INK[1], INK[0])
    for y in range(max(top, 0), bottom + 1):
        half = 4
        if y < top + 6:
            half = 6
        elif y > bottom - 3:
            half = 5
        for x in range(16 - half, 16 + half):
            lean = (x - (16 - half)) / (2 * half - 1)
            px[x, y] = ramp[min(int(lean * len(ramp)), len(ramp) - 1)]
        px[16 - half, y] = INK[0]
        px[15 + half, y] = INK[0]
    for x in range(11, 21):
        px[x, max(top, 0)] = INK[0]
    # Bands round the barrel, and the dark mouth at its end.
    for y in (top + 6, top + 13):
        for x in range(11, 21):
            if px[x, y][3]:
                px[x, y] = GREY[1] if x < 15 else INK[1]
    for x in range(12, 20):
        px[x, bottom] = INK[0]
        px[x, bottom - 1] = INK[0] if 13 <= x <= 18 else GREY[0]
    # The fuse at the back, glowing.
    if top >= 1:
        px[16, top] = ORANGE[1]
        px[16, top - 1] = YELLOW[0]
    return img


def cannonball():
    img = Image.new("RGBA", (12, 12), CLEAR)
    px = img.load()
    ramp = (INK[0], INK[1], INK[2], GREY[0], GREY[1], GREY[3])
    for y in range(12):
        for x in range(12):
            nx = (x + 0.5 - 6.0) / 5.5
            ny = (y + 0.5 - 6.0) / 5.5
            d = nx * nx + ny * ny
            if d > 1.0:
                continue
            nz = math.sqrt(max(0.0, 1.0 - d))
            lum = -(nx * -0.55 + ny * -0.8) * 0.7 + nz * 0.5
            k = int((lum + 0.3) / 1.4 * (len(ramp) - 1))
            px[x, y] = ramp[max(0, min(len(ramp) - 2, k))]
            if d > 0.8:
                px[x, y] = INK[0]
    px[3, 3] = ramp[-1]
    px[4, 3] = ramp[-2]
    return img


def main():
    out = os.path.join(ROOT, "assets", "sprites")
    fort_gate().save(os.path.join(out, "objects", "fort_gate.png"))
    sheet = Image.new("RGBA", (64, 32), CLEAR)
    sheet.paste(cannon(0), (0, 0))
    sheet.paste(cannon(3), (32, 0))
    sheet.save(os.path.join(out, "objects", "cannon.png"))
    cannonball().save(os.path.join(out, "weapons", "cannonball.png"))
    print("fort art: fort_gate.png, cannon.png, cannonball.png")


if __name__ == "__main__":
    main()
