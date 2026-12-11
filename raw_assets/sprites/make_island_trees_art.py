"""Draws the trees of the Starfall Isles.

Run from anywhere:  python3 raw_assets/sprites/make_island_trees_art.py
Needs Pillow. Writes into assets/sprites/objects/ (the bottom middle of
each picture stands on the tree's position; src/entities/objects/forest_tree.gd
places it):

  island_palm.png   112 x 128 a coconut palm leaning a little to the right
  island_palm_2.png 112 x 128 a coconut palm leaning to the left
  jungle_tree.png   112 x 128 a broad jungle tree with hanging vines
  dead_tree.png     72 x 104  a burnt tree of Ember Isle

Every colour is one of the shared palette (raw_assets/palette/).
"""

import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import BASALT, GRASS, INK, JUNGLE, ORANGE, SAND, WOOD  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "sprites", "objects"))


class Canvas:
    def __init__(self, w, h):
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.w, self.h = w, h

    def put(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), c)

    def filled(self, x, y):
        x, y = int(round(x)), int(round(y))
        return 0 <= x < self.w and 0 <= y < self.h and self.img.getpixel((x, y))[3] > 0

    def disc(self, cx, cy, r, c):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.put(x, y, c)

    def outline(self, color):
        src = self.img.copy()
        for y in range(self.h):
            for x in range(self.w):
                if src.getpixel((x, y))[3]:
                    continue
                for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                    qx, qy = x + dx, y + dy
                    if 0 <= qx < self.w and 0 <= qy < self.h and src.getpixel((qx, qy))[3]:
                        self.img.putpixel((x, y), color)
                        break


def trunk_points(base, top, bend, steps):
    (bx, by), (tx, ty) = base, top
    pts = []
    for i in range(steps + 1):
        t = i / steps
        x = bx + (tx - bx) * t + math.sin(t * math.pi) * bend
        y = by + (ty - by) * t
        pts.append((x, y))
    return pts


def palm(lean):
    cv = Canvas(112, 128)
    base = (56 - lean * 4, 126)
    top = (56 + lean * 10, 42)
    pts = trunk_points(base, top, lean * 6, 86)
    # The trunk: rings of bark, lit on the left.
    for i, (x, y) in enumerate(pts):
        r = 5.5 - 2.0 * i / len(pts)
        ring = (i // 5) % 2
        for dx in range(-int(r) - 1, int(r) + 2):
            if abs(dx) > r:
                continue
            side = dx / max(r, 1)
            if side < -0.35:
                c = SAND[2] if ring else SAND[1]
            elif side < 0.4:
                c = SAND[1] if ring else WOOD[3]
            else:
                c = WOOD[2] if ring else WOOD[1]
            if i % 5 == 0:
                c = WOOD[1] if side < 0.4 else WOOD[0]
            cv.put(x + dx, y, c)
    # Roots spreading at the foot.
    for dx in (-7, -5, 5, 7):
        cv.put(base[0] + dx, base[1], WOOD[1])
        cv.put(base[0] + dx * 0.7, base[1] - 1, WOOD[2])
    tx, ty = top
    # Fronds: long drooping leaves from the top, each a curved spine with
    # leaflets swept back along both sides (the far ones first, darker).
    rng = random.Random(41 + lean)
    fronds = [(-160, 0), (-20, 0), (-120, 0), (-60, 0), (-95, 0), (195, 1), (-15, 1), (160, 1),
              (20, 1), (-180, 1), (5, 1)]
    for a, near in fronds:
        ang = math.radians(a)
        length = rng.uniform(36, 44) if near else rng.uniform(28, 34)
        droop = rng.uniform(22, 30) if abs(math.cos(ang)) > 0.4 else 12
        prev = None
        for n_leaf, s10 in enumerate(range(0, int(length * 10), 10)):
            s = s10 / 10.0
            t = s / length
            x = tx + math.cos(ang) * s
            y = ty + math.sin(ang) * s * 0.5 + droop * t * t
            if prev is not None:
                dx, dy = x - prev[0], y - prev[1]
                n = math.hypot(dx, dy) or 1.0
                dx, dy = dx / n, dy / n
                leaf = (2.0 + 7.5 * math.sin(math.pi * min(1.0, t * 1.1))) * (1.0 if near else 0.8)
                for side in (-1, 1):
                    px, py = -dy * side, dx * side
                    # Swept back towards the trunk and pulled down a little.
                    lx, ly = px * 0.75 - dx * 0.45, py * 0.75 - dy * 0.45 + 0.45
                    ln = math.hypot(lx, ly)
                    lx, ly = lx / ln, ly / ln
                    upper = py < 0
                    odd = n_leaf % 2
                    for k in range(int(leaf) + (1 if odd else -1)):
                        if near and upper:
                            c = GRASS[3] if odd else GRASS[2]
                            if k == 0:
                                c = GRASS[4]
                        elif near:
                            c = GRASS[2] if odd else GRASS[1]
                        else:
                            c = GRASS[1] if odd else GRASS[0]
                        cv.put(x + lx * k, y + ly * k, c)
                cv.put(x, y, GRASS[4] if near else GRASS[1])
            prev = (x, y)
    # Coconuts under the crown.
    for cx, cy in ((tx - 4, ty + 5), (tx + 3, ty + 6), (tx - 1, ty + 9)):
        cv.disc(cx, cy, 3.2, WOOD[1])
        cv.put(cx - 1, cy - 1, WOOD[3])
        cv.put(cx - 1, cy - 2, SAND[1])
    cv.outline(INK[1])
    return cv.img


def jungle_tree():
    cv = Canvas(112, 128)
    # Trunk with buttress roots.
    for y in range(64, 127):
        t = (y - 64) / 62
        r = 7 + (t ** 3) * 12
        for dx in range(-int(r), int(r) + 1):
            side = dx / r
            c = WOOD[2] if side < -0.3 else (WOOD[1] if side < 0.45 else WOOD[0])
            if (dx + y // 3) % 7 == 0:
                c = WOOD[1] if c != WOOD[0] else INK[1]
            cv.put(56 + dx, y, c)
    # Crown: overlapping clumps of leaves, lit from the top left.
    rng = random.Random(77)
    clumps = [(56, 40, 30), (30, 52, 20), (82, 50, 21), (44, 26, 18), (70, 28, 18), (56, 60, 20)]
    for cx, cy, r in clumps:
        for y in range(int(cy - r), int(cy + r) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                d = ((x - cx) ** 2 + (y - cy) ** 2) / (r * r)
                if d > 1.0:
                    continue
                light = -(x - cx) * 0.5 - (y - cy) * 0.8
                k = light / r + rng.uniform(-0.12, 0.12)
                c = JUNGLE[0] if k < -0.45 else (JUNGLE[1] if k < 0.05 else
                                                 (JUNGLE[2] if k < 0.45 else GRASS[2]))
                cv.put(x, y, c)
    for _ in range(60):
        x, y = rng.randint(10, 100), rng.randint(10, 80)
        if cv.filled(x, y):
            cv.put(x, y, GRASS[3])
            cv.put(x + 1, y + 1, JUNGLE[0])
    # Hanging vines with a few flowers.
    for vx in (24, 40, 75, 90):
        top = 58 + rng.randint(0, 6)
        for y in range(top, top + rng.randint(18, 32)):
            x = vx + int(round(math.sin(y / 4.0)))
            cv.put(x, y, GRASS[1])
            if y % 6 == 0:
                cv.put(x + 1, y, GRASS[2])
        cv.put(vx, top + 12, ORANGE[1])
    cv.outline(INK[1])
    return cv.img


def dead_tree():
    cv = Canvas(72, 104)

    def branch(x, y, ang, length, width, depth):
        for s in range(int(length)):
            x += math.cos(ang)
            y += math.sin(ang)
            for w in range(-int(width), int(width) + 1):
                side = w / max(width, 1)
                c = BASALT[2] if side < -0.3 else (BASALT[1] if side < 0.5 else BASALT[0])
                cv.put(x + w * -math.sin(ang), y + w * math.cos(ang), c)
            width = max(0.6, width - 0.08)
        if depth:
            branch(x, y, ang - 0.55, length * 0.62, width, depth - 1)
            branch(x, y, ang + 0.5, length * 0.58, width, depth - 1)

    branch(36, 103, -math.pi / 2, 50, 5, 3)
    for x, y in ((33, 96), (40, 80), (31, 70)):
        cv.put(x, y, ORANGE[0])
        cv.put(x, y + 1, ORANGE[1])
    cv.outline(INK[0])
    return cv.img


def main():
    os.makedirs(OUT, exist_ok=True)
    palm(1).save(os.path.join(OUT, "island_palm.png"))
    palm(-1).save(os.path.join(OUT, "island_palm_2.png"))
    jungle_tree().save(os.path.join(OUT, "jungle_tree.png"))
    dead_tree().save(os.path.join(OUT, "dead_tree.png"))
    print("Wrote island_palm.png, island_palm_2.png, jungle_tree.png, dead_tree.png")


if __name__ == "__main__":
    main()
