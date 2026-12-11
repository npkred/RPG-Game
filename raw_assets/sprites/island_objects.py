"""The things that stand on the ground of the Starfall Isles: bushes, rocks,
shells, coral, barrels, pillars and the like (see make_island_tiles.py).

Each function draws the thing alone on a clear 32 x 32 square; the sheet
puts it on every ground it can stand on, with a shadow under it. OBJECTS at
the end lists them with those grounds, their collision and what they do.
"""

import math
import random

from island_art import (BASALT, CORAL, GRASS, GREY, INK, JUNGLE, ORANGE, RED, SAND, SEA,
                        SHALLOW, T, WOOD, YELLOW, blank, lit_ellipse, outline, put)


def bush(berries=False):
    img = blank()
    for cx, cy, rx, ry in ((11, 17, 7, 6), (21, 17, 7, 6), (16, 11, 8, 6), (16, 20, 10, 6)):
        lit_ellipse(img, cx, cy, rx, ry, [GRASS[1], GRASS[2], GRASS[3]])
    rng = random.Random(7)
    for _ in range(9):
        x, y = rng.randint(8, 23), rng.randint(7, 20)
        if img.getpixel((x, y))[3]:
            put(img, x, y, GRASS[4])
            put(img, x + 1, y + 1, GRASS[1])
    if berries:
        for x, y in ((12, 14), (19, 11), (22, 18), (15, 20)):
            put(img, x, y, RED[2])
            put(img, x + 1, y, RED[3])
    outline(img, GRASS[0])
    return img


def tall_grass():
    img = blank()
    rng = random.Random(11)
    for i in range(9):
        x = 5 + i * 2 + rng.randint(-1, 1)
        h = rng.randint(8, 15)
        lean = rng.choice((-1, 1))
        for k in range(h):
            c = GRASS[1] if k < h // 3 else (GRASS[2] if k < h * 2 // 3 else GRASS[3])
            if k == h - 1:
                c = GRASS[4]
            put(img, x + (lean * (k * k) // (h * 3)), 26 - k, c)
            if k < 3:
                put(img, x + 1, 26 - k, GRASS[0])
    return img


def flowers(cool=False):
    img = blank()
    rng = random.Random(13 + cool)
    colours = ([GREY[4], CORAL[2], PURPLE_LIGHT] if cool else [RED[2], YELLOW[0], ORANGE[1]])
    for i, (x, y) in enumerate(((8, 10), (20, 8), (14, 18), (24, 20), (7, 23))):
        x += rng.randint(-1, 1)
        for k in range(1, 4):
            put(img, x, y + k, GRASS[1])
        c = colours[i % 3]
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            put(img, x + dx, y + dy, c)
        put(img, x, y, YELLOW[0] if c != YELLOW[0] else ORANGE[0])
        put(img, x + 1, y + 2, GRASS[2])
    return img


PURPLE_LIGHT = (208, 168, 242, 255)


def rock(dark=False):
    """A boulder: two lumps of stone with flat, lit tops, a crack and a chip."""
    img = blank()
    if dark:
        ramp = [INK[0], BASALT[0], BASALT[1], BASALT[1], BASALT[2]]
    else:
        ramp = [GREY[0], GREY[1], GREY[1], GREY[2], GREY[3]]
    lit_ellipse(img, 17, 19, 11, 7.5, ramp, bias=-0.2)
    lit_ellipse(img, 12, 16, 7, 6, ramp, bias=-0.05)
    rng = random.Random(23 + dark)
    for _ in range(14):
        x, y = rng.randint(7, 26), rng.randint(11, 25)
        if img.getpixel((x, y))[3] and img.getpixel((x, y)) == ramp[2]:
            put(img, x, y, ramp[1])
    # A crack and a chip.
    for k in range(5):
        put(img, 20 + k // 2, 13 + k, ramp[0])
    put(img, 8, 15, ramp[4])
    put(img, 9, 14, ramp[4])
    outline(img, INK[2] if not dark else INK[0])
    return img


def shells():
    img = blank()
    # A scallop shell.
    for y in range(6):
        for x in range(-y, y + 1):
            c = CORAL[2] if (x + 10) % 2 else SAND[4]
            put(img, 10 + x, 8 + y, c)
    put(img, 10, 14, CORAL[1])
    put(img, 9, 14, CORAL[1])
    put(img, 11, 14, CORAL[1])
    # A spiral shell.
    lit_ellipse(img, 22, 21, 4, 3, [SAND[1], SAND[2], SAND[3]])
    put(img, 22, 21, SAND[0])
    put(img, 23, 20, SAND[0])
    put(img, 25, 22, SAND[4])
    # Small bits.
    for x, y in ((6, 24), (16, 26), (26, 9)):
        put(img, x, y, GREY[3])
        put(img, x + 1, y, CORAL[2])
    outline(img, SAND[0])
    return img


def starfish():
    img = blank()
    cx, cy = 16, 17
    for a in range(5):
        ang = -math.pi / 2 + a * 2 * math.pi / 5
        for r in range(9):
            w = 2 if r < 5 else 1
            x = cx + math.cos(ang) * r
            y = cy + math.sin(ang) * r
            for dx in range(-w + 1, w):
                put(img, int(round(x + dx * -math.sin(ang))), int(round(y + dx * math.cos(ang))),
                    ORANGE[1] if r % 3 else ORANGE[2])
    put(img, cx, cy, YELLOW[0])
    outline(img, ORANGE[0])
    return img


def driftwood():
    img = blank()
    for x in range(4, 29):
        bend = int(round(math.sin(x / 5.0) * 1.5))
        for y in range(14 + bend, 21 + bend):
            k = y - (14 + bend)
            c = SAND[3] if k == 1 else (WOOD[3] if k < 4 else WOOD[2])
            if k == 6:
                c = WOOD[1]
            put(img, x, y, c)
    for x, y in ((10, 16), (20, 17)):
        put(img, x, y, WOOD[1])
        put(img, x + 1, y, WOOD[1])
        put(img, x, y + 1, WOOD[2])
    # A broken branch.
    for k in range(5):
        put(img, 22 + k, 13 - k, WOOD[2])
        put(img, 22 + k, 14 - k, WOOD[1])
    outline(img, WOOD[0])
    return img


def dune_grass():
    img = blank()
    rng = random.Random(17)
    for i in range(7):
        x = 8 + i * 2 + rng.randint(-1, 1)
        h = rng.randint(7, 12)
        lean = (i - 3) / 3.0
        for k in range(h):
            c = SAND[1] if k < 2 else (GRASS[3] if k < h - 3 else GRASS[4])
            put(img, int(round(x + lean * k * 0.6)), 25 - k, c)
    return img


def fan_palm():
    img = blank()
    cx, cy = 16, 18
    for a in range(9):
        ang = math.pi + a * math.pi / 8
        for r in range(4, 13):
            x = cx + math.cos(ang) * r
            y = cy + math.sin(ang) * r * 0.8
            c = GRASS[2] if r < 9 else GRASS[3]
            put(img, int(round(x)), int(round(y)), c)
            put(img, int(round(x)), int(round(y)) + 1, GRASS[1])
    lit_ellipse(img, cx, cy + 3, 4, 3, [WOOD[1], WOOD[2], WOOD[3]])
    outline(img, GRASS[0])
    return img


def coral(warm=False):
    img = blank()
    ramp = [ORANGE[0], ORANGE[1], ORANGE[2]] if warm else [CORAL[0], CORAL[1], CORAL[2]]
    rng = random.Random(19 + warm)

    def branch(x, y, ang, length, depth):
        for k in range(length):
            x += math.cos(ang)
            y += math.sin(ang)
            put(img, int(round(x)), int(round(y)), ramp[1])
            put(img, int(round(x)) + 1, int(round(y)), ramp[0])
        put(img, int(round(x)), int(round(y)), ramp[2])
        if depth:
            branch(x, y, ang - 0.6 + rng.uniform(-0.2, 0.2), length - 2, depth - 1)
            branch(x, y, ang + 0.6 + rng.uniform(-0.2, 0.2), length - 2, depth - 1)

    branch(16, 26, -math.pi / 2, 6, 2)
    branch(12, 26, -math.pi / 2 - 0.5, 4, 1)
    branch(20, 26, -math.pi / 2 + 0.5, 4, 1)
    outline(img, ramp[0] if not warm else RED[1])
    return img


def seaweed():
    img = blank()
    for i, x0 in enumerate((10, 15, 21)):
        for k in range(14 + i * 2):
            x = x0 + int(round(math.sin(k / 2.5 + i) * 1.6))
            put(img, x, 27 - k, JUNGLE[2] if k % 4 else GRASS[2])
            put(img, x + 1, 27 - k, JUNGLE[1])
    return img


def lily():
    img = blank()
    lit_ellipse(img, 14, 17, 8, 6, [GRASS[1], GRASS[2], GRASS[3]])
    for k in range(7):
        put(img, 14 + k, 17 - k // 2, (0, 0, 0, 0))
    outline(img, GRASS[0])
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, -1), (0, 1)):
        put(img, 22 + dx, 22 + dy, CORAL[2] if dx or dy else YELLOW[0])
    return img


def sea_rock():
    img = rock()
    # Foam round its foot.
    foam = blank()
    for x in range(T):
        for y in range(T):
            d = ((x + 0.5 - 16) / 13) ** 2 + ((y + 0.5 - 20) / 8) ** 2
            if 0.75 < d <= 1.0 and (x + y) % 3:
                foam.putpixel((x, y), SEA[5])
    foam.alpha_composite(img)
    return foam


def reeds():
    img = blank()
    for i, x in enumerate((9, 13, 18, 22)):
        h = 13 + (i * 5) % 7
        for k in range(h):
            put(img, x, 27 - k, GRASS[1] if k < h - 5 else GRASS[2])
        for k in range(h - 5, h - 1):
            put(img, x, 27 - k, WOOD[1])
            put(img, x + 1, 27 - k, WOOD[2])
        put(img, x - 1 + 2 * (i % 2), 22 - i, GRASS[3])
    return img


def stepping_stone():
    img = blank()
    lit_ellipse(img, 16, 17, 11, 8, [GREY[0], GREY[1], GREY[2], GREY[3]], bias=0.25)
    outline(img, INK[2])
    return img


def barrel():
    img = blank()
    for y in range(9, 28):
        for x in range(8, 25):
            nx = (x + 0.5 - 16) / 8.5
            if abs(nx) > 1:
                continue
            c = WOOD[3] if nx < -0.2 else (WOOD[2] if nx < 0.5 else WOOD[1])
            if y in (13, 23):
                c = GREY[1] if nx < 0.3 else GREY[0]
            if (x - 8) % 4 == 3 and y not in (13, 23):
                c = WOOD[1] if c != WOOD[1] else WOOD[0]
            img.putpixel((x, y), c)
    lit_ellipse(img, 16, 9, 8, 3, [WOOD[2], WOOD[3], SAND[1]])
    for x in range(10, 23):
        put(img, x, 9, WOOD[1])
    outline(img, WOOD[0])
    return img


def crate():
    img = blank()
    for y in range(6, 28):
        for x in range(6, 27):
            top = y < 12
            c = WOOD[3] if top else WOOD[2]
            if x in (6, 26) or y in (6, 12, 27):
                c = WOOD[1]
            elif not top and (y - 12) % 5 == 0:
                c = WOOD[1]
            elif not top and abs((x - 6) - (y - 12) * 20 / 15) < 1.2:
                c = WOOD[3]
            if top and x % 5 == 0:
                c = WOOD[2]
            img.putpixel((x, y), c)
    outline(img, WOOD[0])
    return img


def fence(vertical):
    img = blank()
    if vertical:
        for y in range(T):
            for x in range(13, 19):
                c = WOOD[3] if x < 15 else (WOOD[2] if x < 17 else WOOD[1])
                if y in (8, 9, 20, 21):
                    c = WOOD[1]
                img.putpixel((x, y), c)
    else:
        for x in range(T):
            for y, c in ((12, WOOD[3]), (13, WOOD[2]), (14, WOOD[1]), (20, WOOD[3]), (21, WOOD[2]),
                         (22, WOOD[1])):
                img.putpixel((x, y), c)
        for x0 in (4, 20):
            for y in range(7, 27):
                for x in range(x0, x0 + 5):
                    c = WOOD[3] if x == x0 else (WOOD[2] if x < x0 + 4 else WOOD[1])
                    if y == 7:
                        c = SAND[2]
                    img.putpixel((x, y), c)
    outline(img, WOOD[0])
    return img


def mushrooms():
    img = blank()
    for cx, cy, r in ((11, 17, 5), (21, 21, 4), (17, 11, 3)):
        for y in range(cy, cy + r + 2):
            for x in range(cx - 1, cx + 2):
                put(img, x, y, SAND[3] if x < cx + 1 else SAND[2])
        lit_ellipse(img, cx, cy, r + 1, r * 0.7, [RED[1], RED[2], RED[3]])
        put(img, cx - 1, cy - 1, GREY[4])
        put(img, cx + 2, cy, GREY[4])
    outline(img, RED[0])
    return img


def fern():
    img = blank()
    for a in range(7):
        ang = math.pi + 0.2 + a * (math.pi - 0.4) / 6
        for r in range(2, 13):
            x = 16 + math.cos(ang) * r
            y = 24 + math.sin(ang) * r * 1.1
            put(img, int(round(x)), int(round(y)), JUNGLE[2] if r < 9 else GRASS[2])
            if r % 2 and r > 3:
                put(img, int(round(x + math.sin(ang))), int(round(y - math.cos(ang))), GRASS[2])
    outline(img, JUNGLE[0])
    return img


def stone_head():
    img = blank()
    ramp = [GREY[0], GREY[1], GREY[2], GREY[3]]
    for y in range(4, 29):
        for x in range(7, 26):
            nx = (x + 0.5 - 16.5) / 9.5
            if abs(nx) > 1 or (y < 8 and abs(nx) > 0.8):
                continue
            k = 2 if nx < -0.3 else (1 if nx < 0.5 else 0)
            img.putpixel((x, y), ramp[k + (1 if y < 7 else 0)])
    # Brow, eyes, nose and mouth carved in.
    for x in range(9, 24):
        put(img, x, 11, GREY[0])
    for ex in (11, 19):
        for dx in range(3):
            put(img, ex + dx, 13, INK[2])
            put(img, ex + dx, 14, GREY[0])
    for y in range(13, 20):
        put(img, 16, y, GREY[0] if y < 19 else INK[2])
        put(img, 15, y, GREY[3])
    for x in range(12, 22):
        put(img, x, 23, INK[2])
    for x, y in ((8, 6), (9, 5), (23, 26), (24, 25), (10, 27)):
        put(img, x, y, JUNGLE[2])
    outline(img, INK[1])
    return img


def vent():
    img = blank()
    for k in range(-6, 7):
        y = 18 + int(round(math.sin(k / 2.0)))
        put(img, 16 + k, y, YELLOW[0] if abs(k) < 3 else ORANGE[1])
        put(img, 16 + k, y + 1, ORANGE[0])
        put(img, 16 + k, y - 1, RED[1] if abs(k) < 5 else BASALT[0])
    lit_ellipse(img, 16, 18, 3, 2, [ORANGE[2], YELLOW[0], YELLOW[1]])
    for x, y in ((14, 12), (17, 9), (15, 6)):
        put(img, x, y, GREY[1])
        put(img, x + 1, y, GREY[2])
    return img


def bones():
    img = blank()
    lit_ellipse(img, 12, 14, 5, 4, [GREY[1], GREY[2], GREY[3]], bias=0.3)
    for x, y in ((10, 14), (13, 14)):
        put(img, x, y, INK[1])
        put(img, x + 1, y, INK[1])
    put(img, 12, 16, INK[2])
    for k in range(10):
        put(img, 14 + k, 24 - k // 2, GREY[3])
        put(img, 14 + k, 25 - k // 2, GREY[1])
    for x, y in ((13, 23), (13, 25), (24, 19), (24, 21)):
        put(img, x, y, GREY[3])
    outline(img, INK[2])
    return img


def pillar(top_ramp, side_ramp):
    img = blank()
    for y in range(10, 30):
        for x in range(8, 25):
            nx = (x + 0.5 - 16.5) / 8.5
            if abs(nx) > 1:
                continue
            k = 3 if nx < -0.5 else (2 if nx < 0.1 else (1 if nx < 0.6 else 0))
            c = side_ramp[k]
            if y in (12, 27):
                c = side_ramp[max(0, k - 1)]
            if (x - 8) % 4 == 0 and 13 < y < 27:
                c = side_ramp[max(0, k - 1)]
            img.putpixel((x, y), c)
    lit_ellipse(img, 16.5, 9, 8.5, 4, top_ramp)
    outline(img, INK[1])
    return img


def spikes():
    img = blank()
    for j in range(3):
        for i in range(3):
            x0, y0 = 6 + i * 8, 8 + j * 8
            for k in range(5):
                for w in range(-((5 - k) // 2), (5 - k) // 2 + 1):
                    put(img, x0 + w, y0 + 4 - k, GREY[3] if w < 0 else GREY[1])
            put(img, x0, y0 - 1, GREY[4])
            for w in range(-2, 3):
                put(img, x0 + w, y0 + 5, INK[1])
    return img


def bollard():
    img = blank()
    for y in range(12, 26):
        for x in range(11, 22):
            c = WOOD[3] if x < 14 else (WOOD[2] if x < 19 else WOOD[1])
            img.putpixel((x, y), c)
    lit_ellipse(img, 16, 12, 5.5, 2.5, [WOOD[2], WOOD[3], SAND[2]])
    for x in range(10, 23):
        put(img, x, 18, SAND[2] if x < 17 else SAND[1])
        put(img, x, 19, SAND[1])
    outline(img, WOOD[0])
    return img


def rope():
    img = blank()
    for r, c in ((8, SAND[2]), (6, SAND[1]), (4, SAND[2]), (2, SAND[1])):
        for a in range(64):
            ang = a / 64 * 2 * math.pi
            put(img, int(round(16 + math.cos(ang) * r)), int(round(17 + math.sin(ang) * r * 0.7)),
                c)
    for k in range(6):
        put(img, 24 + k, 18 + k // 2, SAND[2])
    outline(img, SAND[0])
    return img


def tide_pool():
    img = blank()
    for y in range(T):
        for x in range(T):
            d = ((x + 0.5 - 16) / 12) ** 2 + ((y + 0.5 - 17) / 9) ** 2
            if d <= 1.0:
                if d > 0.62:
                    c = GREY[2] if (x - 16) + (y - 17) < 0 else GREY[1]
                else:
                    c = SHALLOW[0] if d > 0.3 else SEA[3]
                img.putpixel((x, y), c)
    put(img, 13, 15, SEA[5])
    put(img, 14, 15, SEA[4])
    put(img, 18, 19, CORAL[1])
    put(img, 19, 19, CORAL[2])
    outline(img, INK[2])
    return img


def ember_rock():
    img = rock(dark=True)
    for x, y in ((12, 18), (13, 19), (19, 21), (20, 21)):
        put(img, x, y, ORANGE[0])
    put(img, 13, 18, ORANGE[1])
    return img


# The things and where they go: name, drawing, the grounds and floors it
# stands on, its collision (left, top, right, bottom, from the tile's
# middle; None for none), whether the sword cuts it, whether it hurts to
# stand on, and the oval shadow under it (middle x, middle y, half width,
# half height; None for none). A thing standing in water is waded through,
# like the water round it (all but the stepping stone).
OBJECTS = [
    ("bush", bush, ["grass", "jungle", "sand", "white"], (-12, -8, 12, 10), True, False, (17, 23, 11, 4)),
    ("berry_bush", lambda: bush(True), ["grass", "jungle"], (-12, -8, 12, 10), True, False,
     (17, 23, 11, 4)),
    ("tall_grass", tall_grass, ["grass", "jungle"], None, True, False, None),
    ("flowers", flowers, ["grass", "jungle"], None, False, False, None),
    ("blue_flowers", lambda: flowers(True), ["grass", "jungle"], None, False, False, None),
    ("rock", rock, ["grass", "sand", "white", "dirt", "jungle", "path"], (-11, -6, 11, 9), False,
     False, (18, 25, 12, 4)),
    ("dark_rock", lambda: rock(True), ["basalt"], (-11, -6, 11, 9), False, False, (18, 25, 12, 4)),
    ("ember_rock", ember_rock, ["basalt"], (-11, -6, 11, 9), False, False, (18, 25, 12, 4)),
    ("shells", shells, ["sand", "white"], None, False, False, None),
    ("starfish", starfish, ["sand", "white"], None, False, False, None),
    ("driftwood", driftwood, ["sand", "white"], (-12, -3, 12, 6), False, False, (17, 22, 13, 3)),
    ("dune_grass", dune_grass, ["sand", "white"], None, True, False, None),
    ("fan_palm", fan_palm, ["sand", "grass", "jungle"], (-6, -2, 6, 6), True, False,
     (17, 23, 10, 4)),
    ("coral", coral, ["water"], (-9, -6, 9, 10), False, False, None),
    ("warm_coral", lambda: coral(True), ["water"], (-9, -6, 9, 10), False, False, None),
    ("seaweed", seaweed, ["water"], None, False, False, None),
    ("lily", lily, ["water"], None, False, False, None),
    ("sea_rock", sea_rock, ["water", "deep"], (-11, -6, 11, 9), False, False, None),
    ("reeds", reeds, ["water"], None, True, False, None),
    ("stepping_stone", stepping_stone, ["water"], None, False, False, None),
    ("barrel", barrel, ["path", "dirt", "sand", "planks", "fort_floor"], (-8, -6, 8, 11), False,
     False, (18, 27, 10, 3)),
    ("crate", crate, ["path", "dirt", "sand", "planks", "fort_floor"], (-10, -9, 10, 11), False,
     False, (19, 28, 11, 3)),
    ("fence", lambda: fence(False), ["grass", "sand", "dirt"], (-16, -4, 16, 6), False, False,
     (16, 25, 16, 2)),
    ("fence_post", lambda: fence(True), ["grass", "sand", "dirt"], (-3, -16, 3, 16), False, False,
     None),
    ("mushrooms", mushrooms, ["jungle"], None, False, False, None),
    ("fern", fern, ["jungle", "grass"], None, True, False, None),
    ("stone_head", stone_head, ["jungle", "grass"], (-9, -10, 9, 12), False, False,
     (19, 29, 11, 3)),
    ("vent", vent, ["basalt"], None, False, True, None),
    ("bones", bones, ["sand", "basalt"], None, False, False, None),
    ("jungle_pillar", lambda: pillar([GREY[1], GREY[2], GREY[3]], [GREY[0], GREY[1], GREY[2],
                                                                    GREY[3]]),
     ["jungle_floor"], (-8, -4, 8, 13), False, False, (19, 30, 10, 2)),
    ("tide_pillar", lambda: pillar([SEA[3], SEA[4], SEA[5]], [SEA[1], SEA[2], SEA[3], SEA[4]]),
     ["tide_floor"], (-8, -4, 8, 13), False, False, (19, 30, 10, 2)),
    ("ember_pillar", lambda: pillar([BASALT[1], BASALT[2], RED[2]], [INK[0], BASALT[0], BASALT[1],
                                                                     BASALT[2]]),
     ["ember_floor"], (-8, -4, 8, 13), False, False, (19, 30, 10, 2)),
    ("fort_pillar", lambda: pillar([WOOD[2], WOOD[3], SAND[2]], [WOOD[0], WOOD[1], WOOD[2],
                                                                 WOOD[3]]),
     ["fort_floor"], (-8, -4, 8, 13), False, False, (19, 30, 10, 2)),
    ("spikes", spikes, ["jungle_floor", "tide_floor", "ember_floor", "fort_floor"], None, False,
     True, None),
    ("bollard", bollard, ["planks"], (-6, -5, 6, 10), False, False, (18, 26, 7, 2)),
    ("rope", rope, ["planks"], None, False, False, None),
    ("tide_pool", tide_pool, ["sand", "white"], (-11, -6, 11, 8), False, False, None),
]
