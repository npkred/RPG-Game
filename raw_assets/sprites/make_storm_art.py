"""Draws the pictures of the Eye of the Storm: the water orb Thalassor spits.

Run from the project folder:  python3 raw_assets/sprites/make_storm_art.py
Needs Python 3 with Pillow, and island_art.py next to this script (the
palette's colours by name). Writes, overwriting it:
  assets/sprites/weapons/water_orb.png  (14 x 14) a ball of sea water with a
      white glint and a dark rim (src/entities/projectiles/water_orb.tscn)
"""

import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import CLEAR, INK, SEA, WHITE  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def water_orb():
    size = 14
    img = Image.new("RGBA", (size, size), CLEAR)
    px = img.load()
    # Dark to light: the deep sea, then the bright foam at the top left.
    ramp = (SEA[0], SEA[1], SEA[2], SEA[3], SEA[4], SEA[5])
    half = size / 2.0
    for y in range(size):
        for x in range(size):
            nx = (x + 0.5 - half) / (half - 0.5)
            ny = (y + 0.5 - half) / (half - 0.5)
            d = nx * nx + ny * ny
            if d > 1.0:
                continue
            nz = math.sqrt(max(0.0, 1.0 - d))
            lum = -(nx * -0.5 + ny * -0.75) * 0.6 + nz * 0.6
            k = int((lum + 0.25) / 1.3 * (len(ramp) - 1))
            px[x, y] = ramp[max(0, min(len(ramp) - 1, k))]
            if d > 0.78:
                px[x, y] = INK[1]
    # A glint, and a thin bright line round the bottom (light through water).
    px[4, 3] = WHITE
    px[3, 4] = WHITE
    px[4, 4] = SEA[5]
    for x in range(5, 9):
        px[x, 11] = SEA[4]
    return img


def main():
    out = os.path.join(ROOT, "assets", "sprites", "weapons", "water_orb.png")
    water_orb().save(out)
    print("storm art: water_orb.png")


if __name__ == "__main__":
    main()
