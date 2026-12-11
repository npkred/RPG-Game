"""The edge sheet of the Starfall Isles (see make_island_tiles.py): the wavy
borders where one ground runs onto another, the front faces of walls and
cliffs, the shadows they cast, and small details for plain ground.

The game lays these pieces over a room's tiles when it loads
(src/world/tile_shading.gd); the tile set's metadata tells it where each
piece is. The sheet is a grid of 32 x 32 pieces, 12 across:

  For each ground in BORDERED (make_island_tiles.py), four rows:
    row 1  the border along one side of a tile, 3 shapes per side:
           north 1-3, east 4-6, south 7-9, west 10-12 (the ground lies on
           that side of the tile the piece is drawn on)
    row 2  the shadow under each of those borders
    row 3  outer corners (the ground touches only that corner): north-east,
           south-east, south-west, north-west; then inner corners (the
           ground lies on both sides of that corner), in the same order
    row 4  the shadow under each corner
  Then two rows for walls:
    row 1  the front face of each wall in WALL_ORDER, then (columns 10, 11
           and 12) the lit top edge, the lit left edge and the dark right
           edge of any wall
    row 2  the shadow a wall casts on the ground south-east of it: piece n
           is for a tile with a wall to the north (n has 1), to the west
           (n has 2) and to the north-west (n has 4); piece 0 is empty
  Then one row of 6 small details for each ground in DETAILED.

Light comes from the top left: a border's edge that faces down or right gets
a dark line and a small shadow, an edge that faces up or left a light line.
Sand running onto water gets a line of white foam instead.
"""

import math
import random

from PIL import Image

from island_art import (BASALT, CLEAR, GRASS, JUNGLE, ORANGE, SAND, SEA, SHADOW, SHALLOW, T, WOOD,
                        YELLOW, blank, put)
from island_grounds import GROUND_ART, WALLS

COLUMNS = 12
END_DEPTH = 5
SHADOW_ALPHAS = (84, 40)
FACE_HEIGHT = 14
WALL_SHADOW_OFFSET = (5, 8)
WALL_SHADOW_ALPHAS = (78, 40)
LIT_COLUMN = 9
DETAILS = 6
FOAMY = ("sand", "white")

# The dark and light rim of each ground's borders.
RIMS = {
    "grass": (GRASS[1], GRASS[4]),
    "jungle": (JUNGLE[0], JUNGLE[2]),
    "sand": (SAND[1], SAND[4]),
    "white": (SAND[2], SAND[4]),
    "dirt": (WOOD[1], SAND[2]),
    "path": (SAND[0], SAND[4]),
    "basalt": (BASALT[0], BASALT[2]),
    "water": (SHALLOW[0], SEA[4]),
}


def depth(shape, i):
    """How far a border of the given shape reaches in at step i along its
    side: flat at both ends so that borders side by side meet."""
    if i < 6 or i > 25:
        return END_DEPTH
    t = (i - 6) / 19.0
    swell = math.sin(math.pi * t) ** 2
    if shape == 0:
        reach = 4.0 * swell
    elif shape == 1:
        reach = -2.6 * swell
    else:
        reach = 3.4 * math.sin(math.pi * t) * math.sin(2.0 * math.pi * t) * 1.3
    return END_DEPTH + int(round(reach))


def band_mask(side, shape):
    mask = set()
    for i in range(T):
        for k in range(depth(shape, i)):
            mask.add({"n": (i, k), "s": (i, T - 1 - k), "w": (k, i), "e": (T - 1 - k, i)}[side])
    return mask


def straight(side):
    out = set()
    for i in range(T):
        for k in range(END_DEPTH):
            out.add({"n": (i, k), "s": (i, T - 1 - k), "w": (k, i), "e": (T - 1 - k, i)}[side])
    return out


CORNERS = {"ne": (T, 0), "se": (T, T), "sw": (0, T), "nw": (0, 0)}
CORNER_SIDES = {"ne": ("n", "e"), "se": ("s", "e"), "sw": ("s", "w"), "nw": ("n", "w")}


def outer_corner(corner):
    cx, cy = CORNERS[corner]
    r = END_DEPTH + 0.2
    return {(x, y) for x in range(T) for y in range(T)
            if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r}


def inner_corner(corner):
    cx, cy = CORNERS[corner]
    r = float(END_DEPTH)
    sx = -1 if cx else 1
    sy = -1 if cy else 1
    ox = cx + sx * (END_DEPTH + r)
    oy = cy + sy * (END_DEPTH + r)
    mask = set()
    for y in range(T):
        for x in range(T):
            px, py = x + 0.5, y + 0.5
            if (px - ox) * sx <= 0 and (py - oy) * sy <= 0 and \
                    (px - ox) ** 2 + (py - oy) ** 2 > r * r:
                mask.add((x, y))
    return mask


def _inside(p, mask, around):
    x, y = p
    if not (0 <= x < T and 0 <= y < T):
        return True
    return p in mask or p in around


def paint(mask, around, texture, dark, light, foam):
    piece = blank()
    shadow = blank()
    for (x, y) in mask:
        down = not _inside((x, y + 1), mask, around)
        right = not _inside((x + 1, y), mask, around)
        up = not _inside((x, y - 1), mask, around)
        left = not _inside((x - 1, y), mask, around)
        if down or right:
            color = dark
        elif up or left:
            color = light
        else:
            color = texture.getpixel((x, y))
        piece.putpixel((x, y), color)
        for dx, dy, edge in ((0, 1, down), (1, 0, right), (0, -1, up), (-1, 0, left)):
            q = (x + dx, y + dy)
            if not edge or _inside(q, mask, around):
                continue
            if foam:
                # A line of foam where the sand meets the water, all round.
                if piece.getpixel(q)[3] == 0:
                    shadow.putpixel(q, SEA[5])
            elif dx >= 0 and dy >= 0:
                for step, alpha in enumerate(SHADOW_ALPHAS, start=1):
                    s = (x + dx * step, y + dy * step)
                    if not _inside(s, mask, around) and shadow.getpixel(s)[3] < alpha:
                        shadow.putpixel(s, SHADOW + (alpha,))
    return piece, shadow


def ground_rows(name):
    texture = GROUND_ART[name](0)
    dark, light = RIMS[name]
    foam = name in FOAMY
    rows = [Image.new("RGBA", (COLUMNS * T, T), CLEAR) for _ in range(4)]
    col = 0
    for side in ("n", "e", "s", "w"):
        for shape in range(3):
            piece, shadow = paint(band_mask(side, shape), set(), texture, dark, light, foam)
            rows[0].paste(piece, (col * T, 0))
            rows[1].paste(shadow, (col * T, 0))
            col += 1
    col = 0
    for kind in ("outer", "inner"):
        for corner in ("ne", "se", "sw", "nw"):
            if kind == "outer":
                mask, around = outer_corner(corner), set()
            else:
                a, b = CORNER_SIDES[corner]
                around = straight(a) | straight(b)
                mask = inner_corner(corner)
            piece, shadow = paint(mask, around, texture, dark, light, foam)
            rows[2].paste(piece, (col * T, 0))
            rows[3].paste(shadow, (col * T, 0))
            col += 1
    return rows


def wall_face(name):
    """The front of a wall or cliff, seen from the side: courses of stone
    in the wall's face colours, a lit lip along the top, darker towards the
    ground, a dark line where it meets the ground."""
    _, face_ramp, accent = WALLS[name]
    dark, mid_dark, mid, light, lip = face_ramp
    rng = random.Random(sum(map(ord, name)) * 7)
    face = blank()
    top = T - FACE_HEIGHT
    rocky = name in ("cliff", "rock", "basalt_wall")
    for x in range(T):
        face.putpixel((x, top), lip)
        face.putpixel((x, T - 1), dark)
    if rocky:
        # Rough rock: vertical streaks of light and shade.
        x = 0
        while x < T:
            w = rng.randint(3, 6)
            tone = rng.choice((mid, mid, light, mid_dark))
            for i in range(x, min(x + w, T)):
                for k in range(1, FACE_HEIGHT - 1):
                    c = tone
                    if i == x + w - 1:
                        c = mid_dark if tone != mid_dark else dark
                    if k > FACE_HEIGHT - 5 and c == light:
                        c = mid
                    if k == FACE_HEIGHT - 2:
                        c = mid_dark
                    face.putpixel((i, top + k), c)
            x += w
        for _ in range(4):
            x, k = rng.randrange(T), rng.randint(2, FACE_HEIGHT - 4)
            put(face, x, top + k, dark)
            put(face, x, top + k + 1, dark)
    else:
        courses = [(1, 7), (8, FACE_HEIGHT - 1)]
        for x in range(T):
            face.putpixel((x, top + 7), dark)
        for c_i, (a, b) in enumerate(courses):
            x = -rng.randint(0, 6) if c_i == 0 else -rng.randint(4, 9)
            while x < T:
                w = rng.randint(8, 12)
                base = rng.choice((mid, mid, light if c_i == 0 else mid_dark))
                for k in range(a, b):
                    for i in range(max(x, 0), min(x + w - 1, T)):
                        c = base
                        if k == a:
                            c = light if base != light else lip
                        elif k == b - 1:
                            c = mid_dark if base != mid_dark else dark
                        face.putpixel((i, top + k), c)
                    if 0 <= x + w - 1 < T:
                        face.putpixel((x + w - 1, top + k), dark)
                x += w
    # A little of the wall's accent (moss, coral, embers) along the lip.
    for x in range(T):
        if rng.random() < 0.3:
            face.putpixel((x, top), accent)
            if rng.random() < 0.4:
                face.putpixel((x, top + 1), accent)
    return face


def edge_lines():
    lit_top, lit_left, dark_right = blank(), blank(), blank()
    for i in range(T):
        lit_top.putpixel((i, 0), (255, 255, 255, 76))
        lit_top.putpixel((i, 1), (255, 255, 255, 30))
        lit_left.putpixel((0, i), (255, 255, 255, 54))
        dark_right.putpixel((T - 1, i), SHADOW + (96,))
        dark_right.putpixel((T - 2, i), SHADOW + (40,))
    return lit_top, lit_left, dark_right


def wall_shadow(flags):
    piece = blank()
    ox, oy = WALL_SHADOW_OFFSET

    def shaded(x, y):
        sx, sy = x - ox, y - oy
        return ((sy < 0 <= sx and flags & 1) or (sx < 0 <= sy and flags & 2)
                or (sx < 0 and sy < 0 and flags & 4))

    for y in range(T):
        for x in range(T):
            if shaded(x, y):
                soft = not shaded(x - 1, y) or not shaded(x, y - 1)
                if x == 0 or y == 0:
                    soft = False
                piece.putpixel((x, y), SHADOW + (WALL_SHADOW_ALPHAS[1 if soft else 0],))
    return piece


def detail_row(name):
    """Six small details for a plain ground: patches a shade darker and
    lighter, and marks typical of it (tufts, pebbles, ripples, cracks)."""
    tones = {
        "grass": (GRASS[1], GRASS[3], GRASS[4]),
        "jungle": (JUNGLE[0], JUNGLE[2], GRASS[2]),
        "sand": (SAND[1], SAND[3], SAND[4]),
        "white": (SAND[2], SAND[4], SAND[3]),
        "dirt": (WOOD[1], SAND[1], SAND[2]),
        "basalt": (BASALT[0], BASALT[2], ORANGE[0]),
    }[name]
    dark, light, pale = tones
    row = Image.new("RGBA", (COLUMNS * T, T), CLEAR)
    rng = random.Random(name)
    for kind in range(DETAILS):
        piece = blank()
        if kind in (0, 1):
            cx, cy = rng.uniform(10, 22), rng.uniform(10, 22)
            for _ in range(3):
                ox, oy = cx + rng.uniform(-4, 4), cy + rng.uniform(-3, 3)
                rx, ry = rng.uniform(4, 7), rng.uniform(2.5, 4)
                for y in range(3, T - 3):
                    for x in range(3, T - 3):
                        if ((x + 0.5 - ox) / rx) ** 2 + ((y + 0.5 - oy) / ry) ** 2 <= 1.0 and \
                                rng.random() < 0.45:
                            piece.putpixel((x, y), dark if kind == 0 else light)
        else:
            for _ in range(rng.randint(2, 4)):
                x, y = rng.randint(5, 26), rng.randint(7, 26)
                if name in ("grass", "jungle"):
                    for b in range(3):
                        for k in range(rng.randint(2, 4)):
                            put(piece, x + b * 2 - 2, y - k, dark if k < 2 else light)
                    if kind == 5 and name == "grass":
                        put(piece, x + 3, y - 1, rng.choice((YELLOW[0], SAND[4])))
                elif name in ("sand", "white") and kind in (3, 4):
                    for k in range(rng.randint(5, 8)):
                        put(piece, x + k, y + (1 if 2 <= k <= 4 else 0), dark)
                elif kind == 2 or name == "dirt":
                    put(piece, x, y, pale)
                    put(piece, x + 1, y, pale)
                    put(piece, x, y + 1, dark)
                    put(piece, x + 1, y + 1, dark)
                else:
                    cx, cy = x, y
                    for _k in range(rng.randint(4, 7)):
                        put(piece, cx, cy, dark)
                        cx += rng.choice((1, 1, 0))
                        cy += rng.choice((-1, 0, 1))
                    if name == "basalt" and rng.random() < 0.5:
                        put(piece, x + 1, y, pale)
        row.paste(piece, (kind * T, 0))
    return row


def edge_sheet(bordered, wall_order, detailed):
    rows = len(bordered) * 4 + 2 + len(detailed)
    out = Image.new("RGBA", (COLUMNS * T, rows * T), CLEAR)
    for i, name in enumerate(bordered):
        for k, row in enumerate(ground_rows(name)):
            out.paste(row, (0, (i * 4 + k) * T))
    walls = len(bordered) * 4 * T
    for col, name in enumerate(wall_order):
        out.paste(wall_face(name), (col * T, walls))
    for col, piece in enumerate(edge_lines(), start=LIT_COLUMN):
        out.paste(piece, (col * T, walls))
    for flags in range(1, 8):
        out.paste(wall_shadow(flags), (flags * T, walls + T))
    for i, name in enumerate(detailed):
        out.paste(detail_row(name), (0, walls + (2 + i) * T))
    return out

