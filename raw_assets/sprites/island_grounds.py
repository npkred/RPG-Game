"""The ground, floor and wall tiles of the Starfall Isles (see
make_island_tiles.py, which lays them out in the tile sheet).

Each function draws one 32 x 32 tile; variant numbers give the same ground
with other details, so a wide field does not repeat. Every texture wraps
round its edges, so tiles side by side meet without a seam.
"""

import random

from island_art import (BASALT, CORAL, GRASS, GREY, INK, JUNGLE, ORANGE, RED, SAND, SEA,
                        SHALLOW, T, WOOD, YELLOW, blank, cells, layered, nearest_two, put)


def _ramp_pick(ramp, value, cuts):
    for i, c in enumerate(cuts):
        if value < c:
            return ramp[i]
    return ramp[len(cuts)]


def _base(seed, ramp, cuts, weights=((4, 0.6), (8, 0.3), (16, 0.1))):
    img = blank()
    noise = layered(seed, weights)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), _ramp_pick(ramp, noise(x, y), cuts))
    return img


# --- Grounds -------------------------------------------------------------------


def grass(v):
    rng = random.Random(100 + v)
    img = _base(100 + v, [GRASS[1], GRASS[2], GRASS[3]], (0.16, 0.8))
    # Blades of grass: dark at the root, lighter at the tip.
    for _ in range(9):
        x, y = rng.randrange(T), rng.randrange(T)
        lean = rng.choice((-1, 0, 1))
        dark = rng.random() < 0.4
        for k in range(rng.randint(2, 4)):
            c = (GRASS[1] if k < 2 else GRASS[2]) if dark else (GRASS[3] if k < 2 else GRASS[4])
            put(img, x + (lean if k >= 2 else 0), y - k, c, wrap=True)
    if v == 3:
        for (x, y) in [(rng.randrange(T), rng.randrange(T)) for _ in range(3)]:
            c = rng.choice((YELLOW[0], GREY[4], CORAL[2]))
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, -1), (0, 1)):
                put(img, x + dx, y + dy, c, wrap=True)
            put(img, x, y, YELLOW[0] if c != YELLOW[0] else ORANGE[1], wrap=True)
    return img


def jungle(v):
    rng = random.Random(200 + v)
    img = _base(200 + v, [JUNGLE[0], JUNGLE[1], JUNGLE[2]], (0.28, 0.7))
    # Fallen leaves and small plants on the dark floor.
    for _ in range(10):
        x, y = rng.randrange(T), rng.randrange(T)
        c = rng.choice((JUNGLE[2], GRASS[1], GRASS[2]))
        for dx in range(rng.randint(2, 3)):
            put(img, x + dx, y, c, wrap=True)
            put(img, x + dx + 1, y - 1, JUNGLE[2] if c != JUNGLE[2] else GRASS[2], wrap=True)
    if v >= 2:
        for _ in range(4):
            x, y = rng.randrange(T), rng.randrange(T)
            put(img, x, y, GRASS[3], wrap=True)
            put(img, x + 1, y + 1, JUNGLE[0], wrap=True)
    return img


def sand(v):
    rng = random.Random(300 + v)
    img = _base(300 + v, [SAND[1], SAND[2], SAND[3]], (0.18, 0.74))
    for _ in range(22):
        x, y = rng.randrange(T), rng.randrange(T)
        put(img, x, y, rng.choice((SAND[1], SAND[3], SAND[4])), wrap=True)
    if v in (1, 3):
        # Ripples left by the wind.
        for _ in range(3):
            x, y = rng.randrange(T), rng.randrange(T)
            for k in range(rng.randint(6, 9)):
                put(img, x + k, y + (1 if 2 <= k <= 5 else 0), SAND[1], wrap=True)
                put(img, x + k, y + (1 if 2 <= k <= 5 else 0) - 1, SAND[3], wrap=True)
    if v == 2:
        x, y = rng.randrange(4, 28), rng.randrange(4, 28)
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            put(img, x + dx, y + dy, CORAL[2])
        put(img, x, y + 1, CORAL[1])
    return img


def white(v):
    """The white sand of Coral Isle, with bits of pink shell."""
    rng = random.Random(400 + v)
    img = _base(400 + v, [SAND[3], SAND[4], SAND[4]], (0.32, 0.6))
    for _ in range(18):
        x, y = rng.randrange(T), rng.randrange(T)
        put(img, x, y, rng.choice((SAND[3], GREY[2], SAND[2])), wrap=True)
    for _ in range(2 + v % 2):
        x, y = rng.randrange(T), rng.randrange(T)
        put(img, x, y, CORAL[1], wrap=True)
        put(img, x + 1, y, CORAL[2], wrap=True)
    return img


def dirt(v):
    rng = random.Random(500 + v)
    img = _base(500 + v, [WOOD[2], WOOD[3], SAND[1]], (0.3, 0.75))
    for _ in range(6 + v):
        x, y = rng.randrange(T), rng.randrange(T)
        put(img, x, y, SAND[2], wrap=True)
        put(img, x + 1, y, SAND[1], wrap=True)
        put(img, x, y + 1, WOOD[1], wrap=True)
        put(img, x + 1, y + 1, WOOD[2], wrap=True)
    for _ in range(10):
        x, y = rng.randrange(T), rng.randrange(T)
        put(img, x, y, WOOD[2], wrap=True)
    return img


def path(v):
    """Warm cobbles of the town streets."""
    img = blank()
    pts = cells(600 + v, 9, jitter=0.9)
    rng = random.Random(600 + v)
    tones = [rng.choice((SAND[2], SAND[3], SAND[2], GREY[2])) for _ in pts]
    for y in range(T):
        for x in range(T):
            i, d1, d2 = nearest_two(x, y, pts)
            edge = d2 - d1
            if edge < 1.3:
                c = SAND[0]
            elif edge < 2.4:
                # Light on the stone's top-left side, dark on its bottom-right.
                px, py = pts[i]
                dx = (x + 0.5 - px + T / 2) % T - T / 2
                dy = (y + 0.5 - py + T / 2) % T - T / 2
                c = SAND[1] if dx + dy > 0 else SAND[4]
                if tones[i] == GREY[2]:
                    c = GREY[1] if dx + dy > 0 else GREY[3]
            else:
                c = tones[i]
            img.putpixel((x, y), c)
    for _ in range(4):
        x, y = rng.randrange(T), rng.randrange(T)
        if img.getpixel((x, y)) in (SAND[2], SAND[3]):
            img.putpixel((x, y), SAND[1])
    return img


def basalt(v):
    """The black rock of Ember Isle: cracked plates, warm glints in the
    cracks on some tiles."""
    img = blank()
    pts = cells(700 + v, 6, jitter=1.0)
    noise = layered(700 + v)
    rng = random.Random(700 + v)
    for y in range(T):
        for x in range(T):
            _, d1, d2 = nearest_two(x, y, pts)
            n = noise(x, y)
            if d2 - d1 < 1.0:
                c = ORANGE[0] if v == 3 and n > 0.55 else BASALT[0]
            else:
                c = BASALT[1] if n < 0.62 else BASALT[2]
            img.putpixel((x, y), c)
    for _ in range(10):
        x, y = rng.randrange(T), rng.randrange(T)
        if img.getpixel((x, y)) == BASALT[1]:
            img.putpixel((x, y), BASALT[2] if rng.random() < 0.5 else INK[1])
    return img


def water(v):
    """Clear, shallow water: the hero wades through it."""
    rng = random.Random(800 + v)
    img = _base(800 + v, [SHALLOW[0], SEA[3], SEA[3]], (0.38, 0.62))
    # Little waves: a light dash with a darker one under it.
    for _ in range(5):
        x, y = rng.randrange(T), rng.randrange(T)
        n = rng.randint(3, 6)
        for k in range(n):
            put(img, x + k, y, SHALLOW[1] if 0 < k < n - 1 else SEA[4], wrap=True)
            put(img, x + k + 1, y + 1, SHALLOW[0], wrap=True)
    for _ in range(2):
        put(img, rng.randrange(T), rng.randrange(T), SEA[5], wrap=True)
    return img


def deep(v):
    """Deep sea: too deep to wade."""
    rng = random.Random(900 + v)
    img = _base(900 + v, [SEA[0], SEA[1], SEA[1], SEA[2]], (0.22, 0.5, 0.8))
    for _ in range(4):
        x, y = rng.randrange(T), rng.randrange(T)
        n = rng.randint(4, 7)
        for k in range(n):
            put(img, x + k, y + (1 if k in (0, n - 1) else 0), SEA[2], wrap=True)
            put(img, x + k, y + 1 + (1 if k in (0, n - 1) else 0), SEA[1], wrap=True)
    put(img, rng.randrange(T), rng.randrange(T), SEA[4], wrap=True)
    return img


def lava(v):
    """Molten rock with dark crust floating on it."""
    img = blank()
    pts = cells(1000 + v, 5, jitter=1.0)
    noise = layered(1000 + v)
    for y in range(T):
        for x in range(T):
            i, d1, d2 = nearest_two(x, y, pts)
            n = noise(x, y)
            edge = d2 - d1
            if (i + v) % 3 == 0 and edge > 3.0:
                c = RED[0] if edge > 5 else RED[1]
            elif edge < 1.2:
                c = YELLOW[0]
            elif n < 0.45:
                c = ORANGE[1]
            elif n < 0.7:
                c = ORANGE[2]
            else:
                c = RED[2]
            img.putpixel((x, y), c)
    return img


GROUND_ART = {
    "grass": grass,
    "jungle": jungle,
    "sand": sand,
    "white": white,
    "dirt": dirt,
    "path": path,
    "basalt": basalt,
    "water": water,
    "deep": deep,
    "lava": lava,
}

# The colour of a shadow on each ground (and floor), for things standing on it.
GROUND_SHADOW = {
    "grass": GRASS[1],
    "jungle": JUNGLE[0],
    "sand": SAND[1],
    "white": SAND[2],
    "dirt": WOOD[2],
    "path": SAND[1],
    "basalt": BASALT[0],
    "water": SHALLOW[0],
    "deep": SEA[0],
    "planks": WOOD[1],
    "jungle_floor": GREY[0],
    "tide_floor": SAND[1],
    "ember_floor": BASALT[0],
    "fort_floor": INK[2],
}


# --- Floors (no terrain: nothing runs onto them) -------------------------------


def planks(vertical):
    """Dock planks: boards with seams and nails."""
    img = blank()
    rng = random.Random(1100 + vertical)
    for b in range(4):
        tone = (WOOD[3], WOOD[2], WOOD[3], WOOD[2])[b]
        for k in range(8):
            for i in range(T):
                x, y = (b * 8 + k, i) if vertical else (i, b * 8 + k)
                c = tone
                if k == 0:
                    c = SAND[1] if tone == WOOD[3] else WOOD[3]
                elif k == 7:
                    c = WOOD[1]
                img.putpixel((x, y), c)
        # Grain and the board's end.
        for _ in range(3):
            i, k = rng.randrange(T), rng.randint(2, 5)
            for n in range(rng.randint(3, 6)):
                x, y = (b * 8 + k, (i + n) % T) if vertical else ((i + n) % T, b * 8 + k)
                img.putpixel((x, y), WOOD[2] if tone == WOOD[3] else WOOD[1])
        end = (b * 11 + 7) % T
        for k in range(1, 7):
            x, y = (b * 8 + k, end) if vertical else (end, b * 8 + k)
            img.putpixel((x, y), WOOD[1])
        for k in (2, 5):
            for e in (end - 2, end + 2):
                x, y = (b * 8 + k, e % T) if vertical else (e % T, b * 8 + k)
                img.putpixel((x, y), INK[1])
    return img


def bridge(vertical):
    """A rope bridge: planks across, ropes along both sides."""
    img = planks(not vertical)
    for i in range(T):
        for k, c in ((0, WOOD[0]), (1, SAND[1]), (2, SAND[2]), (T - 3, SAND[1]), (T - 2, SAND[1]),
                     (T - 1, WOOD[0])):
            x, y = (k, i) if vertical else (i, k)
            img.putpixel((x, y), c)
    for p in (4, 20):
        for k in range(0, 4):
            for d in range(3):
                for side in (0, T - 4):
                    x, y = (side + k, p + d) if vertical else (p + d, side + k)
                    img.putpixel((x, y), WOOD[1] if k in (0, 3) or d in (0, 2) else WOOD[2])
    return img


def slabs(v, light, mid, dark, grout, accent=None, seed=0):
    """Square floor slabs of a temple or fort: 16 x 16 stones with a lit top
    and left edge and a dark grout line."""
    img = blank()
    rng = random.Random(1200 + seed * 10 + v)
    noise = layered(1200 + seed * 10 + v)
    for y in range(T):
        for x in range(T):
            sx, sy = x % 16, y % 16
            if sx == 15 or sy == 15:
                c = grout
            elif sx == 0 or sy == 0:
                c = light
            else:
                c = mid if noise(x, y) < 0.64 else light
                if sx == 14 or sy == 14:
                    c = dark
            img.putpixel((x, y), c)
    for _ in range(5 + v * 3):
        x, y = rng.randrange(T), rng.randrange(T)
        if img.getpixel((x, y)) == mid:
            img.putpixel((x, y), dark)
    if accent is not None and v == 1:
        for _ in range(9):
            x, y = rng.randrange(T), rng.randrange(T)
            img.putpixel((x, y), accent)
            put(img, x + 1, y, accent)
    return img


def floor_art(name, v):
    if name == "jungle_floor":
        return slabs(v, GREY[2], GREY[1], GREY[0], INK[2], GRASS[2], 1)
    if name == "tide_floor":
        # Pale sandstone with sea moss, so the blue walls stand out.
        return slabs(v, SAND[4], SAND[3], SAND[2], SAND[1], SHALLOW[0], 2)
    if name == "ember_floor":
        return slabs(v, BASALT[2], BASALT[1], BASALT[0], RED[1], ORANGE[0], 3)
    return slabs(v, GREY[1], GREY[0], INK[2], INK[1], WOOD[2], 4)


# --- Walls (tops; tile_shading.gd adds their front face) ------------------------

# Each wall: the colours of its top (dark to light) and of its front face
# (dark, mid-dark, mid, light, lip), and an accent (moss, coral, embers).
WALLS = {
    "cliff": ([SAND[0], SAND[1], SAND[2], SAND[3]],
              [WOOD[1], SAND[0], SAND[1], SAND[2], SAND[3]], GRASS[2]),
    "rock": ([GREY[0], GREY[1], GREY[2], GREY[3]],
             [INK[2], GREY[0], GREY[1], GREY[2], GREY[3]], JUNGLE[2]),
    "basalt_wall": ([INK[0], BASALT[0], BASALT[1], BASALT[2]],
                    [INK[0], BASALT[0], BASALT[1], BASALT[2], GREY[0]], ORANGE[0]),
    "jungle_wall": ([GREY[0], GREY[1], GREY[2], GREY[3]],
                    [INK[2], GREY[0], GREY[1], GREY[2], GREY[3]], GRASS[2]),
    "tide_wall": ([SEA[1], SEA[2], SEA[3], SEA[4]],
                  [SEA[0], SEA[1], SEA[2], SEA[3], SEA[4]], CORAL[1]),
    "ember_wall": ([RED[0], RED[1], BASALT[2], RED[2]],
                   [INK[0], RED[0], RED[1], BASALT[2], RED[3]], ORANGE[1]),
    "fort_wall": ([INK[2], GREY[0], GREY[1], GREY[2]],
                  [INK[1], INK[2], GREY[0], GREY[1], GREY[2]], WOOD[2]),
}


def rocky_top(name):
    """The top of a cliff: rough rock plates with cracks, a little moss."""
    top, _, accent = WALLS[name]
    img = blank()
    seed = sum(map(ord, name))
    pts = cells(seed, 7, jitter=1.0)
    noise = layered(seed)
    rng = random.Random(seed)
    for y in range(T):
        for x in range(T):
            i, d1, d2 = nearest_two(x, y, pts)
            n = noise(x, y)
            px, py = pts[i]
            dx = (x + 0.5 - px + T / 2) % T - T / 2
            dy = (y + 0.5 - py + T / 2) % T - T / 2
            if d2 - d1 < 1.1:
                c = top[0]
            elif d2 - d1 < 2.2 and dx + dy > 0:
                c = top[1]
            elif d2 - d1 < 2.2:
                c = top[3]
            else:
                c = top[2] if n < 0.66 else top[3]
            img.putpixel((x, y), c)
    for _ in range(6):
        x, y = rng.randrange(T), rng.randrange(T)
        put(img, x, y, accent, wrap=True)
        put(img, x + 1, y, accent, wrap=True)
        put(img, x, y + 1, top[1], wrap=True)
    return img


def block_top(name):
    """The top of a built wall: big cut blocks with an accent."""
    top, _, accent = WALLS[name]
    img = blank()
    rng = random.Random(sum(map(ord, name)))
    for y in range(T):
        for x in range(T):
            row = y // 10
            sx = (x + (8 if row % 2 else 0)) % 16
            sy = y % 10
            if sy == 9 or sx == 15:
                c = top[0]
            elif sy == 0 or sx == 0:
                c = top[3]
            elif sy == 8 or sx == 14:
                c = top[1]
            else:
                c = top[2]
            img.putpixel((x, y), c)
    if name == "fort_wall":
        # A wooden walkway along the top of the fort wall.
        for y in range(11, 21):
            for x in range(T):
                c = WOOD[2] if y not in (11, 20) else WOOD[0]
                if y in (12, 16) or x % 11 == 0:
                    c = WOOD[1] if y not in (11, 20) else c
                img.putpixel((x, y), c)
        return img
    for _ in range(5):
        x, y = rng.randrange(T), rng.randrange(T)
        for k in range(rng.randint(1, 3)):
            put(img, x, y + k, accent, wrap=True)
    if name == "jungle_wall":
        # Vines hanging over the blocks.
        for x0 in (rng.randrange(T), rng.randrange(T)):
            for y in range(rng.randint(10, 26)):
                put(img, x0 + (1 if (y // 4) % 2 else 0), y, GRASS[1], wrap=True)
                if y % 5 == 2:
                    put(img, x0 + 2, y, GRASS[2], wrap=True)
    if name == "ember_wall":
        for _ in range(2):
            x, y = rng.randrange(T), rng.randrange(T)
            for k in range(4):
                put(img, x + k, y, ORANGE[1] if k % 2 else ORANGE[0], wrap=True)
    return img


def wall_art(name):
    if name in ("cliff", "rock", "basalt_wall"):
        return rocky_top(name)
    return block_top(name)


def thicket():
    """A wall of jungle leaves: its picture shows its own front."""
    img = blank()
    rng = random.Random(1300)
    noise = layered(1300, ((8, 0.6), (16, 0.4)))
    for y in range(T):
        for x in range(T):
            n = noise(x, y)
            if y >= 24:
                c = JUNGLE[0] if (x + y) % 5 else INK[0]
                if y == 24 and n > 0.5:
                    c = JUNGLE[1]
            else:
                c = JUNGLE[1] if n < 0.45 else (JUNGLE[2] if n < 0.8 else GRASS[2])
            img.putpixel((x, y), c)
    for _ in range(14):
        x, y = rng.randrange(T), rng.randrange(22)
        put(img, x, y, GRASS[3], wrap=True)
        put(img, x + 1, y + 1, JUNGLE[0], wrap=True)
    return img


def hedge():
    """A trimmed town hedge: its picture shows its own front."""
    img = blank()
    rng = random.Random(1400)
    noise = layered(1400, ((8, 0.6), (16, 0.4)))
    for y in range(T):
        for x in range(T):
            n = noise(x, y)
            if y >= 22:
                c = GRASS[1] if y < 30 else GRASS[0]
                if y == 22:
                    c = GRASS[2]
                if (x * 7 + y * 3) % 11 == 0:
                    c = GRASS[0]
            else:
                c = GRASS[2] if n < 0.55 else GRASS[3]
                if y == 0:
                    c = GRASS[4] if n > 0.5 else GRASS[3]
            img.putpixel((x, y), c)
    for _ in range(12):
        x, y = rng.randrange(T), rng.randrange(1, 21)
        put(img, x, y, GRASS[4], wrap=True)
        put(img, x, y + 1, GRASS[1], wrap=True)
    return img


def palisade():
    """A fence of sharpened logs: its picture shows its own front."""
    img = blank()
    for x in range(T):
        log = x // 8
        k = x % 8
        for y in range(T):
            if y < 3 and abs(k - 3.5) > y + 1:
                continue
            c = WOOD[2] if 2 <= k <= 4 else WOOD[1]
            if k == 7:
                c = WOOD[0]
            elif k == 1:
                c = WOOD[3]
            if y < 5:
                c = SAND[2] if k in (2, 3, 4) else c
            if y in (12 + log % 2, 22 - log % 2):
                c = WOOD[0] if k != 7 else INK[0]
            img.putpixel((x, y), c)
    return img

