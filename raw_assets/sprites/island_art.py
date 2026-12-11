"""Shared drawing helpers for the Starfall Isles tile sheets: the palette's
colours by name, tileable noise and a few ways to paint round shapes.

Imported by make_island_tiles.py and island_edges.py; it draws nothing by
itself. Every colour here is a colour of raw_assets/palette/starfall_palette.gpl,
so the pictures need no palette pass afterwards.
"""

import math
import random

from PIL import Image

T = 32
CLEAR = (0, 0, 0, 0)


def _hex(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


# The palette, ramp by ramp from dark to light.
INK = [_hex(h) for h in ("1a1430", "2c2350", "3b3f78")]
GREY = [_hex(h) for h in ("5a6390", "8a95bd", "c3cbe6", "eef1fb", "ffffff")]
SAND = [_hex(h) for h in ("a0603c", "d4925a", "f0c27a", "fae0a4", "fff4d6")]
WOOD = [_hex(h) for h in ("4a2a2e", "7a4235", "ab6440", "d08a52")]
GRASS = [_hex(h) for h in ("1e5a4a", "2b8a4e", "4cb050", "86d14c", "c4ee6a")]
JUNGLE = [_hex(h) for h in ("143c3e", "1d6b58", "2f9a6a")]
SEA = [_hex(h) for h in ("1d3a7a", "2560b8", "2f8fd8", "4ec2ec", "9ae6f5", "dcfaff")]
SHALLOW = [_hex(h) for h in ("36c4b8", "7ae8d2")]
RED = [_hex(h) for h in ("6e1f3c", "b5304a", "e8504a", "ff8a72")]
ORANGE = [_hex(h) for h in ("d0642a", "f59a3a", "ffc65a")]
YELLOW = [_hex(h) for h in ("ffe066", "fff3a8")]
CORAL = [_hex(h) for h in ("c2457a", "f07aa0", "ffb6c8")]
PURPLE = [_hex(h) for h in ("3e2a6e", "6a3fa0", "9a6ad0", "d0a8f2")]
BASALT = [_hex(h) for h in ("2a2238", "463a52", "6a5c70")]
WHITE = GREY[4]
SHADOW = INK[0][:3]


def blank():
    return Image.new("RGBA", (T, T), CLEAR)


class Noise:
    """Smooth value noise that repeats every 32 pixels, so a texture made
    from it tiles without seams."""

    def __init__(self, seed, cells=4):
        rng = random.Random(seed)
        self.cells = cells
        self.grid = [[rng.random() for _ in range(cells)] for _ in range(cells)]

    def at(self, x, y):
        n = self.cells
        fx = (x % T) / T * n
        fy = (y % T) / T * n
        x0, y0 = int(fx), int(fy)
        tx, ty = fx - x0, fy - y0
        tx = tx * tx * (3 - 2 * tx)
        ty = ty * ty * (3 - 2 * ty)
        g = self.grid
        a = g[y0 % n][x0 % n]
        b = g[y0 % n][(x0 + 1) % n]
        c = g[(y0 + 1) % n][x0 % n]
        d = g[(y0 + 1) % n][(x0 + 1) % n]
        return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def layered(seed, weights=((4, 0.6), (8, 0.3), (16, 0.1))):
    """Noise of a few sizes added together, 0 to 1."""
    layers = [(Noise(seed * 31 + i, cells), w) for i, (cells, w) in enumerate(weights)]
    total = sum(w for _, w in layers)

    def at(x, y):
        return sum(n.at(x, y) * w for n, w in layers) / total

    return at


def cells(seed, count, jitter=1.0):
    """Points spread over the tile for stones and cracks (Voronoi cells that
    wrap round the edges)."""
    rng = random.Random(seed)
    side = int(math.ceil(math.sqrt(count)))
    step = T / side
    pts = []
    for j in range(side):
        for i in range(side):
            pts.append(((i + 0.5 + rng.uniform(-0.4, 0.4) * jitter) * step,
                        (j + 0.5 + rng.uniform(-0.4, 0.4) * jitter) * step))
    return pts


def nearest_two(x, y, pts):
    """The index of the nearest point and the distances to the nearest two,
    measured round the edges of the tile."""
    best = (1e9, -1)
    second = 1e9
    for i, (px, py) in enumerate(pts):
        dx = abs(x + 0.5 - px)
        dy = abs(y + 0.5 - py)
        dx = min(dx, T - dx)
        dy = min(dy, T - dy)
        d = math.hypot(dx, dy)
        if d < best[0]:
            second = best[0]
            best = (d, i)
        elif d < second:
            second = d
    return best[1], best[0], second


def put(img, x, y, color, wrap=False):
    if wrap:
        img.putpixel((x % T, y % T), color)
    elif 0 <= x < T and 0 <= y < T:
        img.putpixel((x, y), color)


def lit_ellipse(img, cx, cy, rx, ry, ramp, light=(-0.55, -0.8), bias=0.0):
    """An oval lit from the top left: its colours run through the ramp
    (dark to light) by how much each point faces the light."""
    for y in range(T):
        for x in range(T):
            nx = (x + 0.5 - cx) / rx
            ny = (y + 0.5 - cy) / ry
            d = nx * nx + ny * ny
            if d > 1.0:
                continue
            nz = math.sqrt(max(0.0, 1.0 - d))
            lum = -(nx * light[0] + ny * light[1]) * 0.75 + nz * 0.45 + bias
            k = int((lum + 0.35) / 1.25 * len(ramp))
            img.putpixel((x, y), ramp[max(0, min(len(ramp) - 1, k))])


def outline(img, color, only_bottom=False):
    """A one-pixel line round everything drawn (or only under it)."""
    src = img.copy()
    for y in range(T):
        for x in range(T):
            if src.getpixel((x, y))[3]:
                continue
            near = [(0, -1)] if only_bottom else [(0, -1), (0, 1), (-1, 0), (1, 0)]
            for dx, dy in near:
                q = (x + dx, y + dy)
                if 0 <= q[0] < T and 0 <= q[1] < T and src.getpixel(q)[3]:
                    img.putpixel((x, y), color)
                    break


def over(base, top):
    out = base.copy()
    out.alpha_composite(top)
    return out


def oval_shadow(ground, under, shadow_color, cx, cy, rx, ry):
    """A soft oval shadow on the ground picture under a thing (darker ground
    colour where the thing is not)."""
    out = ground.copy()
    for y in range(T):
        for x in range(T):
            d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
            if d <= 1.0 and not under.getpixel((x, y))[3]:
                out.putpixel((x, y), shadow_color)
    return out


def scatter(rng, n, margin=2):
    return [(rng.randint(margin, T - 1 - margin), rng.randint(margin, T - 1 - margin))
            for _ in range(n)]
