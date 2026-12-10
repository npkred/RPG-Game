#!/usr/bin/env python3
"""Draws the cloud shadows that drift over outdoor rooms by day.

Writes assets/sprites/effects/cloud_shadows.png: a sheet of soft white blobs
on nothing, which repeats without a seam in both directions. The game draws
it dark and faint over the room, twice as large, and lets it drift
(src/effects/cloud_shadows.gd). White with a see-through edge, so the game
picks the colour and the strength.

Run from the project folder:  python3 raw_assets/sprites/make_cloud_shadow_art.py
"""

import math
import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "effects" / "cloud_shadows.png"

WIDTH = 320
HEIGHT = 240
# How much of the sheet is cloud (0 to 1), and how much with the soft edge
# round each cloud counted in.
COVER = 0.3
EDGE_COVER = 0.335
# (cells across, cells down, weight): big shapes first, then finer wobble.
LAYERS = [(4, 3, 0.58), (8, 6, 0.28), (16, 12, 0.14)]


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def layer(cells_x, cells_y, rng):
    """One sheet of smooth noise that repeats at the edges."""
    grid = [[rng.random() for _ in range(cells_x)] for _ in range(cells_y)]
    values = []
    for y in range(HEIGHT):
        gy = y * cells_y / HEIGHT
        y0 = int(gy) % cells_y
        y1 = (y0 + 1) % cells_y
        ty = smooth(gy - math.floor(gy))
        row = []
        for x in range(WIDTH):
            gx = x * cells_x / WIDTH
            x0 = int(gx) % cells_x
            x1 = (x0 + 1) % cells_x
            tx = smooth(gx - math.floor(gx))
            top = grid[y0][x0] * (1.0 - tx) + grid[y0][x1] * tx
            low = grid[y1][x0] * (1.0 - tx) + grid[y1][x1] * tx
            row.append(top * (1.0 - ty) + low * ty)
        values.append(row)
    return values


def main():
    rng = random.Random(4127)
    sheets = [(layer(cx, cy, rng), weight) for cx, cy, weight in LAYERS]
    values = [
        [sum(sheet[y][x] * weight for sheet, weight in sheets) for x in range(WIDTH)]
        for y in range(HEIGHT)
    ]
    ranked = sorted(value for row in values for value in row)
    core = ranked[int(len(ranked) * (1.0 - COVER))]
    edge = ranked[int(len(ranked) * (1.0 - EDGE_COVER))]
    image = Image.new("RGBA", (WIDTH, HEIGHT), (255, 255, 255, 0))
    pixels = image.load()
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if values[y][x] > core:
                pixels[x, y] = (255, 255, 255, 255)
            elif values[y][x] > edge:
                pixels[x, y] = (255, 255, 255, 120)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUT)
    solid = sum(1 for y in range(HEIGHT) for x in range(WIDTH) if pixels[x, y][3] > 0)
    print(f"wrote {OUT.relative_to(ROOT)} ({100 * solid // (WIDTH * HEIGHT)}% cloud)")


if __name__ == "__main__":
    main()
