"""Draws the edge sheet that makes the outdoor tiles look less blocky and more
three-dimensional: wavy borders where one kind of ground runs onto another,
the front faces of stone walls, and the shadows they cast.

Run from the project folder:  python3 raw_assets/sprites/make_terrain_edges_art.py
Needs Pillow. Reads assets/tilesets/overworld/overworld_top.png (the ground
textures and walls are taken from it, so the borders match the tiles) and
writes assets/tilesets/overworld/overworld_edges.png (and the object shadows
into overworld_top.png, see the end of this note). The game lays these
pieces over a room when it loads (src/world/tile_shading.gd), so the order of
the pieces below must stay as tile_shading.gd expects it.

The sheet is a grid of 32 x 32 pieces, 12 across:

  For each ground, in the order of GROUNDS below, four rows:
    row 1  the border along one side of a tile, 3 shapes per side:
           north 1-3, east 4-6, south 7-9, west 10-12 (the ground lies on
           that side of the tile the piece is drawn on)
    row 2  the shadow under each of those borders
    row 3  outer corners (the ground touches only that corner): north-east,
           south-east, south-west, north-west; then inner corners (the
           ground lies on both sides of that corner), in the same order
    row 4  the shadow under each corner
  Then two rows for walls:
    row 1  the front face of the mossy wall, the grey wall and the alien
           wall; an empty square; the lit top edge, the lit left edge and
           the dark right edge of any wall
    row 2  the shadow a wall casts on the ground south-east of it: piece n
           is for a tile with a wall to the north (n has 1), to the west
           (n has 2) and to the north-west (n has 4); piece 0 is empty
  Then one row of small details for each ground in DETAILED (6 each), laid
  here and there over its plain tiles so that a wide field does not look
  like the same square over and over: darker and lighter patches, tufts of
  grass, pebbles, ripples in the sand, cracks and glowing veins.

Light comes from the top left: a border's edge that faces down or right gets
a dark line and a small shadow, an edge that faces up or left a light line.

It also gives the things standing on the ground in overworld_top.png
(bushes, rocks, stumps, fences, crates, the well, haystacks and the alien
crystals, pods and machines: OBJECTS below) a soft shadow down and to the
right, drawn into that sheet. Running it again changes nothing more.
"""

import math
import random
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
T = 32
COLUMNS = 12
CLEAR = (0, 0, 0, 0)
# Each ground that can run onto another, and its plain tile in the sheet
# (column, row). The game draws a higher ground over a lower one; the order
# of heights is in tile_shading.gd. Lava is left out: nothing is drawn over
# it, so the hero sees all of the square that hurts.
GROUNDS = [
    ("water", (5, 0)),
    ("sand", (6, 6)),
    ("dirt", (0, 4)),
    ("path", (2, 0)),
    ("blue", (7, 0)),
    ("pink", (6, 0)),
    ("grass", (0, 0)),
]
# The walls that get a front face (their colours are taken from the tile),
# and a number that picks the pattern of the stones.
WALL_FACES = [((3, 0), 31), ((4, 0), 47), ((8, 0), 83)]
# The grounds that get small details, and their plain tile.
DETAILED = [("grass", (0, 0)), ("dirt", (0, 4)), ("sand", (6, 6)), ("pink", (6, 0)),
            ("blue", (7, 0))]
DETAILS = 6
# The things standing on the ground that get a shadow: their tile, the
# plain ground tile behind them, and the shape of the shadow (an oval under
# it, a strip under a fence's rails, a strip right of a fence running up and
# down).
GRASS, PINK, BLUE = (0, 0), (6, 0), (7, 0)
OBJECTS = [
    ((2, 4), GRASS, "oval"),
    ((3, 4), GRASS, "oval"),
    ((4, 4), GRASS, "oval"),
    ((5, 4), GRASS, "rails"),
    ((6, 4), GRASS, "post"),
    ((7, 4), GRASS, "oval"),
    ((5, 5), GRASS, "oval"),
    ((8, 7), GRASS, "oval"),
    ((9, 7), GRASS, "oval"),
    ((8, 5), PINK, "oval"),
    ((6, 8), PINK, "oval"),
    ((9, 5), BLUE, "oval"),
    ((7, 8), BLUE, "oval"),
    ((8, 8), BLUE, "oval"),
]
# How deep a border reaches into the tile at its ends, where it meets the
# border of the next tile, and how round its corners are.
END_DEPTH = 5
SHADOW = (18, 14, 40)
SHADOW_ALPHAS = (84, 40)
FACE_HEIGHT = 13
WALL_SHADOW_OFFSET = (5, 8)
WALL_SHADOW_ALPHAS = (78, 40)


def tile(sheet, cell):
    c, r = cell
    return sheet.crop((c * T, r * T, c * T + T, r * T + T))


def luminance(color):
    return 0.3 * color[0] + 0.59 * color[1] + 0.11 * color[2]


def rim_colors(texture):
    """A darker and a lighter colour than most of the ground, for its edges."""
    pixels = sorted((p for p in texture.get_flattened_data() if p[3]), key=luminance)
    dark = pixels[len(pixels) // 12]
    light = pixels[len(pixels) * 11 // 12]
    dark = tuple(int(v * 0.72) for v in dark[:3]) + (255,)
    light = tuple(int(v + (255 - v) * 0.35) for v in light[:3]) + (255,)
    return dark, light


def depth(shape, i):
    """How far the border of the given shape reaches in, at step i (0-31)
    along its side. Flat at both ends so that the borders of tiles side by
    side meet, gently wavy in the middle."""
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
        d = depth(shape, i)
        for k in range(d):
            if side == "n":
                mask.add((i, k))
            elif side == "s":
                mask.add((i, T - 1 - k))
            elif side == "w":
                mask.add((k, i))
            else:
                mask.add((T - 1 - k, i))
    return mask


def _full_straight(side):
    out = set()
    for i in range(T):
        for k in range(END_DEPTH):
            out.add({"n": (i, k), "s": (i, T - 1 - k), "w": (k, i), "e": (T - 1 - k, i)}[side])
    return out


CORNERS = {"ne": (T, 0), "se": (T, T), "sw": (0, T), "nw": (0, 0)}
CORNER_SIDES = {"ne": ("n", "e"), "se": ("s", "e"), "sw": ("s", "w"), "nw": ("n", "w")}


def outer_corner_mask(corner):
    cx, cy = CORNERS[corner]
    r = END_DEPTH + 0.2
    return {
        (x, y) for x in range(T) for y in range(T)
        if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r
    }


def inner_corner_mask(corner):
    """Fills the square notch where two borders meet, rounding it."""
    cx, cy = CORNERS[corner]
    r = float(END_DEPTH)
    # The middle of the rounding: END_DEPTH + r in from the corner on both axes.
    sx = -1 if cx else 1
    sy = -1 if cy else 1
    ox = cx + sx * (END_DEPTH + r)
    oy = cy + sy * (END_DEPTH + r)
    mask = set()
    for y in range(T):
        for x in range(T):
            px, py = x + 0.5, y + 0.5
            in_square = (px - ox) * sx <= 0 and (py - oy) * sy <= 0
            if in_square and (px - ox) ** 2 + (py - oy) ** 2 > r * r:
                mask.add((x, y))
    return mask


def inside(p, mask, around):
    x, y = p
    if not (0 <= x < T and 0 <= y < T):
        return True
    return p in mask or p in around


def paint(mask, around, texture, dark, light):
    """The piece and its shadow: the ground's texture inside the mask, a dark
    line on edges facing down or right, a light line on edges facing up or
    left, and a shadow just below and right of the dark edges."""
    piece = Image.new("RGBA", (T, T), CLEAR)
    shadow = Image.new("RGBA", (T, T), CLEAR)
    for (x, y) in mask:
        down = not inside((x, y + 1), mask, around)
        right = not inside((x + 1, y), mask, around)
        up = not inside((x, y - 1), mask, around)
        left = not inside((x - 1, y), mask, around)
        if down or right:
            color = dark
        elif up or left:
            color = light
        else:
            color = texture.getpixel((x, y))
        piece.putpixel((x, y), color)
        for step, alpha in enumerate(SHADOW_ALPHAS, start=1):
            for dx, dy, edge in ((0, step, down), (step, 0, right)):
                q = (x + dx, y + dy)
                if edge and not inside(q, mask, around) and shadow.getpixel(q)[3] < alpha:
                    shadow.putpixel(q, SHADOW + (alpha,))
    return piece, shadow


def ground_rows(sheet, cell):
    texture = tile(sheet, cell)
    dark, light = rim_colors(texture)
    rows = [Image.new("RGBA", (COLUMNS * T, T), CLEAR) for _ in range(4)]
    col = 0
    for side in ("n", "e", "s", "w"):
        for shape in range(3):
            piece, shadow = paint(band_mask(side, shape), set(), texture, dark, light)
            rows[0].paste(piece, (col * T, 0))
            rows[1].paste(shadow, (col * T, 0))
            col += 1
    col = 0
    for kind in ("outer", "inner"):
        for corner in ("ne", "se", "sw", "nw"):
            if kind == "outer":
                mask, around = outer_corner_mask(corner), set()
            else:
                a, b = CORNER_SIDES[corner]
                around = _full_straight(a) | _full_straight(b)
                mask = inner_corner_mask(corner)
            piece, shadow = paint(mask, around, texture, dark, light)
            rows[2].paste(piece, (col * T, 0))
            rows[3].paste(shadow, (col * T, 0))
            col += 1
    return rows


def wall_face(sheet, cell, seed):
    """The front of a wall, seen from the side: two courses of stones in the
    wall's own colours (lit along their tops, dark along their bottoms, the
    joints staggered), a lit lip where the top of the wall ends, darker
    towards the ground, and a dark line where it meets the ground."""
    texture = tile(sheet, cell)
    every = [p[:3] for p in texture.get_flattened_data() if p[3]]
    accents = [p for p in every if p[1] > p[0] + 25 and p[1] > p[2] + 10]
    pixels = sorted((p for p in every if p not in accents), key=luminance)
    n = len(pixels)
    tones = [pixels[n * k // 10] for k in (2, 4, 5, 6, 8)]
    lip = pixels[n * 19 // 20]
    mortar = tuple(int(v * 0.45) for v in pixels[n // 20])
    rng = random.Random(seed)
    face = Image.new("RGBA", (T, T), CLEAR)
    top = T - FACE_HEIGHT
    # Rows of the face: the lip, course one (6 rows), a mortar line, course
    # two (4 rows), the line on the ground.
    courses = [(1, 7), (8, 12)]
    for x in range(T):
        face.putpixel((x, top), lip + (255,))
        face.putpixel((x, top + 7), mortar + (255,))
        face.putpixel((x, T - 1), tuple(int(v * 0.6) for v in mortar) + (255,))
    for c, (a, b) in enumerate(courses):
        x = -rng.randint(0, 6) if c == 0 else -rng.randint(3, 9)
        while x < T:
            width = rng.randint(7, 11)
            base = tones[rng.randint(1, 3)]
            dim = 1.0 - 0.13 * c
            for k in range(a, b):
                for i in range(max(x, 0), min(x + width - 1, T)):
                    if k == a:
                        tone = tones[4]
                    elif k == b - 1:
                        tone = tones[0]
                    else:
                        tone = base
                    shade = dim * (1.0 - 0.025 * (k - a))
                    color = tuple(int(v * shade) for v in tone)
                    face.putpixel((i, top + k), color + (255,))
                if 0 <= x + width - 1 < T:
                    face.putpixel((x + width - 1, top + k), mortar + (255,))
            x += width
    # Moss creeping over the lip of a mossy wall.
    if accents:
        moss = sorted(accents, key=luminance)
        for x in range(T):
            if rng.random() < 0.45:
                face.putpixel((x, top), moss[len(moss) * 2 // 3] + (255,))
                if rng.random() < 0.5:
                    face.putpixel((x, top + 1), moss[len(moss) // 3] + (255,))
    return face


def edge_lines():
    lit_top = Image.new("RGBA", (T, T), CLEAR)
    lit_left = Image.new("RGBA", (T, T), CLEAR)
    dark_right = Image.new("RGBA", (T, T), CLEAR)
    for i in range(T):
        lit_top.putpixel((i, 0), (255, 255, 255, 76))
        lit_top.putpixel((i, 1), (255, 255, 255, 30))
        lit_left.putpixel((0, i), (255, 255, 255, 54))
        dark_right.putpixel((T - 1, i), SHADOW + (96,))
        dark_right.putpixel((T - 2, i), SHADOW + (40,))
    return lit_top, lit_left, dark_right


def wall_shadow(flags):
    """The shadow on a tile from walls to its north (1), west (2) and
    north-west (4), cast down and to the right."""
    piece = Image.new("RGBA", (T, T), CLEAR)
    ox, oy = WALL_SHADOW_OFFSET

    def shaded(x, y):
        sx, sy = x - ox, y - oy
        north = sy < 0 and sx >= 0
        west = sx < 0 and sy >= 0
        north_west = sx < 0 and sy < 0
        return (north and flags & 1) or (west and flags & 2) or (north_west and flags & 4)

    for y in range(T):
        for x in range(T):
            if shaded(x, y):
                soft = not shaded(x - 1, y) or not shaded(x, y - 1)
                piece.putpixel((x, y), SHADOW + (WALL_SHADOW_ALPHAS[1 if soft else 0],))
    # Where the shadow meets the tile's own edge it continues into the next
    # tile, so it is not soft there.
    for y in range(T):
        for x in range(T):
            if piece.getpixel((x, y))[3] and (x == 0 or y == 0):
                piece.putpixel((x, y), SHADOW + (WALL_SHADOW_ALPHAS[0],))
    return piece


def blob(rng, margin=3):
    """An irregular patch inside the tile: a few overlapping ovals."""
    cx = rng.uniform(10, 22)
    cy = rng.uniform(10, 22)
    cells = set()
    for _ in range(3):
        ox, oy = cx + rng.uniform(-4, 4), cy + rng.uniform(-3, 3)
        rx, ry = rng.uniform(4, 8), rng.uniform(3, 5)
        for y in range(margin, T - margin):
            for x in range(margin, T - margin):
                if ((x + 0.5 - ox) / rx) ** 2 + ((y + 0.5 - oy) / ry) ** 2 <= 1.0:
                    cells.add((x, y))
    return cells


def scaled(color, k):
    return tuple(max(0, min(255, int(v * k))) for v in color[:3]) + (255,)


def marks(kind, ground, rng, piece, tones):
    """Small marks typical of the ground: tufts, pebbles, ripples, cracks."""
    dark, light, pale = tones

    def put(x, y, color):
        if 2 <= x < T - 2 and 2 <= y < T - 2:
            piece.putpixel((x, y), color)

    count = rng.randint(2, 4)
    for _ in range(count):
        x, y = rng.randint(5, 26), rng.randint(6, 26)
        if ground == "grass":
            # A tuft: two or three blades.
            for b in range(rng.randint(2, 3)):
                bx = x + b * 2 - 2
                for k in range(rng.randint(2, 4)):
                    put(bx + (k // 2) * (1 if b else -1) * 0, y - k, dark if k < 2 else light)
        elif ground in ("dirt", "sand") and kind == 2:
            # A pebble.
            put(x, y, pale)
            put(x + 1, y, pale)
            put(x, y + 1, dark)
            put(x + 1, y + 1, dark)
        elif ground == "sand":
            # A ripple left by the wind.
            for k in range(rng.randint(5, 8)):
                put(x + k, y + (1 if 2 <= k <= 4 else 0), dark)
        elif ground == "blue":
            # A bit of glowing vein.
            for k in range(rng.randint(2, 4)):
                put(x + k, y + (k // 2), (90, 230, 255, 255) if k % 2 else (60, 170, 220, 255))
        else:
            # A crack.
            cx, cy = x, y
            for _k in range(rng.randint(4, 7)):
                put(cx, cy, dark)
                cx += rng.choice((1, 1, 0))
                cy += rng.choice((-1, 0, 1))
            if ground == "pink" and rng.random() < 0.5:
                put(x + 2, y - 2, (255, 160, 230, 255))
        if ground == "grass" and kind == 3 and rng.random() < 0.6:
            put(x + 3, y - 1, rng.choice(((255, 250, 220, 255), (255, 214, 90, 255))))


def detail_row(sheet, ground, cell):
    texture = tile(sheet, cell)
    pixels = sorted((p for p in texture.get_flattened_data() if p[3]), key=luminance)
    n = len(pixels)
    tones = (scaled(pixels[n // 8], 0.85), pixels[n * 7 // 8], scaled(pixels[n - 1], 1.08))
    row = Image.new("RGBA", (COLUMNS * T, T), CLEAR)
    rng = random.Random(ground)
    for kind in range(DETAILS):
        piece = Image.new("RGBA", (T, T), CLEAR)
        if kind in (0, 4):
            for (x, y) in blob(rng):
                piece.putpixel((x, y), scaled(texture.getpixel((x, y)), 0.9))
        if kind in (1, 5):
            for (x, y) in blob(rng):
                piece.putpixel((x, y), scaled(texture.getpixel((x, y)), 1.07))
        if kind >= 2:
            marks(kind, ground, rng, piece, tones)
        row.paste(piece, (kind * T, 0))
    return row


def shadowed(color, strength):
    """The ground colour in a shadow: darker and a little bluer."""
    r, g, b = color[:3]
    k = (0.68, 0.82)[strength]
    return (int(r * k), int(g * (k + 0.02)), int(b * min(1.0, k + 0.14)), 255)


def shade_object(sheet, cell, ground, kind):
    """Gives the thing on a tile a shadow on the ground below and right of
    it. The thing is every pixel that differs from the plain ground tile
    (and is not already shadow)."""
    thing = tile(sheet, cell)
    floor = tile(sheet, ground)
    plain = set()
    shades = {}
    for y in range(T):
        for x in range(T):
            g = floor.getpixel((x, y))
            p = thing.getpixel((x, y))
            if p == g or p in (shadowed(g, 0), shadowed(g, 1)):
                plain.add((x, y))
            shades[(x, y)] = g
    solid = [(x, y) for y in range(T) for x in range(T) if (x, y) not in plain]
    xs = [x for x, _ in solid]
    ys = [y for _, y in solid]
    left, right, bottom = min(xs), max(xs), max(ys)
    out = thing.copy()
    for (x, y) in plain:
        out.putpixel((x, y), shades[(x, y)])
    for y in range(T):
        for x in range(T):
            if (x, y) not in plain:
                continue
            if kind == "rails":
                # A fence running left and right: a strip under its rails.
                inside = bottom - 2 <= y <= bottom + 2
                soft = y == bottom + 2
            elif kind == "post":
                # A fence running up and down: a strip to its right.
                inside = left + 3 <= x <= right + 3
                soft = x == right + 3
            else:
                cx = (left + right) / 2.0 + 4.0
                cy = bottom + 0.5
                rx = (right - left) / 2.0 + 1.0
                ry = 4.0
                d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
                inside = d <= 1.0
                soft = d > 0.55
            if inside:
                out.putpixel((x, y), shadowed(shades[(x, y)], 1 if soft else 0))
    c, r = cell
    sheet.paste(out, (c * T, r * T))


def shade_objects(sheet):
    for cell, ground, kind in OBJECTS:
        shade_object(sheet, cell, ground, kind)


def main():
    path = ROOT + "assets/tilesets/overworld/overworld_top.png"
    sheet = Image.open(path).convert("RGBA")
    shade_objects(sheet)
    sheet.save(path)
    rows = len(GROUNDS) * 4 + 2 + len(DETAILED)
    out = Image.new("RGBA", (COLUMNS * T, rows * T), CLEAR)
    for i, (_, cell) in enumerate(GROUNDS):
        for k, row in enumerate(ground_rows(sheet, cell)):
            out.paste(row, (0, (i * 4 + k) * T))
    walls = len(GROUNDS) * 4 * T
    for col, (cell, seed) in enumerate(WALL_FACES):
        out.paste(wall_face(sheet, cell, seed), (col * T, walls))
    for col, piece in enumerate(edge_lines(), start=4):
        out.paste(piece, (col * T, walls))
    for flags in range(1, 8):
        out.paste(wall_shadow(flags), (flags * T, walls + T))
    for i, (ground, cell) in enumerate(DETAILED):
        out.paste(detail_row(sheet, ground, cell), (0, walls + (2 + i) * T))
    out.save(ROOT + "assets/tilesets/overworld/overworld_edges.png")
    print("Wrote assets/tilesets/overworld/overworld_edges.png")


if __name__ == "__main__":
    main()
