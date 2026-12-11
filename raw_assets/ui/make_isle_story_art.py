"""Draws the story pictures of the Starfall Isles: the four pages of the
opening story (shown after NEW GAME) and the five pages of the ending.

Run from anywhere:  python3 raw_assets/ui/make_isle_story_art.py
Needs Pillow. Writes nine pictures of 300 x 130 pixels into assets/ui/menus/
(overwriting earlier versions of the same files):

  isle_story_01_sunstone.png   night: a star falls into the calm sea; on a
                               rocky island the lighthouse lamp, the Sunstone,
                               glows with a big warm golden light
  isle_story_02_corsairs.png   a stormy night: a pirate ship with black sails
                               and a lightning-bolt flag slips into the little
                               harbor town below the lighthouse
  isle_story_03_shards.png     the lamp smashed and dark; three golden shards
                               fly over the sea to three far islands (jungle,
                               coral, volcano)
  isle_story_04_hero.png       the morning after: Hydra on the wooden dock
                               looks out at the islands; grey clouds gather
  isle_ending_01_wyrm.png      Thalassor the Tidewyrm sinks into a whirlpool
                               as the storm breaks up and sunbeams pour through
  isle_ending_02_light.png     the lighthouse shines again by day; its beam
                               sweeps a sparkling sea, gulls in the sky
  isle_ending_03_feast.png     a sunset feast in the town square: lanterns on
                               strings, tables, cheering townsfolk
  isle_ending_04_hero.png      Hydra raises a sword on the dock at sunset,
                               boats and islands behind
  isle_ending_05_new_dawn.png  the archipelago from above at dawn, boats
                               sailing between the islands, a tiny new star
                               glinting on the horizon

The game shows the pictures twice as big, so one pixel here is a 2 x 2 block
on the screen, like the menu text. There is no text in the pictures.

Every colour is one of the shared palette, raw_assets/palette/starfall_palette.gpl:
the ramps come from raw_assets/sprites/island_art.py and Hydra's colours are
the palette's last group (the colours of the hero sprite). Before saving, the
script checks every pixel against the palette file and stops with an error if
one is off, so the pictures need no palette pass afterwards. The random
details (stars, waves, rain, rocks, crowds) use fixed seeds, so every run
draws exactly the same pictures.
"""

import math
import os
import random
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "ui", "menus")
PALETTE_FILE = os.path.join(ROOT, "raw_assets", "palette", "starfall_palette.gpl")

sys.path.insert(0, os.path.join(ROOT, "raw_assets", "sprites"))
from island_art import (  # noqa: E402
    BASALT, CORAL, GRASS, GREY, INK, JUNGLE, ORANGE, PURPLE, RED, SAND, SEA, SHALLOW, WHITE,
    WOOD, YELLOW)

W, H = 300, 130
CLEAR = (0, 0, 0, 0)
BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))


def hexc(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


# Hydra's colours (the palette's last group), keyed by the letters of the
# hero pictures below.
HYDRA = {
    "O": hexc("171229"),  # outline and eyes
    "n": hexc("1c328e"), "b": hexc("2858ce"), "B": hexc("4288f4"), "L": hexc("7ac3f6"),  # hair
    "k": hexc("b26e62"), "S": hexc("e4a484"), "F": hexc("facea8"),  # skin
    "g": hexc("7c84aa"), "w": hexc("b0b8d6"), "W": hexc("d5e0ef"), "H": hexc("f5f4ec"),  # armour
    "D": hexc("3b3c55"), "G": hexc("525678"),  # the dark chest plate
    "p": hexc("5e68a8"), "P": hexc("8894ce"),  # boots
    "Y": hexc("fdd65d"),  # gold buckle and boot bands
}
SKINS = [HYDRA["F"], HYDRA["S"], WOOD[3], WOOD[2], HYDRA["k"]]

# Each colour's next lighter colour along its own ramp: light (a beam, a
# flash, the sun) brightens a picture one ramp step at a time and so never
# leaves the palette.
CHAINS = [
    INK + GREY, SEA + [WHITE], SHALLOW + [SEA[5]], SAND + [WHITE], WOOD + [SAND[2]],
    GRASS + [YELLOW[1]], JUNGLE + [GRASS[2]], RED + [SAND[3]], ORANGE + YELLOW + [WHITE],
    CORAL + [SAND[4]], PURPLE + [GREY[3]], BASALT + [GREY[1]],
]
LIGHTER = {}
for _chain in CHAINS:
    for _a, _b in zip(_chain, _chain[1:]):
        LIGHTER.setdefault(_a, _b)

# A light at night: a faint purple aura round warm orange, gold and white.
GLOW_NIGHT = [PURPLE[0], PURPLE[1], CORAL[0], ORANGE[0], ORANGE[1], ORANGE[2], YELLOW[0],
              YELLOW[1], WHITE]
GLOW_SMALL = [ORANGE[0], ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1], WHITE]


# --- Basic drawing ------------------------------------------------------------


def dither(x, y):
    """The Bayer threshold of a pixel, 0 to 1: a fraction above it means
    "paint this pixel", so a fraction f paints an even f of all pixels."""
    return (BAYER[y % 4][x % 4] + 0.5) / 16.0


def canvas():
    return Image.new("RGBA", (W, H), CLEAR)


def put(img, x, y, c):
    x, y = int(math.floor(x)), int(math.floor(y))
    if 0 <= x < W and 0 <= y < H:
        img.putpixel((x, y), c)


def rect(img, x0, y0, x1, y1, c):
    """A filled rectangle, both corners included."""
    if x1 >= x0 and y1 >= y0:
        ImageDraw.Draw(img).rectangle([x0, y0, x1, y1], fill=c)


def hline(img, x0, x1, y, c):
    for x in range(int(x0), int(x1) + 1):
        put(img, x, y, c)


def poly(img, pts, c):
    ImageDraw.Draw(img).polygon([(round(x), round(y)) for x, y in pts], fill=c)


def line(img, pts, c, width=1):
    ImageDraw.Draw(img).line([(round(x), round(y)) for x, y in pts], fill=c, width=width)


def disc(img, cx, cy, r, c):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                put(img, x, y, c)


def oval(img, cx, cy, rx, ry, c):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                put(img, x, y, c)


def shaded_oval(img, cx, cy, rx, ry, ramp, light=(-0.6, -0.8), lift=0.0):
    """An oval lit from the top left: its colours run through the ramp (dark
    to light) by how much each point faces the light."""
    n = len(ramp)
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            d = nx * nx + ny * ny
            if d > 1.0:
                continue
            nz = math.sqrt(1.0 - d)
            lum = -(nx * light[0] + ny * light[1]) * 0.6 + nz * 0.5 + lift
            k = int((lum + 0.25) / 1.3 * n)
            put(img, x, y, ramp[max(0, min(n - 1, k))])


def outline(layer, c, sides=((0, -1), (0, 1), (-1, 0), (1, 0))):
    """A one-pixel line round everything drawn on a layer."""
    src = layer.copy().load()
    out = layer.load()
    for y in range(H):
        for x in range(W):
            if src[x, y][3]:
                continue
            for dx, dy in sides:
                qx, qy = x + dx, y + dy
                if 0 <= qx < W and 0 <= qy < H and src[qx, qy][3]:
                    out[x, y] = c
                    break


def stamp(img, x, y, rows, colours):
    """Draws a small picture given as rows of letters (see HYDRA); a dot is
    left clear. (x, y) is its top left corner."""
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != ".":
                put(img, x + i, y + j, colours[ch])


def lighten(img, x, y, steps=1):
    if 0 <= x < W and 0 <= y < H:
        c = img.getpixel((x, y))
        for _ in range(steps):
            c = LIGHTER.get(c, c)
        img.putpixel((x, y), c)


# --- Sky, sea and light ---------------------------------------------------------


def bands(img, stops, top, bottom, soft=0.4, x0=0, x1=W):
    """Fills rows top..bottom-1 with the colours in stops, the first at the
    top: flat bands, each dithering into the next over its lower part (soft is
    how much of a band dithers)."""
    px = img.load()
    n = len(stops) - 1
    span = max(1, bottom - top)
    for y in range(max(0, top), min(H, bottom)):
        if n == 0:
            row = [stops[0]] * W
        else:
            f = (y - top) / span * n
            i = min(int(f), n - 1)
            k = (f - i - (1.0 - soft)) / soft
            row = [stops[i + 1] if k > dither(x, y) else stops[i] for x in range(W)]
        for x in range(x0, x1):
            px[x, y] = row[x]


def stars(img, seed, count, bottom, colours, ray, top=0):
    rnd = random.Random(seed)
    for _ in range(count):
        x, y = rnd.randrange(W), rnd.randrange(top, bottom)
        c = rnd.choice(colours)
        if rnd.random() < 0.08:
            twinkle(img, x, y, 1, c, ray)
        else:
            put(img, x, y, c)


def twinkle(img, x, y, size, core, ray):
    """A four-pointed sparkle: a bright heart and rays that fade at the tips."""
    put(img, x, y, core)
    for i in range(1, size + 1):
        c = ray if i == size else core
        for dx, dy in ((i, 0), (-i, 0), (0, i), (0, -i)):
            put(img, x + dx, y + dy, c)


def glow(img, cx, cy, radius, ramp, power=1.0, squash=1.0, soft=0.5):
    """A round glow round a light. The ramp runs from the faint outer colour
    to the bright middle; each pixel takes the step for its distance,
    dithered where one step meets the next (fully at the faint rim)."""
    px = img.load()
    n = len(ramp)
    ry = radius * squash
    for y in range(max(0, int(cy - ry) - 1), min(H, int(cy + ry) + 2)):
        for x in range(max(0, int(cx - radius) - 1), min(W, int(cx + radius) + 2)):
            d = math.hypot((x + 0.5 - cx) / radius, (y + 0.5 - cy) / ry)
            if d >= 1.0:
                continue
            v = (1.0 - d) ** power * n
            i = int(v)
            s = 1.0 if i == 0 else soft
            if (v - i - (1.0 - s)) / s > dither(x, y):
                i += 1
            if i > 0:
                px[x, y] = ramp[min(i, n) - 1]


def beam(img, ox, oy, angle, spread, length, density=0.6, steps=1, start=0.0, fade=1.0):
    """A beam of light from (ox, oy): everything in the wedge (angle and
    spread in degrees) turns lighter along its own ramp, dithered by density
    and thinning out towards the far end and the edges."""
    px = img.load()
    a0, half = math.radians(angle), math.radians(spread) / 2
    for y in range(H):
        for x in range(W):
            dx, dy = x + 0.5 - ox, y + 0.5 - oy
            dist = math.hypot(dx, dy)
            if dist > length or dist < start:
                continue
            diff = (math.atan2(dy, dx) - a0 + math.pi) % (2 * math.pi) - math.pi
            if abs(diff) > half:
                continue
            dens = density * (1.0 - fade * dist / length) * min(1.0, (1 - abs(diff) / half) * 3)
            if dens > dither(x, y):
                c = px[x, y]
                for _ in range(steps):
                    c = LIGHTER.get(c, c)
                px[x, y] = c


def flash(img, cx, cy, radius, density=0.9, steps=1, squash=1.0):
    """Lightens everything round a point, most in the middle (lightning, the
    sun breaking through)."""
    for y in range(max(0, int(cy - radius * squash)), min(H, int(cy + radius * squash) + 1)):
        for x in range(max(0, int(cx - radius)), min(W, int(cx + radius) + 1)):
            d = math.hypot(x + 0.5 - cx, (y + 0.5 - cy) / squash) / radius
            if d < 1.0 and density * (1.0 - d) > dither(x, y):
                lighten(img, x, y, steps)


def puff_mask(puffs, flat=None):
    """The pixels covered by round puffs (x, y, r), cut off below row flat."""
    mask = set()
    for bx, by, r in puffs:
        for y in range(max(0, int(by - r) - 1), min(H, int(by + r) + 2)):
            if flat is not None and y > flat:
                continue
            for x in range(max(0, int(bx - r) - 1), min(W, int(bx + r) + 2)):
                if (x + 0.5 - bx) ** 2 + (y + 0.5 - by) ** 2 <= r * r:
                    mask.add((x, y))
    return mask


def paint_mask(img, mask, ramp, light=(-1, -1), step=2.0, under=True):
    """Shades a soft shape (a cloud, smoke): the edge facing the light (light
    points towards it) takes the light end of the ramp, deeper pixels darker
    colours, step pixels per colour; under: the underside gets the darkest."""
    n = len(ramp)
    lx, ly = light
    low = 1 if under else 0
    for x, y in mask:
        d = 0
        while d < n * step and (x + lx * (d + 1), y + ly * (d + 1)) in mask:
            d += 1
        k = int(d / step + (dither(x, y) - 0.5) * 0.7)
        c = ramp[max(low, n - 1 - max(0, k))]
        if under and ((x, y + 1) not in mask or
                      ((x, y + 2) not in mask and dither(x, y) < 0.5)):
            c = ramp[0]
        put(img, x, y, c)


def cloud(img, x, y, w, h, ramp, seed, light=(-1, -1), step=2.0):
    """A puffy cloud with a flat bottom on row y, from x to x + w and about h
    tall: a dome of round bumps. ramp: its colours from the shaded underside
    to the lit edge."""
    rnd = random.Random(seed)
    bump = max(2.5, min(h * 0.3, 8.0))
    puffs = []
    k = x + bump * 0.7
    while k < x + w - bump * 0.7:
        t = (k - x) / w * 2.0 - 1.0
        r = bump * rnd.uniform(0.8, 1.3)
        top = y - h * max(0.0, 1.0 - t * t) ** 0.45 + rnd.uniform(-0.3, 0.3) * bump
        puffs.append((k, min(top + r, y - r * 0.4), r))
        k += r * rnd.uniform(0.9, 1.3)
    mask = puff_mask(puffs, flat=y)
    tops = {}
    for px_, py_ in mask:
        tops[px_] = min(tops.get(px_, H), py_)
    for px_, top in tops.items():  # fill down to the flat base
        for py_ in range(top, y + 1):
            mask.add((px_, py_))
    paint_mask(img, mask, ramp, light, step)


def bank(img, edge, ramp, seed, light, step=2.0, radius=(6, 12)):
    """A heavy cloud bank hanging from the top of the sky; edge: points along
    its lumpy lower edge. Lit along the edge facing the light (a storm cloud
    with the sun behind it), dark inside."""
    rnd = random.Random(seed)
    puffs = []
    for (x0, y0), (x1, y1) in zip(edge, edge[1:]):
        dist = math.hypot(x1 - x0, y1 - y0)
        k = 0.0
        while k < dist:
            t = k / dist
            r = rnd.uniform(*radius)
            puffs.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - r * 0.7, r))
            k += r * 0.8
    mask = puff_mask(puffs)
    tops = {}
    for x, y in mask:
        tops[x] = min(tops.get(x, H), y)
    for x, top in tops.items():
        for y in range(top):
            mask.add((x, y))
    paint_mask(img, mask, ramp, light, step, under=False)


def streak(img, x, y, w, ramp, seed):
    """A long thin cloud (sunset, dawn, night): three stacked lines, the lit
    top line short, the shaded bottom one shifted right. ramp: shade, body,
    light."""
    rnd = random.Random(seed)
    shade, body, light = ramp
    for dy, f, shift, c in ((0, 0.55, -0.12, light), (1, 1.0, 0.0, body),
                            (2, 0.6, 0.18, shade)):
        ww = w * f * rnd.uniform(0.85, 1.0)
        x0 = x + (w - ww) / 2 + w * shift
        hline(img, x0, x0 + ww, y + dy, c)


def waves(img, seed, count, top, bottom, colours, x0=0, x1=W, longest=7):
    """Short wave lines on the water, longer nearer the viewer."""
    rnd = random.Random(seed)
    for _ in range(count):
        y = rnd.randrange(top, bottom)
        near = (y - top) / max(1, bottom - top)
        n = 1 + int(near * longest * rnd.uniform(0.4, 1.0))
        x = rnd.randrange(x0, x1)
        hline(img, x, x + n, y, rnd.choice(colours))


def sparkles(img, seed, count, top, bottom, core, ray, x0=0, x1=W, big=0.25):
    rnd = random.Random(seed)
    for _ in range(count):
        x, y = rnd.randrange(x0, x1), rnd.randrange(top, bottom)
        if rnd.random() < big:
            twinkle(img, x, y, 1, core, ray)
        else:
            put(img, x, y, core)


def reflection(img, cx, top, bottom, width, colours, seed, widen=False, step=2):
    """Broken lines on the water under a light: its reflection. widen: the
    lines get wider towards the viewer (a low sun), else narrower."""
    rnd = random.Random(seed)
    for y in range(top, bottom, step):
        f = (y - top) / max(1, bottom - top)
        w = width * (0.35 + 0.9 * f) if widen else width * (1.0 - 0.6 * f)
        half = max(1, int(w * rnd.uniform(0.45, 1.0)))
        x = cx + rnd.randint(-2, 2)
        c = colours[min(len(colours) - 1, int(f * len(colours)))]
        hline(img, x - half, x + half, y, c)
        if rnd.random() < 0.5:  # a little loose bit beside it
            x2 = x + rnd.choice((-1, 1)) * (half + rnd.randint(2, 4))
            hline(img, x2, x2 + rnd.randint(0, 2), y, c)


def rain(img, seed, count, colours, slant=0.4, top=0, bottom=H):
    rnd = random.Random(seed)
    for _ in range(count):
        x, y = rnd.uniform(0, W + 20), rnd.uniform(top, bottom)
        n = rnd.randint(3, 6)
        c = rnd.choice(colours)
        for i in range(n):
            put(img, x - i * slant, y + i, c)


# --- Islands, rocks and the lighthouse --------------------------------------------


def hump(x, cx, half, h, sharp=0.6):
    """Height of a round hill at column x (0 outside it)."""
    t = (x + 0.5 - cx) / half
    return h * max(0.0, 1.0 - t * t) ** sharp if abs(t) < 1 else 0.0


ISLE_LOOKS = {
    # (dark, body, light) for each part of a far island, by the light of the picture.
    "day": {"jungle": (JUNGLE[0], JUNGLE[1], GRASS[1]), "sand": (SAND[1], SAND[3]),
            "coral": (CORAL[0], CORAL[1], CORAL[2]), "rock": (BASALT[0], BASALT[1], BASALT[2]),
            "foam": SEA[5], "palm": (JUNGLE[0], GRASS[1])},
    "night": {"jungle": (JUNGLE[0], JUNGLE[0], JUNGLE[1]), "sand": (GREY[0], GREY[1]),
              "coral": (PURPLE[0], CORAL[0], CORAL[1]), "rock": (INK[0], BASALT[0], BASALT[1]),
              "foam": SEA[1], "palm": (INK[1], JUNGLE[0])},
    "dusk": {"jungle": (PURPLE[0], PURPLE[1], CORAL[0]), "sand": (PURPLE[1], CORAL[1]),
             "coral": (PURPLE[1], CORAL[0], CORAL[1]), "rock": (INK[1], PURPLE[0], PURPLE[1]),
             "foam": CORAL[2], "palm": (INK[1], PURPLE[0])},
}


def palm_far(img, x, ground, h, lean, colours):
    """A tiny palm: a thin trunk and a star of fronds."""
    trunk, leaf = colours
    for i in range(h):
        put(img, x + lean * i / h * 2, ground - i, trunk)
    tx, ty = x + lean * 2, ground - h
    for dx, dy in ((-3, 1), (-2, 0), (-1, -1), (0, -1), (1, -1), (2, 0), (3, 1), (-3, 2),
                   (3, 2), (1, 0), (-1, 0)):
        put(img, tx + dx, ty + dy, leaf)


def far_isle(img, cx, base, w, h, kind, look, seed):
    """A far island standing on the horizon (row base): "jungle" (a green hump
    of tree crowns), "coral" (low, pale sand with pink coral rocks) or
    "volcano" (a dark cone with a glowing crater). Returns the crater point
    of a volcano, for its smoke."""
    rnd = random.Random(seed)
    col = ISLE_LOOKS[look]
    half = w / 2
    lay = canvas()
    if kind == "jungle":
        dark, body, light = col["jungle"]
        for x in range(int(cx - half), int(cx + half) + 1):
            top = base - hump(x, cx, half, h * 0.75, 0.5)
            for y in range(int(top), base + 1):
                put(lay, x, y, body)
        for i in range(int(w / 5)):  # tree crowns along the top
            x = cx - half * 0.8 + i * 5 + rnd.uniform(-1, 1)
            top = base - hump(x, cx, half, h * 0.75, 0.5)
            r = rnd.uniform(2.5, 4.0)
            disc(lay, x, top, r, body)
            disc(lay, x - 1, top - 1, r * 0.5, light)
        for x in range(int(cx - half), int(cx + half) + 1):  # the shady foot
            put(lay, x, base, dark)
            if (x // 2) % 2:
                put(lay, x, base - 1, dark)
        palm_far(lay, cx + half * 0.55, base - hump(cx + half * 0.55, cx, half, h * 0.75, 0.5),
                 int(h * 0.5), 1, col["palm"])
    elif kind == "coral":
        dark, body, light = col["coral"]
        sand_dark, sand = col["sand"]
        for x in range(int(cx - half), int(cx + half) + 1):
            top = base - hump(x, cx, half, h * 0.35, 0.3)
            for y in range(int(top), base + 1):
                put(lay, x, y, sand if y < base - 1 else sand_dark)
        for i in range(int(w / 9)):  # coral rocks
            x = cx - half * 0.7 + i * 9 + rnd.uniform(-2, 2)
            top = base - hump(x, cx, half, h * 0.35, 0.3)
            oval(lay, x, top + 1, rnd.uniform(2.5, 4.0), rnd.uniform(1.5, 2.5), body)
            put(lay, x - 1, top, light)
            put(lay, x + 1, top + 2, dark)
        for px, lean in ((cx - half * 0.3, -1), (cx + half * 0.15, 1)):
            palm_far(lay, px, base - hump(px, cx, half, h * 0.35, 0.3) + 1, int(h * 0.7), lean,
                     col["palm"])
    else:  # volcano
        dark, body, light = col["rock"]
        crater = max(2, int(w * 0.09))
        for x in range(int(cx - half), int(cx + half) + 1):
            t = abs(x + 0.5 - cx) / half
            top = base - h * min(1.0, max(0.0, 1.0 - t) * 1.25) ** 0.9
            top = max(top, base - h)
            for y in range(int(top), base + 1):
                c = light if x < cx - crater else (body if x < cx + half * 0.35 else dark)
                if y > base - 2:
                    c = dark
                put(lay, x, y, c)
        # Lava: a glowing rim and two runs down the sides.
        hline(lay, cx - crater, cx + crater, base - h, ORANGE[1])
        hline(lay, cx - crater + 1, cx + crater - 1, base - h, YELLOW[0])
        for side in (-1, 1):
            x, y = cx + side * crater * 0.6, base - h + 1
            while y < base - 2:
                put(lay, x, y, ORANGE[1] if y < base - h * 0.5 else RED[1])
                y += 1
                x += side * rnd.choice((0, 0, 1))
    img.alpha_composite(lay)
    # Foam where the island meets the sea.
    for x in range(int(cx - half) - 1, int(cx + half) + 2):
        if x % 3:
            put(img, x, base + 1, col["foam"])
    return (cx, base - h)


def smoke(img, x, y, seed, puffs=6, ramp=(GREY[0], GREY[1], GREY[2]), drift=1.0, size=2.0):
    """A plume of round puffs rising from (x, y), growing and drifting."""
    rnd = random.Random(seed)
    shape = []
    px_, py_ = float(x), float(y) - 1
    for i in range(puffs):
        r = size + i * 0.9
        shape.append((px_ + rnd.uniform(-1, 1), py_ - r * 0.6, r))
        px_ += drift * (1.5 + i * 0.8)
        py_ -= r * 1.2 + rnd.uniform(0, 1)
    paint_mask(img, puff_mask(shape), ramp, (-1, -1), 1.5)


def rock_isle(img, x0, x1, top, water, ramp, seed, grass=None, foam=None):
    """A heap of round boulders from x0 to x1, rising to row top in the
    middle and standing in the water at row water. ramp: rock colours, dark
    to light; grass: (dark, light) tufts on top; foam: the waterline colour."""
    rnd = random.Random(seed)
    lay = canvas()
    cx, half = (x0 + x1) / 2, (x1 - x0) / 2
    boulders = [(top + 7, cx, 13, 8), (top + 9, cx - 10, 10, 7), (top + 9, cx + 10, 10, 7)]
    for _ in range(int(half / 2.5)):
        u = rnd.uniform(-0.95, 0.95)
        prof = top + (water - top) * abs(u) ** 1.5
        rx = rnd.uniform(5, 11)
        ry = rx * rnd.uniform(0.55, 0.8)
        boulders.append((rnd.uniform(prof + ry * 0.8, water + 3), cx + u * half, rx, ry))
    boulders.sort()
    for y, x, rx, ry in boulders:
        shaded_oval(lay, x, y, rx, ry, ramp)
    px = lay.load()
    for yy in range(water + 1, H):
        for xx in range(W):
            px[xx, yy] = CLEAR
    if grass:
        for xx in range(int(x0), int(x1) + 1):
            for yy in range(max(0, top - 2), water - 6):
                if 0 <= xx < W and px[xx, yy][3]:
                    if rnd.random() < 0.7:
                        put(lay, xx, yy, grass[1])
                        put(lay, xx, yy + 1, grass[0])
                        if rnd.random() < 0.35:
                            put(lay, xx, yy - 1, grass[1])
                    break
    img.alpha_composite(lay)
    if foam:
        for xx in range(int(x0) - 3, int(x1) + 4):
            if 0 <= xx < W and (px[xx, water][3] or (xx % 4 and px[xx, max(0, water - 1)][3])):
                put(img, xx, water + 1, foam)
                if xx % 3 == 0:
                    put(img, xx + 1, water + 2, foam)


LIGHTHOUSE = {
    # (shade, body, light) colours for each part, by the light of the picture.
    "day": {"white": (GREY[2], GREY[3], WHITE), "red": (RED[1], RED[2], RED[3]),
            "stone": (GREY[0], GREY[1], GREY[2]), "metal": (INK[1], INK[2]),
            "window": INK[1], "out": INK[0]},
    "night": {"white": (INK[2], GREY[0], GREY[1]), "red": (RED[0], RED[0], RED[1]),
              "stone": (INK[1], INK[2], GREY[0]), "metal": (INK[0], INK[1]),
              "window": YELLOW[0], "out": INK[0]},
    "dusk": {"white": (PURPLE[2], CORAL[2], SAND[4]), "red": (RED[0], RED[1], RED[2]),
             "stone": (PURPLE[0], PURPLE[1], PURPLE[2]), "metal": (INK[0], INK[1]),
             "window": YELLOW[0], "out": INK[0]},
}


def lamp_point(cx, ground, height):
    """Where the lamp of a lighthouse drawn by lighthouse() shines from."""
    lamp_h = max(5, int(height * 0.12))
    return cx, ground - height - 3 - lamp_h // 2


def lighthouse(img, cx, ground, height, look, lamp="lit"):
    """The Great Lighthouse of Sunhaven: a white tower with red bands on a
    stone foot, a railed gallery, the lamp room and a red cap. height runs
    from the ground to the gallery; lamp is "lit", "dark" or "broken"."""
    col = LIGHTHOUSE[look]
    lay = canvas()
    hw_bottom, hw_top = max(4, int(height * 0.15)), max(3, int(height * 0.09))
    gallery = ground - height
    # The stone foot.
    rect(lay, cx - hw_bottom - 1, ground - 2, cx + hw_bottom, ground, col["stone"][1])
    hline(lay, cx - hw_bottom - 1, cx + hw_bottom, ground - 2, col["stone"][2])
    rect(lay, cx + hw_bottom - 1, ground - 1, cx + hw_bottom, ground, col["stone"][0])
    # The tower, banded red and white, lit from the left.
    for y in range(gallery, ground - 2):
        t = (y - gallery) / max(1, ground - 3 - gallery)
        hw = int(round(hw_top + (hw_bottom - hw_top) * t))
        band = int((ground - 3 - y) / (height / 5.0)) % 2
        ramp = col["red"] if band else col["white"]
        for x in range(cx - hw, cx + hw):
            u = (x + 0.5 - cx) / hw
            put(lay, x, y, ramp[2] if u < -0.5 else (ramp[1] if u < 0.35 else ramp[0]))
    # Door and windows.
    rect(lay, cx - 2, ground - 7, cx, ground - 3, col["metal"][0])
    put(lay, cx - 2, ground - 7, col["metal"][1])
    for f in (0.35, 0.65):
        wy = int(ground - 3 - height * f)
        rect(lay, cx - 1, wy, cx - 1, wy + 1, col["window"])
    # The gallery and its railing.
    rect(lay, cx - hw_top - 2, gallery - 1, cx + hw_top + 1, gallery, col["metal"][0])
    hline(lay, cx - hw_top - 2, cx + hw_top + 1, gallery - 1, col["metal"][1])
    hline(lay, cx - hw_top - 2, cx + hw_top + 1, gallery - 3, col["metal"][1])
    for x in range(cx - hw_top - 2, cx + hw_top + 2, 2):
        put(lay, x, gallery - 2, col["metal"][1])
    # The lamp room.
    lamp_h = max(5, int(height * 0.12))
    top = gallery - 2 - lamp_h
    lw = max(2, hw_top - 1)
    rnd = random.Random(cx * 7 + ground)
    for y in range(top, gallery - 1):
        for x in range(cx - lw, cx + lw):
            if lamp == "lit":
                c = WHITE if abs(x + 0.5 - cx) < 1.5 and abs(y - (top + gallery - 1) / 2) < 1.5 \
                    else YELLOW[1]
            elif lamp == "dark":
                c = INK[1] if (x + y) % 5 else GREY[0]
            else:
                c = INK[0]
            put(lay, x, y, c)
    if lamp == "broken":  # jagged glass left in the frame
        for y in range(top, gallery - 1):
            if rnd.random() < 0.6:
                put(lay, cx - lw, y, GREY[1])
            if rnd.random() < 0.4:
                put(lay, cx + lw - 1, y, GREY[0])
        put(lay, cx - 1, top + 1, GREY[2])
        put(lay, cx, top + 2, GREY[1])
    for x in (cx - lw - 1, cx + lw):  # frame posts
        for y in range(top, gallery - 1):
            put(lay, x, y, col["metal"][1])
    if lamp != "broken":
        put(lay, cx - 1 if lw > 2 else cx, top + lamp_h // 2, col["metal"][1])
    # The red cap with its little ball on top (knocked crooked when broken).
    tilt = 2 if lamp == "broken" else 0
    cap = [(cx - lw - 2, top), (cx + lw + 1, top - tilt), (cx + tilt, top - lw - 2)]
    poly(lay, cap, col["red"][1])
    line(lay, [(cx - lw - 2, top), (cx + tilt, top - lw - 2)], col["red"][2])
    hline(lay, cx - lw - 2, cx + lw + 1, top, col["red"][0])
    put(lay, cx + tilt, top - lw - 3, col["metal"][1])
    put(lay, cx + tilt, top - lw - 4, col["red"][2])
    outline(lay, col["out"])
    img.alpha_composite(lay)


def house(img, x, ground, w, h, wall, roof, window, door=None, gable=True, flowers=None):
    """A little harbor house. wall and roof: (shade, light) colours; window:
    the window colour (yellow when lit); flowers: colours for window boxes."""
    lay = canvas()
    rect(lay, x, ground - h, x + w - 1, ground - 1, wall[1])
    rect(lay, x + w - 2, ground - h, x + w - 1, ground - 1, wall[0])
    if gable:
        peak = (x + (w - 1) / 2, ground - h - (w + 1) // 2)
        poly(lay, [(x - 1, ground - h), (x + w, ground - h), peak], roof[1])
        line(lay, [peak, (x + w, ground - h)], roof[0])
    else:
        rh = max(3, min(8, h // 2))
        poly(lay, [(x - 1, ground - h), (x + w, ground - h), (x + w - 2, ground - h - rh),
                   (x + 1, ground - h - rh)], roof[1])
        hline(lay, x + 1, x + w - 2, ground - h - rh, roof[0])
    hline(lay, x - 1, x + w, ground - h, roof[0])
    door_x = x + w // 2 - 1
    tall = 3 if h >= 18 else 2
    for wy in range(ground - h + 3, ground - 4 - tall, 7):
        for wx in range(x + 2, x + w - 3, 5):
            if wy + tall > ground - 6 and abs(wx - door_x) < 3 and door:
                continue
            rect(lay, wx, wy, wx + 1, wy + tall - 1, window)
            if flowers and wy + tall < ground - 8:
                hline(lay, wx - 1, wx + 2, wy + tall, GRASS[1])
                put(lay, wx - 1 + (wx + wy) % 3, wy + tall, flowers[(wx + wy) % len(flowers)])
    if door:
        rect(lay, door_x, ground - 4, door_x + 1, ground - 1, door)
    outline(lay, INK[0])
    img.alpha_composite(lay)


# --- Boats and ships ----------------------------------------------------------------


def sailboat(img, x, water, size, sail, hull, flag=None):
    """A small sailing boat: a wooden hull and a white sail (sail and hull are
    (shade, light) pairs)."""
    lay = canvas()
    s = size
    poly(lay, [(x - 3 * s, water - s), (x + 3 * s, water - s), (x + 2 * s, water),
               (x - 2 * s, water)], hull[1])
    hline(lay, x - 2 * s, x + 2 * s, water, hull[0])
    line(lay, [(x, water - s), (x, water - 6 * s)], hull[0])
    poly(lay, [(x + 1, water - s - 1), (x + 1, water - 6 * s), (x + 3 * s, water - s - 1)],
         sail[1])
    poly(lay, [(x - 1, water - s - 1), (x - 1, water - 5 * s), (x - 2 * s, water - s - 1)],
         sail[0])
    if flag:
        put(lay, x + 1, water - 6 * s - 1, flag)
        put(lay, x + 2, water - 6 * s - 1, flag)
    outline(lay, INK[0])
    img.alpha_composite(lay)


def rowboat(img, x, water, w, hull, rim):
    lay = canvas()
    poly(lay, [(x - w // 2, water - 3), (x + w // 2, water - 3), (x + w // 2 - 2, water),
               (x - w // 2 + 2, water)], hull)
    hline(lay, x - w // 2, x + w // 2, water - 3, rim)
    outline(lay, INK[0])
    img.alpha_composite(lay)


def corsair_ship(img, x, water):
    """The Storm Corsairs' ship, sailing to the left: a dark wooden hull with
    a lit stern window, three masts of ragged black sails and, on top of the
    main mast, a black flag with a yellow lightning bolt."""
    lay = canvas()
    rig = canvas()

    def p(dx, dy):
        return (x + dx, water + dy)

    # Rigging lines first, so the sails sit on top of them.
    for a, b in (((-46, -18), (-14, -52)), ((-14, -52), (6, -60)), ((6, -60), (26, -40)),
                 ((26, -40), (34, -14)), ((6, -60), (-20, -8)), ((6, -60), (24, -9))):
        line(rig, [p(*a), p(*b)], BASALT[1])
    img.alpha_composite(rig)
    # Masts and the bowsprit.
    for mx, top in ((-14, -54), (6, -63), (26, -42)):
        line(lay, [p(mx, -7), p(mx, top)], WOOD[0], 2)
    line(lay, [p(-36, -10), p(-48, -18)], WOOD[1], 2)
    # Black sails, bellied out and ragged at the foot.
    rnd = random.Random(9)
    sails = [(-14, -50, -34, 10), (-14, -32, -18, 12), (6, -58, -42, 12), (6, -40, -20, 14),
             (26, -38, -26, 9), (26, -24, -14, 10)]
    for mx, top, foot, half in sails:
        y0, y1 = water + top, water + foot
        for yy in range(y0, y1 + 1):
            t = (yy - y0) / max(1, y1 - y0)
            bulge = math.sin(t * math.pi) * 2.5
            for xx in range(int(x + mx - half - bulge), int(x + mx + half + bulge) + 1):
                u = (xx + 0.5 - (x + mx)) / (half + bulge)
                c = BASALT[0] if u < -0.6 else (INK[1] if u < 0.3 else INK[0])
                if u > 0.75:
                    c = BASALT[1]  # lit from behind by the lightning
                if yy == y1 and rnd.random() < 0.45:
                    continue  # a ragged hem
                put(lay, xx, yy, c)
        hline(lay, x + mx - half - 1, x + mx + half + 1, y0 - 1, WOOD[0])  # the yard
        for k in range(2):  # a rip or two
            rx, ry = x + mx + rnd.randint(-half + 2, half - 2), rnd.randint(y0 + 3, y1 - 3)
            put(lay, rx, ry, INK[2])
            put(lay, rx + 1, ry + 1, INK[2])
    # The hull, with gun ports and a trim along the rail.
    hull = [p(-38, -11), p(-28, -7), p(20, -7), p(22, -13), p(34, -14), p(33, -5), p(26, 2),
            p(-24, 2), p(-32, -4)]
    poly(lay, hull, WOOD[1])
    poly(lay, [p(-31, -3), p(32, -3), p(26, 2), p(-24, 2)], WOOD[0])
    line(lay, [p(-37, -10), p(-28, -6), p(21, -6)], WOOD[2])
    line(lay, [p(22, -12), p(33, -13)], WOOD[2])
    for gx in range(-20, 20, 7):
        rect(lay, x + gx, water - 5, x + gx + 1, water - 4, INK[0])
    rect(lay, x + 27, water - 11, x + 29, water - 9, YELLOW[0])  # the stern window
    put(lay, x + 28, water - 10, WHITE)
    rect(lay, x + 23, water - 11, x + 24, water - 9, ORANGE[1])
    # The flag: black, with a yellow lightning bolt, flapping to the right.
    fx, fy = x + 7, water - 66
    for i in range(15):
        wave = round(math.sin(i * 0.6) * 1.2)
        for j in range(10):
            edge = j in (0, 9) or i == 14
            put(lay, fx + i, fy + j + wave, BASALT[1] if edge else INK[0])
    bolt = ((8, 1), (9, 1), (7, 2), (8, 2), (6, 3), (7, 3), (5, 4), (6, 4), (7, 4), (8, 4),
            (9, 4), (8, 5), (9, 5), (7, 6), (8, 6), (6, 7), (7, 7), (5, 8))
    for bx, by in bolt:
        put(lay, fx + bx, fy + by + round(math.sin(bx * 0.6) * 1.2),
            YELLOW[1] if by == 4 else YELLOW[0])
    outline(lay, INK[0])
    img.alpha_composite(lay)
    # A lantern's glow on the stern and its light on the water.
    flash(img, x + 28, water - 10, 7, 0.7)
    for yy in range(water + 2, min(H, water + 12), 2):
        hline(img, x + 26 + (yy % 3), x + 29, yy, ORANGE[1])


# --- People ------------------------------------------------------------------------

HYDRA_BACK = (
    ".......O.........",
    "...O..OLO...O....",
    "...OO.OLBO.OBO...",
    "...OBOOBLBOOBO.O.",
    "...OBBOBLBBOBBOBO",
    ".OOOBLBBBBBBBBBO.",
    "OBBBBLBBBBBBBBbO.",
    ".OBBLLBBBBBBBbbbO",
    "..OBLBBBBBBBBbbO.",
    ".OBBBBBBBBBBbbbbO",
    "OBBbBBBBBBBbbbbO.",
    ".ObbbBBBBbbbbbnO.",
    "..ObbbbbbbbbnnbO.",
    ".ObnbbnbbbnnnnO..",
    "..OOnOnbnOnnOO...",
    "......OkkkO......",
    "..OHWWGGGGGWWwO..",
    ".OHWWwDGGGDwWwgO.",
    "OWWwOGDGGGDGOwwgO",
    "OWwgOGGDGDGGOwggO",
    "OwggOwGGGGGwOgggO",
    "OggOODDDDDDDOOggO",
    "OGGO.OwwwwwO.OGGO",
    ".OO..OWWOWWO..OO.",
    ".....OWWOWwO.....",
    ".....OWwOWwO.....",
    ".....OwgOwgO.....",
    ".....OPPOPpO.....",
    ".....OYYOYYO.....",
    "....OPPpOPPpO....",
    "....OOOOOOOOO....",
)

HYDRA_FRONT = (
    ".......O.........",
    "...O..OLO...O....",
    "...OO.OLBO.OBO...",
    "...OBOOBLBOOBO.O.",
    "...OBBOBLBBOBBOBO",
    ".OOOBLBBBBBBBBBO.",
    "OBBBBLBBBBBBBBbO.",
    ".OBBLLBBBBBBBbbbO",
    "..OBLBBBBBBBBbbO.",
    ".OBBBbBBbBBbBbbbO",
    "OBBbOSbSSbSSbbbO.",
    ".ObbSSSSSSSSSbnO.",
    "..ObSSOSSSOSSbO..",
    "..OnSSOSSSOSSnO..",
    "...OkSSSSSSSkO...",
    "....OOkSkSkOO....",
    "..OHWWDGGGDWWwO..",
    ".OHWWwDGDGDwWWO..",
    "OHWwOGGDDDGGO....",
    "OWwgOwGGDGGwO....",
    "OwggOWWwwwWWO....",
    "OggOODDDYDDDO....",
    "OGGO.OwwwwwO.....",
    ".OO..OWWOWWO.....",
    ".....OWWOWwO.....",
    ".....OWwOWwO.....",
    ".....OwgOwgO.....",
    ".....OPPOPpO.....",
    ".....OYYOYYO.....",
    "....OPPpOPPpO....",
    "....OOOOOOOOO....",
)


def hydra_back(img, x, feet):
    """Hydra seen from behind, standing: x is the middle, feet the row the
    boots stand on."""
    stamp(img, x - 8, feet - len(HYDRA_BACK) + 1, HYDRA_BACK, HYDRA)


def hydra_sword_up(img, x, feet):
    """Hydra facing us with a sword raised high in the left hand (our right)."""
    top = feet - len(HYDRA_FRONT) + 1
    arm = canvas()
    sx, sy = x + 4, top + 17  # the shoulder
    hx, hy = x + 10, top - 1  # the fist
    line(arm, [(sx, sy), (hx, hy)], HYDRA["W"], 3)
    line(arm, [(sx - 1, sy), (hx - 1, hy)], HYDRA["H"])
    line(arm, [(sx + 1, sy), (hx + 1, hy)], HYDRA["w"])
    # The sword: crossguard above the fist, a long bright blade, a gold pommel.
    blade_top = hy - 22
    rect(arm, hx - 1, blade_top + 2, hx - 1, hy - 4, WHITE)
    rect(arm, hx, blade_top + 2, hx, hy - 4, GREY[2])
    put(arm, hx - 1, blade_top + 1, WHITE)
    put(arm, hx, blade_top + 1, GREY[3])
    put(arm, hx, blade_top, WHITE)
    hline(arm, hx - 3, hx + 2, hy - 3, HYDRA["Y"])
    put(arm, hx + 2, hy - 3, ORANGE[1])
    rect(arm, hx - 1, hy - 2, hx + 1, hy, HYDRA["G"])
    put(arm, hx - 1, hy - 2, HYDRA["g"])
    put(arm, hx, hy + 1, HYDRA["Y"])
    outline(arm, HYDRA["O"])
    img.alpha_composite(arm)
    stamp(img, x - 8, top, HYDRA_FRONT, HYDRA)
    return hx, blade_top


PERSON = (  # a townsperson cheering, both arms up
    "s.......s",
    "s..hhh..s",
    "c.hhhhh.c",
    "c.sesesc.",
    ".csssssc.",
    "..csmsc..",
    "..ccccc..",
    "..ccccc..",
    "..ccccc..",
    "..ppppp..",
    "..pp.pp..",
    "..ff.ff..",
)


def person(img, x, feet, shirt, pants, skin, hair, style=0, mug=False):
    """A small townsperson cheering, arms up. style: 0 short hair, 1 long
    hair, 2 a sailor's cap, 3 a bun."""
    lay = canvas()
    colours = {"s": skin, "h": hair, "c": shirt, "p": pants, "f": INK[1], "e": INK[0],
               "m": RED[0]}
    x0, y0 = x - 4, feet - len(PERSON) + 1
    stamp(lay, x0, y0, PERSON, colours)
    if style == 1:
        for yy in (3, 4, 5):
            put(lay, x0 + 2, y0 + yy, hair)
            put(lay, x0 + 6, y0 + yy, hair)
    elif style == 2:
        hline(lay, x0 + 2, x0 + 6, y0 + 2, SEA[1])
        hline(lay, x0 + 3, x0 + 5, y0 + 1, WHITE)
        put(lay, x0 + 4, y0, WHITE)
    elif style == 3:
        disc(lay, x0 + 4.5, y0 + 0.5, 1.3, hair)
    if mug:
        rect(lay, x0 + 8, y0 - 2, x0 + 9, y0 - 1, WOOD[2])
        put(lay, x0 + 8, y0 - 3, WHITE)
    outline(lay, INK[0])
    img.alpha_composite(lay)


def gull(img, x, y, flap, big=False):
    """A gull in flight: white with grey wings and dark wing tips."""
    k, w, b = INK[1], GREY[2], WHITE
    if big:
        rows = (("k.......k", ".kw...wk.", "..wbbbw..", "....b...."),
                ("kkwwbwwkk", "...bbb...", "....b...."))[flap]
    else:
        rows = (("k.....k", ".wb.bw.", "...b..."), ("kwb.bwk", "...b..."))[flap]
    colours = {"k": k, "w": w, "b": b}
    stamp(img, x - len(rows[0]) // 2, y, rows, colours)


def dock(img, x0, x1, top, water, posts_every=24):
    """A wooden dock seen from the front: planks on top, a beam along the
    front and posts down into the water."""
    rect(img, x0, top, x1, top + 4, WOOD[2])
    hline(img, x0, x1, top, WOOD[3])
    for x in range(x0, x1 + 1):
        if (x - x0) % 9 == 0:
            for y in range(top + 1, top + 5):
                put(img, x, y, WOOD[1])
        if (x * 7) % 13 == 0:
            put(img, x, top + 2, WOOD[3])
    rect(img, x0, top + 5, x1, top + 8, WOOD[1])
    hline(img, x0, x1, top + 5, WOOD[2])
    hline(img, x0, x1, top + 9, INK[0])
    for px_ in range(x0 + 4, x1 - 2, posts_every):
        rect(img, px_, top + 9, px_ + 3, H - 1, WOOD[1])
        rect(img, px_ + 2, top + 9, px_ + 3, H - 1, WOOD[0])
        put(img, px_, top + 10, WOOD[2])
        for yy in (water, water + 1):
            hline(img, px_ - 1, px_ + 4, yy, SEA[4] if yy == water else SEA[3])


# --- The sea serpent and the whirlpool ---------------------------------------------


def bezier(p0, p1, p2, p3, n):
    pts = []
    for i in range(n + 1):
        t = i / n
        a, b, c, d = (1 - t) ** 3, 3 * (1 - t) ** 2 * t, 3 * (1 - t) * t * t, t ** 3
        pts.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0],
                    a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return pts


WYRM = [JUNGLE[0], JUNGLE[1], JUNGLE[2], SHALLOW[0], SHALLOW[1]]
WYRM_BELLY = [SAND[1], SAND[2], SAND[3]]
WYRM_FIN = [SEA[1], SEA[2], SEA[3]]


def tube(lay, pts, radii, ramp=WYRM, belly=WYRM_BELLY, light=(-0.45, -0.9)):
    """A thick round body along a path, shaded as a tube lit from the top
    left, with a pale belly stripe on its lower side and dark scale spots."""
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    rmax = max(radii)
    px = lay.load()
    for y in range(max(0, int(min(ys) - rmax) - 1), min(H, int(max(ys) + rmax) + 2)):
        for x in range(max(0, int(min(xs) - rmax) - 1), min(W, int(max(xs) + rmax) + 2)):
            best, bi = 1e9, -1
            for i, ((sx, sy), r) in enumerate(zip(pts, radii)):
                d = math.hypot(x + 0.5 - sx, y + 0.5 - sy) / r
                if d < best:
                    best, bi = d, i
            if best > 1.0:
                continue
            sx, sy = pts[bi]
            r = radii[bi]
            ox, oy = (x + 0.5 - sx) / r, (y + 0.5 - sy) / r
            # The path's direction here, to tell the belly side from the back.
            a, b = pts[max(0, bi - 1)], pts[min(len(pts) - 1, bi + 1)]
            tx, ty = b[0] - a[0], b[1] - a[1]
            tl = math.hypot(tx, ty) or 1.0
            side = (ox * -ty + oy * tx) / tl  # > 0: the belly side
            lum = -(ox * light[0] + oy * light[1]) * 0.7 + math.sqrt(max(0, 1 - best)) * 0.5
            if side > 0.35:
                k = int((lum + 0.6) / 1.4 * len(belly))
                c = belly[max(0, min(len(belly) - 1, k))]
            else:
                k = int((lum + 0.45) / 1.3 * len(ramp))
                c = ramp[max(0, min(len(ramp) - 1, k))]
                if bi % 7 == 3 and abs(side + 0.2) < 0.18 and best < 0.8:
                    c = ramp[max(0, ramp.index(c) - 2)]  # a row of dark scales
            px[x, y] = c


def fins(lay, pts, radii, every, size, back=-1):
    """Spiky fins along the back of a tube (back: which side is the back)."""
    for i in range(every // 2, len(pts) - 1, every):
        (ax, ay), (bx, by) = pts[i - 1], pts[i + 1]
        tx, ty = bx - ax, by - ay
        tl = math.hypot(tx, ty) or 1.0
        nx, ny = -ty / tl * back, tx / tl * back
        sx, sy = pts[i]
        r = radii[i]
        base0 = (sx + nx * r * 0.8 - tx / tl * 2.5, sy + ny * r * 0.8 - ty / tl * 2.5)
        base1 = (sx + nx * r * 0.8 + tx / tl * 2.5, sy + ny * r * 0.8 + ty / tl * 2.5)
        tip = (sx + nx * (r + size) - tx / tl * size * 0.8,
               sy + ny * (r + size) - ty / tl * size * 0.8)
        poly(lay, [base0, base1, tip], WYRM_FIN[1])
        line(lay, [base0, tip], WYRM_FIN[2])


def whirlpool(img, cx, cy, rx, ry, arms=3, twist=2.6):
    """A whirlpool seen at an angle: spiral arms of foam round a dark middle,
    fading into the sea at its rim."""
    px = img.load()
    for y in range(max(0, int(cy - ry)), min(H, int(cy + ry) + 1)):
        for x in range(max(0, int(cx - rx)), min(W, int(cx + rx) + 1)):
            nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            r = math.hypot(nx, ny)
            if r > 1.0 or (r > 0.8 and (r - 0.8) / 0.2 > dither(x, y)):
                continue
            s = (math.atan2(ny, nx) / (2 * math.pi) * arms + math.sqrt(r) * twist) % 1.0
            if r < 0.1:
                c = INK[1]
            elif r < 0.2:
                c = SEA[0] if s > 0.2 else INK[2]
            elif s < 0.1:
                c = WHITE if r > 0.45 else SEA[4]
            elif s < 0.22:
                c = SEA[4] if r > 0.45 else SEA[3]
            elif s < 0.55:
                c = SEA[2] if r > 0.5 else SEA[1]
            else:
                c = SEA[1] if r > 0.5 else SEA[0]
            px[x, y] = c


def splash(img, x, y, w, seed):
    """White water thrown up where something big meets the sea."""
    rnd = random.Random(seed)
    for i in range(w):
        dx = i - w / 2
        h = (1 - abs(dx) / (w / 2 + 1)) * rnd.uniform(2, 5)
        for j in range(int(h)):
            put(img, x + dx, y - j, WHITE if j > h / 2 else SEA[4])
        if rnd.random() < 0.3:
            put(img, x + dx, y - h - rnd.randint(1, 3), SEA[5])


# --- The archipelago from above ----------------------------------------------------


def blob(seed, lobes=4):
    """The outline of an island seen from above: a radius for each angle."""
    rnd = random.Random(seed)
    waves_ = [(k, rnd.uniform(0.04, 0.12), rnd.uniform(0, 6.3)) for k in range(2, 2 + lobes)]

    def radius(a):
        return 1.0 + sum(amp * math.sin(k * a + ph) for k, amp, ph in waves_)

    return radius


def in_blob(x, y, cx, cy, rx, ry, radius, grow=0.0):
    nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
    return math.hypot(nx, ny) <= radius(math.atan2(ny, nx)) + grow


def isle_from_above(img, cx, cy, rx, ry, seed, inner):
    """An island seen from above at a slant: pale shallows round a sandy rim
    with a little cliff on the near side, and the inside painted by inner
    (a function given the inside test) on top."""
    radius = blob(seed)
    px = img.load()
    shallow_grow = 0.3
    for y in range(max(0, int(cy - ry * 1.5)), min(H, int(cy + ry * 1.5) + 2)):
        for x in range(max(0, int(cx - rx * 1.5)), min(W, int(cx + rx * 1.5) + 2)):
            if not in_blob(x, y, cx, cy, rx, ry, radius, shallow_grow):
                continue
            if in_blob(x, y, cx, cy, rx, ry, radius):
                if not in_blob(x, y + 2, cx, cy, rx, ry, radius):
                    c = SAND[1] if not in_blob(x, y + 1, cx, cy, rx, ry, radius) else SAND[2]
                else:
                    c = SAND[3]
            elif in_blob(x, y, cx, cy, rx, ry, radius, 0.1):
                c = WHITE if (x + y) % 3 else SEA[5]
            elif in_blob(x, y, cx, cy, rx, ry, radius, 0.2):
                c = SHALLOW[1]
            else:
                c = SHALLOW[0] if dither(x, y) < 0.6 else px[x, y]
            px[x, y] = c

    def inside(x, y, shrink=0.18):
        return in_blob(x, y, cx, cy, rx, ry, radius, -shrink)

    inner(inside)


def grass_inside(img, cx, cy, rx, ry, inside, seed, ramp=GRASS):
    px = img.load()
    rnd = random.Random(seed)
    for y in range(max(0, int(cy - ry * 1.3)), min(H, int(cy + ry * 1.3) + 1)):
        for x in range(max(0, int(cx - rx * 1.3)), min(W, int(cx + rx * 1.3) + 1)):
            if inside(x, y):
                shade = (x - cx) / rx * 0.5 + (y - cy) / ry * 0.6
                c = ramp[3] if shade < -0.45 else (ramp[2] if shade < 0.35 else ramp[1])
                if not inside(x, y + 1):
                    c = ramp[0]
                elif rnd.random() < 0.05:
                    c = ramp[3]
                px[x, y] = c


def canopy(img, cx, cy, rx, ry, inside, seed, count):
    """Round jungle tree tops over an island seen from above."""
    rnd = random.Random(seed)
    crowns = []
    for _ in range(count * 4):
        x, y = cx + rnd.uniform(-rx, rx), cy + rnd.uniform(-ry, ry)
        if inside(x, y, 0.3):
            crowns.append((y, x, rnd.uniform(2.2, 3.6)))
        if len(crowns) >= count:
            break
    crowns.sort()
    for y, x, r in crowns:
        disc(img, x, y + 1, r, JUNGLE[0])
        disc(img, x, y, r, JUNGLE[1])
        disc(img, x - r * 0.3, y - r * 0.35, r * 0.55, JUNGLE[2])
        put(img, x - r * 0.4, y - r * 0.5, GRASS[3])


def tiny_palm(img, x, y):
    put(img, x, y + 1, WOOD[1])
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 0), (-2, 1), (2, 1)):
        put(img, x + dx, y + dy, GRASS[1] if dy > 0 else GRASS[2])
    put(img, x, y - 1, GRASS[3])


def boat_from_above(img, x, y, heading, seed):
    """A tiny sailing boat seen from above with a V of foam behind it
    (heading -1: sailing left, 1: right)."""
    rnd = random.Random(seed)
    for i in range(1, 14):
        spread = i * 0.45
        for s in (-1, 1):
            if rnd.random() < 0.8 - i * 0.04:
                put(img, x - heading * (i + 2), y + 1 + s * spread * 0.5,
                    SEA[5] if i < 6 else SEA[4])
    hline(img, x - 2, x + 2, y + 1, WOOD[1])
    hline(img, x - 1, x + 1, y + 2, WOOD[0])
    poly(img, [(x, y - 4), (x, y), (x + 2 * heading, y)], WHITE)
    put(img, x - heading, y - 1, GREY[2])
    put(img, x, y - 4, GREY[3])


# --- The pictures ------------------------------------------------------------------


def falling_star(img, start, end, width=3.0):
    """A star falling from start to end: a long tail, faint and thin at its
    start, wide and golden near the bright head."""
    (x0, y0), (x1, y1) = start, end
    length = math.hypot(x1 - x0, y1 - y0)
    nx, ny = -(y1 - y0) / length, (x1 - x0) / length
    tail = [PURPLE[1], PURPLE[2], CORAL[1], ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]]
    for i in range(int(length * 2)):
        t = i / (length * 2)
        cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        w = 0.5 + width * t ** 1.5
        k = 0.0
        while k <= w:
            for s in (-1, 1):
                level = t * len(tail) - k / max(w, 0.01) * 2.0
                if level < 0 or (t < 0.25 and t / 0.25 < dither(int(cx), int(cy))):
                    continue
                put(img, cx + nx * k * s, cy + ny * k * s, tail[min(len(tail) - 1, int(level))])
            k += 0.5


def picture_sunstone():
    """Night: a star falls into the calm sea; the lighthouse lamp glows gold."""
    img = canvas()
    hz = 84
    bands(img, [INK[0], INK[1], INK[2], SEA[0]], 0, hz, soft=0.5)
    stars(img, 11, 130, hz - 8, [WHITE, GREY[3], YELLOW[1], GREY[2]], INK[2])
    night = (INK[2], GREY[0], GREY[1])
    for i, (x, y, w) in enumerate(((10, 48, 62), (44, 54, 40), (132, 22, 54), (150, 64, 46))):
        streak(img, x, y, w, night, 3 + i)
    # The Sunstone's glow, behind the lighthouse, and its beams to both sides.
    lx, ly = lamp_point(246, 68, 46)
    glow(img, lx, ly, 46, GLOW_NIGHT, power=1.6)
    beam(img, lx, ly, 180, 7, 200, density=0.45, start=8)
    beam(img, lx, ly, 0, 7, 70, density=0.45, start=8)
    # The calm sea.
    bands(img, [SEA[0], INK[2], INK[1]], hz, H, soft=0.35)
    hline(img, 0, W - 1, hz, SEA[1])
    waves(img, 5, 120, hz + 2, H, [INK[2], SEA[0], SEA[1]], longest=9)
    # The falling star and where it meets the water.
    sx, sy = 112, hz - 1
    falling_star(img, (22, 4), (sx, sy))
    glow(img, sx, sy + 2, 26, [SEA[1], SEA[2], ORANGE[1], YELLOW[0]], power=1.3, squash=0.22)
    glow(img, sx, sy - 2, 9, GLOW_SMALL, power=1.2)
    for i, (dx, h) in enumerate(((-4, 3), (-2, 6), (0, 8), (2, 6), (4, 4), (6, 2))):
        line(img, [(sx + dx, sy), (sx + dx * 1.4, sy - h)], SEA[5] if i % 2 else WHITE)
    for r in (12, 20):
        ImageDraw.Draw(img).arc([sx - r, sy + 1, sx + r, sy + 3 + r // 5], 0, 180, fill=SEA[2])
    twinkle(img, sx, sy - 3, 4, WHITE, YELLOW[1])
    # The lighthouse on its rocky island, and the lamp's light on the water.
    reflection(img, lx, hz + 12, H, 7, [YELLOW[1], YELLOW[0], ORANGE[2], ORANGE[1]], 6)
    rock_isle(img, 196, 296, 66, hz + 10, [INK[0], INK[1], BASALT[1], BASALT[2]], 8,
              grass=(JUNGLE[0], JUNGLE[1]), foam=SEA[1])
    house(img, 222, 70, 9, 6, (INK[2], GREY[0]), (RED[0], RED[1]), YELLOW[0], INK[0])
    lighthouse(img, 246, 68, 46, "night", "lit")
    glow(img, lx, ly, 7, [ORANGE[2], YELLOW[0], YELLOW[1]], power=0.8)
    twinkle(img, lx, ly, 3, WHITE, YELLOW[1])
    return img


def night_tree(img, x, ground, r):
    disc(img, x, ground - r, r, JUNGLE[0])
    disc(img, x - r * 0.3, ground - r * 1.3, r * 0.55, JUNGLE[1])


def picture_corsairs():
    """A stormy night: the corsairs' ship slips into the harbor town."""
    img = canvas()
    hz = 92
    bands(img, [INK[0], INK[1], INK[2]], 0, hz, soft=0.5)
    # The lightning, far out at sea behind the ship, lights the sky round it.
    bolt = [(272, 16), (266, 28), (275, 40), (268, 54), (277, 66), (271, 80), (276, hz)]
    flash(img, 272, 46, 90, 0.9, squash=0.75)
    flash(img, 272, 46, 46, 0.9, squash=0.9)
    storm = (INK[0], INK[1], BASALT[0], BASALT[1], BASALT[2])
    bank(img, [(-10, 22), (30, 34), (64, 20), (100, 32), (140, 18), (186, 30), (226, 16),
               (262, 26), (310, 20)], storm, 20, (0, 1), radius=(7, 14))
    for i, (x, y, w, h) in enumerate(((96, 46, 50, 9), (170, 40, 44, 8))):
        cloud(img, x, y, w, h, storm[1:], 24 + i, light=(1, 1))
    flash(img, 272, 30, 48, 0.9, steps=2, squash=0.6)
    line(img, bolt, PURPLE[3], 3)
    line(img, bolt, WHITE)
    line(img, [(268, 54), (258, 62), (261, 72)], PURPLE[3])
    # The hill and the lighthouse, still shining, above the town.
    lx, ly = lamp_point(32, 47, 28)
    glow(img, lx, ly, 26, GLOW_NIGHT[1:], power=1.6)
    for x in range(0, 162):
        top = 46 + 2 * math.sin(x * 0.12) + max(0, x - 56) * 0.48
        for y in range(int(top), H):
            put(img, x, y, JUNGLE[0] if y - top > 1 else JUNGLE[1])
    lighthouse(img, 32, 47, 28, "night", "lit")
    twinkle(img, lx, ly, 2, WHITE, YELLOW[1])
    # The town: terraces of houses down the slope, most windows lit.
    rnd = random.Random(12)
    roofs = [(RED[0], RED[1]), (PURPLE[0], PURPLE[1]), (SEA[0], SEA[1]), (WOOD[0], WOOD[1])]
    for x, g in ((92, 64), (112, 78), (44, 78), (146, 92)):
        night_tree(img, x, g, 4)
    for ground, xs in ((64, (58, 74)), (78, (54, 68, 82, 98)),
                       (92, (6, 22, 38, 54, 70, 86, 102, 118, 132))):
        for x in xs:
            house(img, x, ground, rnd.choice((10, 11, 12)), rnd.choice((7, 8)), (INK[1], INK[2]),
                  rnd.choice(roofs), YELLOW[0] if rnd.random() < 0.75 else INK[1], INK[0],
                  gable=rnd.random() < 0.6)
    # The quay and the dark, rough sea.
    bands(img, [SEA[0], INK[2], INK[1]], hz, H, soft=0.4)
    rect(img, 0, hz, 160, hz + 3, INK[2])
    hline(img, 0, 160, hz, GREY[0])
    for x in range(0, 160, 6):
        put(img, x, hz + 2, INK[1])
    for x in range(10, 150, 16):  # town lights on the water
        hline(img, x, x + 2, hz + 6, YELLOW[0])
        hline(img, x + 1, x + 2, hz + 9, ORANGE[1])
    waves(img, 7, 170, hz + 5, H, [GREY[0], INK[2], SEA[1], GREY[1]], longest=8)
    rowboat(img, 150, hz + 8, 12, WOOD[0], WOOD[1])
    corsair_ship(img, 200, 110)
    rain(img, 3, 320, [INK[2], GREY[0], SEA[0]], slant=0.5)
    return img


def picture_shards():
    """The lamp is smashed; three golden shards fly to three far islands."""
    img = canvas()
    hz = 80
    bands(img, [INK[0], INK[1], INK[2], SEA[0]], 0, hz + 1, soft=0.5)
    bands(img, [SEA[0], INK[2], INK[1]], hz + 2, H, soft=0.35)
    hline(img, 0, W - 1, hz + 1, SEA[1])
    waves(img, 33, 140, hz + 3, H, [INK[2], SEA[0], SEA[1]], longest=8)
    stars(img, 31, 70, hz - 10, [GREY[2], GREY[3], WHITE], INK[2])
    night = (INK[2], GREY[0], GREY[1])
    for i, (x, y, w) in enumerate(((196, 18, 70), (230, 30, 50), (90, 60, 40))):
        streak(img, x, y, w, night, 30 + i)
    # The three islands far away: jungle, coral and the smoking volcano.
    far_isle(img, 142, hz, 46, 15, "jungle", "night", 41)
    far_isle(img, 206, hz, 50, 9, "coral", "night", 42)
    vx, vy = far_isle(img, 266, hz, 44, 20, "volcano", "night", 43)
    glow(img, vx, vy + 1, 7, [RED[0], RED[1], ORANGE[0]], power=1.2, squash=0.5)
    smoke(img, vx, vy, 44, puffs=7, ramp=(INK[1], BASALT[0], BASALT[1]), drift=0.8)
    # The lighthouse, dark, its lamp just smashed: glass and sparks fly.
    rock_isle(img, 0, 92, 98, 112, [INK[0], INK[1], BASALT[1], BASALT[2]], 34,
              grass=(JUNGLE[0], JUNGLE[1]), foam=SEA[1])
    lx, ly = lamp_point(44, 102, 58)
    lighthouse(img, 44, 102, 58, "night", "broken")
    rnd = random.Random(35)
    for i in range(22):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(5, 16)
        c = rnd.choice([GREY[2], GREY[3], SEA[4], ORANGE[1]])
        put(img, lx + math.cos(a) * d, ly + math.sin(a) * d * 0.8 + d * 0.3, c)
    # The shards: each flies on its own arc from the lamp towards its island.
    flights = [(142, hz - 13, 0.84, 22), (206, hz - 7, 0.7, 30), (266, hz - 22, 0.58, 40)]
    for n, (tx, ty, at, lift) in enumerate(flights):
        ctrl = ((lx + tx) / 2, (ly + ty) / 2 - lift * 2)
        pts = []
        for i in range(161):
            t = i / 160
            pts.append(((1 - t) ** 2 * lx + 2 * (1 - t) * t * ctrl[0] + t * t * tx,
                        (1 - t) ** 2 * ly + 2 * (1 - t) * t * ctrl[1] + t * t * ty))
        head = int(at * 160)
        for i in range(6, head):  # the trail: brighter and denser near the shard
            f = i / head
            c = YELLOW[1] if f > 0.9 else (YELLOW[0] if f > 0.75 else
                                           (ORANGE[2] if f > 0.5 else ORANGE[1]))
            if f > 0.5 or f * 1.6 > dither(i, n * 3):
                put(img, pts[i][0], pts[i][1], c)
        sx, sy = pts[head]
        ddx, ddy = sx - pts[head - 4][0], sy - pts[head - 4][1]
        dl = math.hypot(ddx, ddy) or 1.0
        ddx, ddy = ddx / dl, ddy / dl
        glow(img, sx, sy, 10, [PURPLE[1], ORANGE[0]], power=2.0)
        gem = [(sx + ddx * 7, sy + ddy * 7), (sx - ddy * 3.5, sy + ddx * 3.5),
               (sx - ddx * 6, sy - ddy * 6), (sx + ddy * 3.5, sy - ddx * 3.5)]
        lay = canvas()
        poly(lay, gem, YELLOW[0])
        poly(lay, [gem[0], gem[1], (sx, sy), gem[3]], YELLOW[1])
        poly(lay, [gem[2], gem[3], (sx, sy)], ORANGE[2])
        line(lay, [gem[0], (sx, sy)], WHITE)
        outline(lay, ORANGE[1])
        img.alpha_composite(lay)
        twinkle(img, gem[0][0], gem[0][1], 3, WHITE, YELLOW[1])
        reflection(img, sx, hz + 3, hz + 16, 2, [YELLOW[0], ORANGE[1]], 50 + n, step=3)
    return img


def picture_hero():
    """The morning after: Hydra on the dock looks out at the islands."""
    img = canvas()
    hz = 76
    bands(img, [SEA[3], SEA[4], SEA[5], YELLOW[1]], 0, hz + 1, soft=0.45)
    bands(img, [SEA[3], SEA[2], SEA[1]], hz + 2, H, soft=0.35)
    hline(img, 0, W - 1, hz + 1, SEA[4])
    waves(img, 75, 150, hz + 3, H, [SEA[3], SEA[4], SEA[1]], longest=8)
    # The sun low on the left, a few white clouds.
    flash(img, 64, 26, 30, 0.8)
    disc(img, 64, 26, 8, YELLOW[1])
    disc(img, 63, 25, 6, WHITE)
    white = (GREY[1], GREY[2], GREY[3], WHITE)
    cloud(img, 96, 24, 46, 9, white, 61)
    cloud(img, 6, 14, 34, 6, white, 62)
    # Grey clouds gathering over the islands, heavier further right.
    grey = (BASALT[1], GREY[0], GREY[1], GREY[2])
    for i, (x, y, w, h) in enumerate([(224, hz - 2, 90, 34), (176, hz - 1, 70, 22),
                                      (150, hz, 40, 12), (262, hz - 20, 50, 24)]):
        cloud(img, x, y, w, h, grey, 63 + i)
    far_isle(img, 128, hz, 42, 14, "jungle", "day", 71)
    far_isle(img, 188, hz, 46, 9, "coral", "day", 72)
    vx, vy = far_isle(img, 252, hz, 42, 19, "volcano", "day", 73)
    smoke(img, vx, vy, 74, puffs=6, ramp=(BASALT[1], BASALT[2], GREY[1]), drift=0.9)
    sparkles(img, 76, 30, hz + 3, 100, WHITE, SEA[4], x0=20, x1=110)
    # The lighthouse on its rock, lamp dark after the night.
    rock_isle(img, 4, 70, 60, hz + 6, [BASALT[0], BASALT[1], BASALT[2], GREY[1]], 77,
              grass=(GRASS[1], GRASS[2]), foam=SEA[5])
    lighthouse(img, 36, 62, 40, "day", "dark")
    # Driftwood from the storm.
    hline(img, 92, 101, 92, WOOD[1])
    hline(img, 93, 100, 93, WOOD[0])
    # The dock, a barrel knocked over and a coil of rope, and Hydra.
    dock(img, 0, 196, 104, 118)
    oval(img, 56, 101, 4, 3, WOOD[2])
    hline(img, 53, 59, 101, WOOD[1])
    put(img, 52, 101, WOOD[0])
    for r, c in ((3.5, WOOD[1]), (2.2, SAND[1]), (1.0, WOOD[1])):
        oval(img, 120, 103, r * 1.4, r * 0.7, c)
    hydra_back(img, 170, 106)
    gull(img, 118, 40, 0)
    gull(img, 136, 34, 1)
    gull(img, 212, 22, 0, big=True)
    return img


def picture_wyrm():
    """Thalassor sinks into the whirlpool; the storm breaks, sunbeams pour."""
    img = canvas()
    hz = 70
    bands(img, [SEA[2], SEA[3], SEA[4]], 0, hz, soft=0.4)
    sun = (150, 16)
    flash(img, sun[0], sun[1], 40, 0.9)
    disc(img, sun[0], sun[1], 7, YELLOW[1])
    disc(img, sun[0] - 1, sun[1] - 1, 5, WHITE)
    # The storm clouds, torn open round the sun, their edges lit.
    storm = (INK[1], BASALT[0], BASALT[1], GREY[0], GREY[1], GREY[3])
    bank(img, [(-10, 50), (20, 44), (50, 48), (80, 34), (104, 24), (116, 10), (120, -4)], storm,
         81, (1, 1), radius=(6, 12))
    bank(img, [(182, -4), (188, 12), (200, 24), (226, 32), (256, 28), (284, 42), (310, 38)],
         storm, 82, (-1, 1), radius=(6, 12))
    bright = (BASALT[2], GREY[1], GREY[2], WHITE)
    cloud(img, 112, 40, 22, 5, bright, 83)
    cloud(img, 196, 48, 26, 5, bright, 84)
    bands(img, [SEA[2], SEA[1], SEA[0]], hz, H, soft=0.35)
    hline(img, 0, W - 1, hz, SEA[3])
    waves(img, 81, 160, hz + 2, H, [SEA[3], SEA[2], SEA[4]], longest=8)
    whirlpool(img, 150, 100, 116, 28)
    # Sunbeams fanning down from the gap.
    for ang, spread in ((62, 7), (79, 9), (98, 8), (116, 7), (132, 6)):
        beam(img, sun[0], sun[1], ang, spread, 140, density=0.55, start=12, fade=0.6)
    # Thalassor: the tail sinking left, a coil on the right, the neck rearing
    # from the middle of the whirlpool, the head thrown back.
    lay = canvas()
    tail = bezier((96, 104), (88, 88), (70, 84), (60, 94), 40)
    tube(lay, tail, [6.0 - 4.5 * i / 40 for i in range(41)])
    coil = bezier((198, 106), (206, 78), (240, 74), (248, 104), 60)
    tube(lay, coil, [7.5 - 1.5 * abs(i - 30) / 30 for i in range(61)])
    fins(lay, coil, [7.5] * 61, 8, 5)
    neck = bezier((150, 104), (138, 80), (186, 76), (184, 46), 70)
    radii = [11.0 - 3.5 * i / 70 for i in range(71)]
    fins(lay, neck, radii, 9, 6, back=1)
    tube(lay, neck, radii)
    wyrm_head(lay, 182, 42)
    outline(lay, INK[0])
    img.alpha_composite(lay)
    for x, y, w in ((96, 104, 14), (60, 95, 8), (198, 106, 16), (248, 104, 16), (150, 105, 26)):
        splash(img, x, y, w, x)
    return img


def wyrm_head(lay, x, y, angle=-140):
    """Thalassor's head, thrown back with the jaws wide open and the eyes
    shut. It is drawn in its own frame (u along the snout, v across it,
    towards the jaw) and turned by angle degrees; (x, y) is the middle of the
    skull, where the neck joins."""
    a = math.radians(angle)
    ux, uy = math.cos(a), math.sin(a)
    vx, vy = (-uy, ux) if ux > 0 else (uy, -ux)  # v points down, to the jaw
    light = (-0.45, -0.9)
    opened = math.radians(34)
    co, so = math.cos(opened), math.sin(opened)
    hinge = (2.0, 4.0)

    def world(u, v):
        return x + u * ux + v * vx, y + u * uy + v * vy

    def shade(nu, nv, ramp, lift=0.35):
        wx, wy = nu * ux + nv * vx, nu * uy + nv * vy
        lum = -(wx * light[0] + wy * light[1]) * 0.7 + lift
        return ramp[max(0, min(len(ramp) - 1, int((lum + 0.4) / 1.4 * len(ramp))))]

    # A crest of fins behind the head first, so the head covers their roots.
    for fu, fv, tu, tv in ((-2, -8, -12, -19), (-7, -5, -21, -12), (-9, 0, -23, -2),
                           (-7, 5, -19, 9)):
        pts = [world(fu - 2, fv - 1), world(fu + 3, fv + 1), world(tu, tv)]
        poly(lay, pts, WYRM_FIN[1])
        line(lay, [pts[0], pts[2]], WYRM_FIN[2])
    px = lay.load()
    for py_ in range(max(0, y - 40), min(H, y + 40)):
        for px_ in range(max(0, x - 40), min(W, x + 40)):
            dx, dy = px_ + 0.5 - x, py_ + 0.5 - y
            u, v = dx * ux + dy * uy, dx * vx + dy * vy
            ju, jv = u - hinge[0], v - hinge[1]
            lu, lv = ju * co + jv * so, -ju * so + jv * co  # the jaw, turned shut
            c = None
            ang = math.atan2(jv, ju)
            if -0.05 < ang < opened and 0 < ju < 25:
                c = RED[0] if ju < 13 else RED[1]  # inside the open mouth
                if ju > 7 and abs(ang - opened * 0.55) < 0.1:
                    c = CORAL[1]  # the tongue
            if ((lu - 12) / 13) ** 2 + ((lv - 1) / 3.4) ** 2 <= 1:
                c = shade(0, 1, WYRM_BELLY) if lv > 1.5 else shade(0.2, 0.4, WYRM)
                if lv < -1.2 and lu > 5 and int(lu) % 3 == 0:
                    c = WHITE  # lower teeth
            if (u / 11) ** 2 + ((v + 1) / 9.5) ** 2 <= 1:
                c = shade(u / 11, (v + 1) / 9.5, WYRM)
            elif ((u - 15) / 13) ** 2 + ((v + 1.5) / 5.5) ** 2 <= 1 and v < 3.5:
                c = shade((u - 15) / 13, (v + 1.5) / 5.5, WYRM)
                if v > 2.2 and u > 7 and int(u) % 3 == 1:
                    c = WHITE  # upper teeth
            if c is not None:
                px[px_, py_] = c
    # A bony brow, the shut eye and a nostril.
    for u in range(-1, 9):
        put(lay, *world(u, -7.2 + abs(u - 4) * 0.2), WYRM[4])
    for u, v in ((2, -4), (3, -3.3), (4, -3.1), (5, -3.1), (6, -3.3), (7, -4)):
        put(lay, *world(u, v), INK[0])
    put(lay, *world(25, -4), INK[0])
    put(lay, *world(26, -4), INK[0])


def picture_light():
    """By day the lighthouse shines again over a sparkling sea."""
    img = canvas()
    hz = 80
    bands(img, [SEA[3], SEA[4], SEA[5]], 0, hz + 1, soft=0.45)
    bands(img, [SEA[3], SEA[2], SEA[1]], hz + 2, H, soft=0.35)
    hline(img, 0, W - 1, hz + 1, SEA[4])
    waves(img, 95, 170, hz + 3, H, [SEA[4], SEA[3], SEA[1]], longest=8)
    white = (GREY[1], GREY[2], GREY[3], WHITE)
    for i, (x, y, w, h) in enumerate([(150, 26, 56, 10), (240, 44, 48, 7), (10, 20, 36, 7),
                                      (106, 52, 30, 5)]):
        cloud(img, x, y, w, h, white, 90 + i)
    far_isle(img, 176, hz, 40, 13, "jungle", "day", 91)
    far_isle(img, 226, hz, 40, 7, "coral", "day", 92)
    vx, vy = far_isle(img, 276, hz, 34, 15, "volcano", "day", 93)
    smoke(img, vx, vy, 94, puffs=3, ramp=(GREY[1], GREY[2], GREY[3]), drift=0.6, size=1.5)
    sparkles(img, 96, 60, hz + 3, H, WHITE, SEA[4])
    sailboat(img, 154, 104, 3, (GREY[2], WHITE), (WOOD[1], WOOD[2]), RED[2])
    sailboat(img, 252, 92, 2, (GREY[2], WHITE), (WOOD[1], WOOD[2]), SEA[2])
    # The lighthouse on its rocky island, a cottage at its foot.
    rock_isle(img, 14, 136, 76, hz + 12, [BASALT[0], BASALT[1], BASALT[2], GREY[1]], 97,
              grass=(GRASS[1], GRASS[3]), foam=WHITE)
    house(img, 98, 80, 12, 7, (SAND[2], SAND[4]), (RED[1], RED[2]), SEA[1], WOOD[1])
    lx, ly = lamp_point(70, 78, 56)
    lighthouse(img, 70, 78, 56, "day", "lit")
    # The beam sweeping out over the sea, sparkles where it falls, the lamp's shine.
    beam(img, lx, ly, 19, 14, 300, density=0.7, start=6, fade=0.55)
    beam(img, lx, ly, 19, 5, 300, density=0.6, start=6, fade=0.55)
    sparkles(img, 97, 50, hz + 3, H, WHITE, SEA[5], x0=170, x1=W, big=0.5)
    flash(img, lx, ly, 12, 0.8)
    twinkle(img, lx, ly, 6, WHITE, YELLOW[1])
    for x, y, f, big in ((150, 34, 0, True), (172, 46, 1, False), (34, 42, 1, True),
                         (226, 16, 0, False), (120, 14, 1, False), (268, 24, 1, False)):
        gull(img, x, y, f, big)
    return img


def bunting(img, x0, y0, x1, y1, sag, colours):
    """A string of little triangle flags."""
    for i in range(0, 201):
        t = i / 200
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t + sag * math.sin(math.pi * t)
        put(img, x, y, INK[1])
        if i % 10 == 5:
            c = colours[(i // 10) % len(colours)]
            poly(img, [(x - 2, y + 1), (x + 2, y + 1), (x, y + 5)], c)


def picture_feast():
    """Sunset feast in the town square."""
    img = canvas()
    hz = 76
    bands(img, [PURPLE[0], PURPLE[1], CORAL[0], CORAL[1], ORANGE[1], ORANGE[2]], 0, hz,
          soft=0.45)
    disc(img, 150, hz, 11, YELLOW[0])
    disc(img, 150, hz, 9, YELLOW[1])
    dusk = (PURPLE[1], CORAL[1], ORANGE[2])
    for i, (x, y, w) in enumerate(((60, 18, 70), (176, 26, 64), (110, 40, 40))):
        streak(img, x, y, w, dusk, 101 + i)
    # The sea between the houses, the sun on it and the lighthouse far off.
    bands(img, [CORAL[1], PURPLE[2], PURPLE[1]], hz, 88, soft=0.4)
    reflection(img, 150, hz + 1, 88, 9, [YELLOW[1], YELLOW[0], ORANGE[2]], 103, step=2)
    rock_isle(img, 212, 234, 74, hz + 1, [INK[1], PURPLE[0], PURPLE[1], CORAL[0]], 104)
    lx, ly = lamp_point(223, 76, 14)
    glow(img, lx, ly, 9, [ORANGE[1], ORANGE[2], YELLOW[0], YELLOW[1]], power=1.4)
    lighthouse(img, 223, 76, 14, "dusk", "lit")
    # The square: warm cobbles from the sea wall to the front.
    rect(img, 0, 88, W - 1, H - 1, SAND[2])
    rnd = random.Random(105)
    for y in range(89, H, 4):
        off = (y // 4) % 2 * 3
        for x in range(off, W, 6):
            hline(img, x, x + 4, y + 3, SAND[1])
            put(img, x + 5, y + 1, SAND[1])
            put(img, x + 5, y + 2, SAND[1])
            if rnd.random() < 0.3:
                put(img, x + 1, y + 1, SAND[3])
    hline(img, 0, W - 1, 88, SAND[0])
    rect(img, 0, 86, W - 1, 87, SAND[1])
    # Houses on both sides, lit by the low sun.
    walls = [(CORAL[1], SAND[4]), (PURPLE[2], CORAL[2]), (CORAL[1], SAND[3])]
    roofs = [(RED[0], RED[2]), (SEA[0], SEA[2]), (ORANGE[0], ORANGE[1]), (PURPLE[0], PURPLE[2])]
    flowers = (RED[2], YELLOW[0], CORAL[1])
    for i, (x, w, h) in enumerate([(-4, 24, 36), (22, 18, 28), (42, 20, 20), (92, 14, 12),
                                   (194, 14, 12), (236, 20, 20), (258, 18, 28), (278, 26, 36)]):
        house(img, x, 88, w, h, walls[i % 3], roofs[i % 4], YELLOW[0], WOOD[0], gable=i % 2 == 0,
              flowers=flowers)
    # Bunting and strings of lanterns across the square.
    bunting(img, 8, 30, 292, 30, 12, [RED[2], YELLOW[0], SEA[3], GRASS[3], CORAL[1]])
    colours = [RED[2], YELLOW[0], SHALLOW[1], CORAL[2], ORANGE[2]]
    for (x0, y0, x1, y1, sag) in ((14, 50, 150, 44, 12), (150, 44, 286, 50, 12),
                                  (44, 64, 256, 64, 14)):
        for i in range(0, 141):
            t = i / 140
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t + sag * math.sin(math.pi * t)
            put(img, x, y, INK[1])
            if i % 12 == 6:
                c = colours[(i // 12 + int(x0)) % len(colours)]
                flash(img, x, y + 3, 6, 0.6)
                rect(img, int(x) - 1, int(y) + 1, int(x) + 1, int(y) + 4, c)
                put(img, int(x), int(y) + 2, YELLOW[1])
    # Long tables with food, and townsfolk cheering behind and round them.
    folk = random.Random(106)
    shirts = [RED[2], SEA[2], GRASS[2], YELLOW[0], CORAL[1], PURPLE[2], SHALLOW[0], ORANGE[1],
              WHITE]
    hairs = [WOOD[0], WOOD[1], ORANGE[0], YELLOW[0], INK[0], GREY[3], RED[1]]
    pants = [SEA[0], WOOD[1], INK[2], GREY[0]]

    def someone(x, feet):
        person(img, x, feet, folk.choice(shirts), folk.choice(pants), folk.choice(SKINS),
               folk.choice(hairs), folk.choice((0, 0, 1, 1, 2, 3)), mug=folk.random() < 0.3)

    for x in list(range(40, 124, 14)) + list(range(182, 266, 14)):
        someone(x + folk.randint(-1, 1), 107 + folk.randint(-1, 0))
    for x0 in (30, 174):
        rect(img, x0, 104, x0 + 96, 107, WHITE)
        for k in range(x0, x0 + 97, 4):  # a checked cloth
            rect(img, k, 106, k + 1, 107, RED[2])
        rect(img, x0, 108, x0 + 96, 109, WOOD[1])
        for lx_ in (x0 + 4, x0 + 90):
            rect(img, lx_, 110, lx_ + 1, 118, WOOD[0])
        for k in range(x0 + 6, x0 + 92, 9):  # bread, fruit, fish and pies
            kind = (k // 9) % 4
            if kind == 0:
                oval(img, k + 2, 103, 3, 1.6, SAND[1])
                hline(img, k + 1, k + 3, 102, SAND[3])
            elif kind == 1:
                for dx, c in ((0, RED[2]), (2, ORANGE[1]), (1, YELLOW[0])):
                    disc(img, k + dx + 1, 103 - (dx == 1), 1.2, c)
            elif kind == 2:
                oval(img, k + 3, 103, 4, 1.4, SEA[3])
                put(img, k + 7, 102, SEA[2])
                put(img, k + 7, 104, SEA[2])
            else:
                oval(img, k + 2, 103, 3, 1.8, WOOD[3])
                hline(img, k + 1, k + 3, 102, SAND[2])
    for x, feet in ((150, 113), (136, 122), (164, 123), (16, 124), (290, 124), (108, 128),
                    (196, 128), (60, 128), (240, 128)):
        someone(x, feet)
    return img


def picture_hero_sunset():
    """Hydra raises a sword on the dock at sunset, the sun right behind."""
    img = canvas()
    hz = 80
    bands(img, [PURPLE[0], PURPLE[1], CORAL[0], CORAL[1], ORANGE[1], ORANGE[2], YELLOW[0]], 0,
          hz + 1, soft=0.45)
    sun = (158, hz)
    glow(img, sun[0], sun[1] - 2, 32, [ORANGE[2], YELLOW[0]], power=1.3)
    disc(img, sun[0], sun[1], 16, YELLOW[0])
    disc(img, sun[0], sun[1], 14, YELLOW[1])
    dusk = (PURPLE[1], CORAL[1], ORANGE[2])
    for i, (x, y, w) in enumerate(((10, 24, 90), (60, 34, 50), (210, 20, 80), (236, 44, 50),
                                   (120, 12, 50))):
        streak(img, x, y, w, dusk, 110 + i)
    far_isle(img, 40, hz, 46, 14, "jungle", "dusk", 111)
    far_isle(img, 98, hz, 40, 8, "coral", "dusk", 112)
    far_isle(img, 272, hz, 38, 17, "volcano", "dusk", 113)
    bands(img, [CORAL[1], PURPLE[2], PURPLE[1], SEA[1], SEA[0]], hz + 2, H, soft=0.4)
    hline(img, 0, W - 1, hz + 1, CORAL[2])
    reflection(img, sun[0], hz + 2, H, 14, [YELLOW[1], YELLOW[0], ORANGE[2], ORANGE[1]], 114,
               widen=True)
    waves(img, 115, 120, hz + 3, H, [CORAL[1], PURPLE[2], CORAL[2]], longest=8)
    sailboat(img, 92, 96, 3, (CORAL[1], SAND[4]), (WOOD[0], WOOD[1]), RED[2])
    sailboat(img, 236, 90, 2, (CORAL[1], SAND[4]), (WOOD[0], WOOD[1]), YELLOW[0])
    rowboat(img, 40, 102, 14, WOOD[1], WOOD[2])
    # The dock with two lamps, and Hydra in the middle with the sword held high.
    dock(img, 0, W - 1, 112, 123, posts_every=30)
    for x in (44, 256):
        rect(img, x, 92, x + 1, 111, WOOD[0])
        rect(img, x - 1, 88, x + 2, 91, INK[1])
        glow(img, x + 1, 90, 7, [ORANGE[1], ORANGE[2], YELLOW[0]], power=1.0)
        rect(img, x, 89, x + 1, 90, WHITE)
    for x in (94, 208):  # bollards
        rect(img, x, 108, x + 4, 112, INK[1])
        hline(img, x, x + 4, 108, GREY[0])
        hline(img, x - 1, x + 5, 107, INK[1])
    tip = hydra_sword_up(img, 150, 114)
    twinkle(img, tip[0], tip[1] - 1, 5, WHITE, YELLOW[1])
    return img


def picture_new_dawn():
    """The archipelago from above at dawn; a new star on the horizon."""
    img = canvas()
    hz = 24
    bands(img, [PURPLE[2], PURPLE[3], CORAL[2], SAND[4]], 0, hz, soft=0.5)
    flash(img, 70, hz, 30, 0.9, squash=0.5)
    disc(img, 70, hz, 7, YELLOW[1])
    disc(img, 70, hz, 5, WHITE)
    dawn = (CORAL[1], CORAL[2], SAND[4])
    for i, (x, y, w) in enumerate(((130, 12, 60), (8, 8, 40), (196, 6, 44))):
        streak(img, x, y, w, dawn, 121 + i)
    # The new star, tiny, just above the far horizon.
    glow(img, 262, 15, 6, [PURPLE[3], GREY[3]], power=1.0)
    twinkle(img, 262, 15, 3, WHITE, YELLOW[1])
    # The sea, pale where the dawn shines on it, deep blue nearer.
    bands(img, [SEA[4], SEA[3], SEA[2], SEA[2], SEA[1]], hz, H, soft=0.45)
    hline(img, 0, W - 1, hz, SAND[4])
    reflection(img, 70, hz + 1, hz + 22, 10, [WHITE, YELLOW[1], SEA[5]], 123, step=2)
    waves(img, 124, 160, hz + 2, H, [SEA[3], SEA[4], SEA[1]], longest=6)
    # Far away, Ember Isle, quiet now.
    far_isle(img, 174, hz + 6, 30, 9, "volcano", "day", 125)

    def verdant(inside):  # Verdant Isle: deep jungle round an old temple
        grass_inside(img, 236, 58, 44, 17, inside, 127, ramp=GRASS)
        canopy(img, 236, 58, 44, 17, inside, 128, 34)
        rect(img, 245, 51, 251, 55, GREY[1])
        hline(img, 245, 251, 50, GREY[3])
        rect(img, 247, 48, 249, 49, GREY[2])
        put(img, 248, 54, INK[1])
        put(img, 248, 55, INK[1])

    isle_from_above(img, 236, 58, 44, 17, 129, verdant)

    def coral(inside):  # Coral Isle: white sand and reefs
        rnd = random.Random(130)
        for _ in range(40):
            x, y = 214 + rnd.uniform(-44, 44), 106 + rnd.uniform(-14, 14)
            if not inside(x, y, -0.25) and inside(x, y, -0.5):
                put(img, x, y, rnd.choice([CORAL[1], CORAL[2], CORAL[0]]))
        for x, y in ((204, 102), (216, 100), (228, 104)):
            tiny_palm(img, x, y)

    isle_from_above(img, 214, 106, 34, 11, 131, coral)

    def hearth(inside):  # Hearth Isle: Sunhaven, the farm and the Great Lighthouse
        grass_inside(img, 88, 88, 62, 24, inside, 132)
        rnd = random.Random(133)
        for row in range(5):  # the farm's rows
            hline(img, 42, 62, 92 + row * 2, WOOD[2] if row % 2 else GRASS[3])
        rect(img, 64, 90, 67, 92, SAND[4])
        hline(img, 64, 67, 89, RED[2])
        roofs = [(RED[1], RED[2]), (ORANGE[0], ORANGE[1]), (SEA[1], SEA[2]), (CORAL[0], CORAL[1])]
        for y in range(76, 92, 5):  # the town: roofs in rows along little streets
            for x in range(78 + (y // 5) % 2 * 3, 116, 6):
                if (x - 98) ** 2 / 400 + (y - 84) ** 2 / 64 > 1 or rnd.random() < 0.2:
                    continue
                dark, light = rnd.choice(roofs)
                rect(img, x, y, x + 3, y, light)
                rect(img, x, y + 1, x + 3, y + 1, dark)
                hline(img, x, x + 3, y + 2, SAND[4])
        for x, y in ((60, 76), (126, 80), (120, 98), (52, 104), (70, 102), (40, 84)):
            tiny_palm(img, x, y)
        # The docks, with boats tied up.
        for x, y0, y1 in ((101, 106, 115), (112, 105, 113)):
            rect(img, x, y0, x + 2, y1, WOOD[2])
            rect(img, x + 2, y0, x + 2, y1, WOOD[1])
            hline(img, x, x + 2, y1 + 1, WOOD[0])
        for x, y in ((97, 112), (117, 110)):
            rect(img, x, y, x + 2, y + 1, WOOD[1])
            put(img, x + 1, y, WHITE)
        # The Great Lighthouse on its point, its beam reaching out to sea.
        beam(img, 137, 68, -12, 12, 90, density=0.55, start=3)
        rect(img, 135, 70, 139, 83, WHITE)
        rect(img, 138, 70, 139, 83, GREY[2])
        for y in (73, 78):
            hline(img, 135, 139, y, RED[2])
            hline(img, 138, 139, y, RED[1])
        hline(img, 134, 140, 69, INK[1])
        rect(img, 136, 66, 138, 68, YELLOW[1])
        hline(img, 135, 139, 65, RED[2])
        put(img, 137, 64, RED[1])
        twinkle(img, 137, 67, 3, WHITE, YELLOW[1])

    isle_from_above(img, 88, 88, 62, 24, 134, hearth)
    # Boats sailing between the islands.
    for i, (x, y, d) in enumerate(((160, 70, 1), (178, 92, -1), (40, 48, 1), (140, 118, 1),
                                   (272, 98, -1), (118, 44, -1))):
        boat_from_above(img, x, y, d, 140 + i)
    sparkles(img, 141, 40, hz + 2, H, WHITE, SEA[4], big=0.2)
    gull(img, 128, 34, 0)
    gull(img, 140, 30, 1)
    return img


# --- Saving ------------------------------------------------------------------------


def load_palette():
    colours = set()
    with open(PALETTE_FILE, encoding="utf-8") as f:
        for text in f:
            parts = text.split()
            if len(parts) >= 3 and all(p.isdigit() for p in parts[:3]):
                colours.add(tuple(int(p) for p in parts[:3]) + (255,))
    return colours


def check_palette(name, img, palette):
    """Stops with an error if any pixel is see-through or not a palette colour."""
    off = {c for _, c in img.getcolors(W * H) if c not in palette}
    if off:
        sample = ", ".join("#%02x%02x%02x/%d" % c for c in sorted(off)[:6])
        raise SystemExit("%s: %d colours not in the palette: %s" % (name, len(off), sample))


PICTURES = (
    ("isle_story_01_sunstone.png", picture_sunstone),
    ("isle_story_02_corsairs.png", picture_corsairs),
    ("isle_story_03_shards.png", picture_shards),
    ("isle_story_04_hero.png", picture_hero),
    ("isle_ending_01_wyrm.png", picture_wyrm),
    ("isle_ending_02_light.png", picture_light),
    ("isle_ending_03_feast.png", picture_feast),
    ("isle_ending_04_hero.png", picture_hero_sunset),
    ("isle_ending_05_new_dawn.png", picture_new_dawn),
)


def main():
    for rows in (HYDRA_BACK, HYDRA_FRONT, PERSON):
        assert len({len(r) for r in rows}) == 1, "a picture row has the wrong length"
    palette = load_palette()
    os.makedirs(OUT, exist_ok=True)
    for name, draw in PICTURES:
        img = draw()
        check_palette(name, img, palette)
        img.save(os.path.join(OUT, name))
        print("wrote", os.path.join("assets", "ui", "menus", name))


if __name__ == "__main__":
    main()
