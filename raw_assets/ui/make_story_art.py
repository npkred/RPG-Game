"""Draws the pictures of the opening story (shown after NEW GAME) and of
the ending (shown after the Overmind falls, before the victory screen).

Run from the project folder:  python3 raw_assets/ui/make_story_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/ui/menus/story_01_kingdom.png   the kingdom at peace: a castle on a
                                         hill, the village, the sea
  assets/ui/menus/story_02_star.png      the same land at night, and a green
                                         star falling towards the shore
  assets/ui/menus/story_03_invasion.png  purple fields, crystals, crystal
                                         walkers and their ship in the sky
  assets/ui/menus/story_04_hero.png      dawn over the village; the hero on
                                         the road, looking at the purple east
  assets/ui/menus/ending_01_fall.png     dusk: the burning ship falls into the
                                         sea while the hero watches from a cliff
  assets/ui/menus/ending_02_home.png     green fields again; the knights walk
                                         home up the road to the village
  assets/ui/menus/ending_03_feast.png    night: a feast in the village, a
                                         bonfire, lanterns and long tables
  assets/ui/menus/ending_04_knighted.png Elder Wren knights the kneeling hero
                                         before the castle, knights and people
  assets/ui/menus/ending_05_second_star.png  the calm kingdom at night; far
                                         away, a second green star blinks

Each picture is 300 x 130 pixels. The game shows them twice as big, so one
pixel here is a 2 x 2 block on the screen, like the menu text.
"""

import math
import random
import sys

from PIL import Image, ImageDraw

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUT = ROOT + "assets/ui/menus/"
W, H = 300, 130
HORIZON = 82  # where the sea meets the sky
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def rgb(hex_text):
    h = hex_text.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def sky(img, stops, bottom):
    """A sky that runs through the colours in stops, in steps with a dither
    between them (the old pixel-art way of shading)."""
    bands = len(stops) - 1
    for y in range(bottom):
        f = y / max(1, bottom - 1) * bands
        i = min(int(f), bands - 1)
        t = f - i
        for x in range(img.width):
            level = (BAYER[y % 4][x % 4] + 0.5) / 16.0
            # Four flat steps per band, dithered from one to the next.
            step = math.floor(t * 4 + level) / 4.0
            img.putpixel((x, y), mix(stops[i], stops[i + 1], min(step, 1.0)))


def stars(img, count, seed, bottom, colors):
    rnd = random.Random(seed)
    for _ in range(count):
        x, y = rnd.randrange(img.width), rnd.randrange(bottom)
        color = rnd.choice(colors)
        put(img, x, y, color)
        if rnd.random() < 0.12:  # a few bright ones, with a little cross
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                put(img, x + dx, y + dy, mix(color, (0, 0, 0), 0.45))


def disc(img, cx, cy, r, color, shade=None):
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= r + 0.3:
                c = color
                if shade is not None and (x - cx) + (y - cy) > r * 0.6:
                    c = shade
                put(img, x, y, c)


def cloud(img, x, y, w, color, shade):
    """A puffy cloud: a row of bumps on a flat bottom."""
    d = ImageDraw.Draw(img)
    bumps = max(2, w // 9)
    for i in range(bumps):
        bx = x + i * w // bumps
        r = 4 + (i * 7 + w) % 4
        d.ellipse([bx, y - r, bx + 2 * r, y + r], fill=color)
    d.rectangle([x + 2, y, x + w + 4, y + 3], fill=color)
    d.line([x + 3, y + 4, x + w + 3, y + 4], fill=shade)


def sea(img, top, colors, glint, seed):
    rnd = random.Random(seed)
    for y in range(top, img.height):
        depth = (y - top) / max(1, img.height - top)
        c = colors[min(len(colors) - 1, int(depth * len(colors)))]
        for x in range(img.width):
            img.putpixel((x, y), c)
    for _ in range(70):  # little wave lines
        x, y = rnd.randrange(img.width), rnd.randrange(top + 2, img.height)
        for i in range(rnd.randrange(2, 6)):
            put(img, x + i, y, glint)


def land(img, base, amp, waves, color, top_color, right_edge=None):
    """A hill line from the left edge; below it the ground. right_edge: the
    land slopes down to nothing there (where the sea starts)."""
    for x in range(img.width):
        y = base
        for a, f, p in waves:
            y += amp * a * math.sin(x * f + p)
        if right_edge is not None and x > right_edge - 30:
            y += (x - (right_edge - 30)) ** 2 / 14.0
        y = int(y)
        for yy in range(max(0, y), img.height):
            put(img, x, yy, top_color if yy - y < 2 else color)


def ridge(x, base, amp, waves, right_edge=None):
    y = base
    for a, f, p in waves:
        y += amp * a * math.sin(x * f + p)
    if right_edge is not None and x > right_edge - 30:
        y += (x - (right_edge - 30)) ** 2 / 14.0
    return int(y)


def castle(img, x, ground, stone, dark, roof, window, flag):
    """A small castle: a keep with two towers, battlements and a gate."""
    d = ImageDraw.Draw(img)
    # Walls and keep.
    d.rectangle([x - 18, ground - 12, x + 18, ground], fill=stone)
    d.rectangle([x - 8, ground - 22, x + 8, ground - 12], fill=stone)
    for bx in range(x - 18, x + 19, 4):  # battlements
        d.rectangle([bx, ground - 14, bx + 1, ground - 13], fill=stone)
    for bx in range(x - 8, x + 9, 4):
        d.rectangle([bx, ground - 24, bx + 1, ground - 23], fill=stone)
    # Towers with pointed roofs and flags.
    for tx in (x - 20, x + 16):
        d.rectangle([tx, ground - 26, tx + 4, ground], fill=stone)
        d.line([tx + 4, ground - 26, tx + 4, ground], fill=dark)
        d.polygon([(tx - 1, ground - 26), (tx + 5, ground - 26), (tx + 2, ground - 33)], fill=roof)
        d.line([tx + 2, ground - 37, tx + 2, ground - 33], fill=dark)
        d.rectangle([tx + 3, ground - 37, tx + 5, ground - 36], fill=flag)
        put(img, tx + 2, ground - 20, window)
    d.line([x + 8, ground - 22, x + 8, ground - 12], fill=dark)
    d.line([x + 18, ground - 12, x + 18, ground], fill=dark)
    # Gate and windows.
    d.rectangle([x - 3, ground - 7, x + 3, ground], fill=dark)
    d.rectangle([x - 2, ground - 8, x + 2, ground - 8], fill=dark)
    for wx in (x - 4, x + 3):
        put(img, wx, ground - 18, window)
    for wx in (x - 13, x + 12):
        put(img, wx, ground - 8, window)


def house(img, x, ground, wall, wall_dark, roof, roof_dark, window, w=12):
    d = ImageDraw.Draw(img)
    d.rectangle([x, ground - 7, x + w, ground], fill=wall)
    d.line([x + w, ground - 7, x + w, ground], fill=wall_dark)
    d.polygon([(x - 2, ground - 7), (x + w + 2, ground - 7), (x + w // 2, ground - 13)], fill=roof)
    d.line([x + w // 2, ground - 13, x + w + 2, ground - 7], fill=roof_dark)
    d.rectangle([x + 2, ground - 5, x + 3, ground - 4], fill=window)
    d.rectangle([x + w - 4, ground - 4, x + w - 3, ground], fill=wall_dark)  # door


def tree(img, x, ground, leaf, leaf_dark, trunk, size=6):
    d = ImageDraw.Draw(img)
    d.rectangle([x - 1, ground - size, x, ground], fill=trunk)
    d.ellipse([x - size, ground - size * 2 - 3, x + size, ground - size + 1], fill=leaf)
    d.ellipse([x - size + 3, ground - size * 2 + 1, x + size, ground - size + 1], fill=leaf_dark)
    d.ellipse([x - size + 1, ground - size * 2 - 3, x + size - 3, ground - size - 2], fill=leaf)


def flowers(img, seed, top, colors, count):
    rnd = random.Random(seed)
    for _ in range(count):
        x, y = rnd.randrange(img.width), rnd.randrange(top, img.height)
        if img.getpixel((x, y))[1] > img.getpixel((x, y))[2]:  # only on green
            put(img, x, y, rnd.choice(colors))


def path(img, points, color, edge):
    d = ImageDraw.Draw(img)
    for i in range(len(points) - 1):
        (x0, y0, w0), (x1, y1, w1) = points[i], points[i + 1]
        d.polygon([(x0 - w0, y0), (x0 + w0, y0), (x1 + w1, y1), (x1 - w1, y1)], fill=color)
    for i in range(len(points) - 1):
        (x0, y0, w0), (x1, y1, w1) = points[i], points[i + 1]
        d.line([x0 - w0, y0, x1 - w1, y1], fill=edge)
        d.line([x0 + w0, y0, x1 + w1, y1], fill=edge)


HILLS = [(1.0, 0.021, 0.4), (0.5, 0.053, 1.9)]
NEAR = [(1.0, 0.017, 2.6), (0.4, 0.061, 0.3)]
SHORE = 238  # where the near land meets the sea


def kingdom(img, pal, lit):
    """The land of pictures 1 and 2: far hills with the castle, the sea on
    the right, a near hill with the village, trees and a path."""
    sea(img, HORIZON, pal["sea"], pal["glint"], 5)
    land(img, 64, 6, HILLS, pal["far"], pal["far_top"], right_edge=SHORE - 10)
    cx = 128
    castle(img, cx, ridge(cx, 64, 6, HILLS) + 2, pal["stone"], pal["stone_dark"], pal["roof"],
           pal["window"] if lit else pal["stone_dark"], pal["flag"])
    land(img, 92, 7, NEAR, pal["near"], pal["near_top"], right_edge=SHORE + 25)
    # A sandy shore where the near land meets the sea.
    for x in range(SHORE - 8, W):
        top = ridge(x, 92, 7, NEAR, right_edge=SHORE + 25)
        for y in range(max(top, HORIZON), min(top + 3, H)):
            put(img, x, y, pal["sand"])
    for i, hx in enumerate([30, 48, 70, 92]):
        g = ridge(hx + 6, 92, 7, NEAR) + 2
        house(img, hx, g, pal["wall"], pal["wall_dark"], pal["house_roof"][i % 2],
              pal["roof_dark"], pal["window"] if lit else pal["wall_dark"])
    for tx, s in [(12, 7), (114, 6), (160, 8), (180, 6), (204, 7)]:
        tree(img, tx, ridge(tx, 92, 7, NEAR) + 3, pal["leaf"], pal["leaf_dark"], pal["trunk"], s)
    path(img, [(150, H, 16), (138, 112, 7), (110, 100, 3)], pal["path"], pal["path_edge"])
    flowers(img, 9, 96, pal["flowers"], 160)


DAY = {
    "sky": [rgb("#4f8fe0"), rgb("#7fb5f0"), rgb("#c9e6f7")],
    "sea": [rgb("#3f7fd0"), rgb("#356fbf"), rgb("#2c5ea8")], "glint": rgb("#bfe4ff"),
    "far": rgb("#5d9a78"), "far_top": rgb("#7cb98e"),
    "near": rgb("#3f8a3c"), "near_top": rgb("#69b34f"),
    "stone": rgb("#b8b4c4"), "stone_dark": rgb("#7c7890"), "roof": rgb("#3b5bbf"),
    "window": rgb("#2a2838"), "flag": rgb("#e04848"),
    "wall": rgb("#e8d8b0"), "wall_dark": rgb("#a8906a"),
    "house_roof": [rgb("#c8503c"), rgb("#8a5a3a")], "roof_dark": rgb("#7a2c26"),
    "leaf": rgb("#2f7a35"), "leaf_dark": rgb("#225c2a"), "trunk": rgb("#6a4428"),
    "path": rgb("#d8bf88"), "path_edge": rgb("#b39a66"), "sand": rgb("#ead9a0"),
    "flowers": [rgb("#ffe066"), rgb("#ff8ab0"), rgb("#ffffff")],
}

NIGHT = {
    "sky": [rgb("#0b0b26"), rgb("#18183e"), rgb("#2c2458")],
    "sea": [rgb("#1a2450"), rgb("#141d44"), rgb("#101638")], "glint": rgb("#5a6ab0"),
    "far": rgb("#1e3442"), "far_top": rgb("#2a4652"),
    "near": rgb("#15301f"), "near_top": rgb("#21452a"),
    "stone": rgb("#4e4c66"), "stone_dark": rgb("#33324a"), "roof": rgb("#26305e"),
    "window": rgb("#ffd060"), "flag": rgb("#7a2a3a"),
    "wall": rgb("#5c5470"), "wall_dark": rgb("#3c3650"),
    "house_roof": [rgb("#5a2c36"), rgb("#4a3430")], "roof_dark": rgb("#36202a"),
    "leaf": rgb("#163a24"), "leaf_dark": rgb("#0f2a1a"), "trunk": rgb("#2c2020"),
    "path": rgb("#4a4458"), "path_edge": rgb("#38324a"), "sand": rgb("#5a5470"),
    "flowers": [rgb("#6a6a9a"), rgb("#7a5a8a")],
}


def falling_star(img, x0, y0, x1, y1, head, trail, glow):
    """A bright head with a long, thinning trail behind it."""
    steps = int(math.hypot(x1 - x0, y1 - y0))
    for i in range(steps):
        t = i / steps
        x = round(x0 + (x1 - x0) * t)
        y = round(y0 + (y1 - y0) * t)
        width = int(t * 2.5)
        color = mix(trail, head, t)
        for w in range(-width, width + 1):
            put(img, x, y + w, color)
        if i % 5 == 0 and t > 0.3:  # sparks falling off the trail
            put(img, x - 2, y + width + 2, glow)
    disc(img, x1, y1, 4, glow)
    disc(img, x1, y1, 2, head)
    for dx, dy in ((7, 0), (-7, 0), (0, 7), (0, -7)):  # a twinkle
        d = ImageDraw.Draw(img)
        d.line([x1, y1, x1 + dx, y1 + dy], fill=glow)


def picture_kingdom():
    img = Image.new("RGBA", (W, H))
    sky(img, DAY["sky"], HORIZON + 4)
    disc(img, 262, 22, 9, rgb("#fff4b0"), rgb("#ffe080"))
    for x, y, w in [(30, 18, 40), (150, 12, 34), (205, 34, 28), (88, 40, 22)]:
        cloud(img, x, y, w, rgb("#ffffff"), rgb("#d6e6f6"))
    kingdom(img, DAY, lit=False)
    return img


def picture_star():
    img = Image.new("RGBA", (W, H))
    sky(img, NIGHT["sky"], HORIZON + 4)
    stars(img, 140, 3, HORIZON, [rgb("#ffffff"), rgb("#c8d0ff"), rgb("#fff0c0")])
    disc(img, 44, 20, 8, rgb("#e8e8d0"), rgb("#b8b8a8"))
    disc(img, 47, 18, 7, NIGHT["sky"][0])  # a crescent moon
    kingdom(img, NIGHT, lit=True)
    falling_star(img, 150, 4, 268, 74, rgb("#e8ffe0"), rgb("#1c4a3a"), rgb("#58ff9a"))
    # Green light on the sea below where it falls.
    for x in range(250, 290):
        for y in range(HORIZON, HORIZON + 6):
            if (x + y) % 3 == 0 and abs(x - 270) < 20 - (y - HORIZON) * 3:
                put(img, x, y, rgb("#3aa86a"))
    return img


def crystal(img, x, ground, height, light, mid, dark):
    d = ImageDraw.Draw(img)
    d.polygon([(x - 3, ground), (x, ground - height), (x + 3, ground)], fill=mid)
    d.polygon([(x, ground), (x, ground - height), (x + 3, ground)], fill=dark)
    d.line([x - 1, ground - 2, x, ground - height + 2], fill=light)


def alien(img, x, ground, light, mid, dark, core):
    """A crystal walker, small: a diamond head with a glowing core, wide
    V-shaped shoulders, a chest narrowing to a point, and shard arms and legs.
    The left side is lit, the right side shaded."""
    d = ImageDraw.Draw(img)
    for side in (-1, 1):
        shade = light if side < 0 else dark
        d.line([x + side * 2, ground - 6, x + side * 2, ground], fill=shade)  # legs
        d.line([x + side * 6, ground - 12, x + side * 6, ground - 6], fill=shade)  # arms
    d.polygon([(x - 7, ground - 14), (x, ground - 10), (x, ground - 5)], fill=light)
    d.polygon([(x + 7, ground - 15), (x, ground - 10), (x, ground - 5)], fill=mid)
    d.polygon([(x, ground - 20), (x - 3, ground - 16), (x, ground - 11)], fill=light)
    d.polygon([(x, ground - 20), (x + 3, ground - 16), (x, ground - 11)], fill=dark)
    put(img, x, ground - 16, core)


def ship(img, cx, cy, hull, hull_dark, dome, light, beam):
    d = ImageDraw.Draw(img)
    # The beam first, so the ship sits on top of it.
    for y in range(cy + 4, H):
        half = 6 + (y - cy) // 3
        for x in range(cx - half, cx + half + 1):
            if (x + y) % 2 == 0 and 0 <= x < W:
                img.putpixel((x, y), mix(img.getpixel((x, y)), beam, 0.45))
    d.ellipse([cx - 40, cy - 6, cx + 40, cy + 8], fill=hull_dark)
    d.ellipse([cx - 40, cy - 8, cx + 40, cy + 5], fill=hull)
    d.ellipse([cx - 16, cy - 18, cx + 16, cy + 2], fill=dome)
    d.ellipse([cx - 10, cy - 15, cx - 2, cy - 9], fill=mix(dome, (255, 255, 255), 0.5))
    for i in range(-3, 4):
        disc(img, cx + i * 10, cy + 1, 1, light)


def picture_invasion():
    img = Image.new("RGBA", (W, H))
    sky(img, [rgb("#1c0f2e"), rgb("#3a1a52"), rgb("#6a2a6a"), rgb("#2a6a5a")], 96)
    stars(img, 50, 11, 50, [rgb("#c0ffe0"), rgb("#ffb0f0")])
    for x, y, w in [(10, 46, 50), (200, 40, 60), (110, 56, 40)]:
        cloud(img, x, y, w, rgb("#4a2a5e"), rgb("#341c46"))
    # The far hills, the castle dark against the glow.
    land(img, 76, 5, HILLS, rgb("#2a1c3e"), rgb("#3a2a52"))
    castle(img, 236, ridge(236, 76, 5, HILLS) + 2, rgb("#3c2c50"), rgb("#2a1c3a"),
           rgb("#2a1c3a"), rgb("#2a1c3a"), rgb("#2a1c3a"))
    ship(img, 120, 26, rgb("#8a90a8"), rgb("#4a4e66"), rgb("#7a3aa8"), rgb("#58ff9a"),
         rgb("#58ff9a"))
    # Corrupted ground: purple with glowing blue cracks.
    land(img, 98, 4, NEAR, rgb("#4a2058"), rgb("#6a2e78"))
    rnd = random.Random(21)
    for _ in range(26):
        x, y = rnd.randrange(W), rnd.randrange(102, H)
        for i in range(rnd.randrange(4, 12)):
            put(img, x + i, y + (i // 3) * rnd.choice((-1, 1)), rgb("#46d8f0"))
    for x, h in [(20, 12), (26, 8), (180, 14), (188, 9), (274, 11), (60, 7)]:
        g = ridge(x, 98, 4, NEAR) + 6
        crystal(img, x, g, h, rgb("#ffd0f0"), rgb("#ff6ac8"), rgb("#b03a8a"))
    for x, h in [(100, 9), (232, 12), (240, 7)]:
        g = ridge(x, 98, 4, NEAR) + 8
        crystal(img, x, g, h, rgb("#d0ffff"), rgb("#46c8f0"), rgb("#2a7ab0"))
    for x, ground in [(140, 118), (156, 122), (210, 116)]:
        alien(img, x, ground, rgb("#ffd0f0"), rgb("#ff6ac8"), rgb("#b03a8a"), rgb("#96ffec"))
    return img


def hero(img, x, ground):
    """The hero, from behind: blue spiky hair, grey armour with a dark
    gunmetal plate over the shoulders, a red cape."""
    d = ImageDraw.Draw(img)
    d.rectangle([x - 2, ground - 3, x - 1, ground], fill=rgb("#3a3a4a"))  # legs
    d.rectangle([x + 1, ground - 3, x + 2, ground], fill=rgb("#3a3a4a"))
    d.rectangle([x - 3, ground - 10, x + 3, ground - 4], fill=rgb("#a8acc0"))  # body
    d.polygon([(x - 3, ground - 10), (x + 3, ground - 10), (x + 4, ground - 3),
               (x - 4, ground - 3)], fill=rgb("#b83a3a"))  # cape
    d.rectangle([x - 4, ground - 10, x + 4, ground - 9], fill=rgb("#4a4e6e"))  # shoulder plate
    d.ellipse([x - 3, ground - 15, x + 3, ground - 9], fill=rgb("#2a4ab8"))  # hair
    for sx in (-3, 0, 3):
        put(img, x + sx, ground - 16, rgb("#2a4ab8"))
    put(img, x + 4, ground - 8, rgb("#d8d8e8"))  # sword hilt over the shoulder
    put(img, x + 4, ground - 9, rgb("#d8d8e8"))


def picture_hero():
    img = Image.new("RGBA", (W, H))
    sky(img, [rgb("#2a2058"), rgb("#8a3a78"), rgb("#ff8a5a"), rgb("#ffd08a")], 92)
    disc(img, 200, 78, 12, rgb("#fff0b0"))  # rising behind the hills
    for x, y, w in [(30, 30, 46), (170, 22, 40), (250, 48, 30)]:
        cloud(img, x, y, w, rgb("#ffb08a"), rgb("#c06a7a"))
    # The east glows purple: the corruption on the horizon.
    land(img, 80, 4, HILLS, rgb("#5a2a6a"), rgb("#8a3a98"))
    rnd = random.Random(31)
    for _ in range(40):
        x = rnd.randrange(150, W)
        y = ridge(x, 80, 4, HILLS) + rnd.randrange(1, 8)
        put(img, x, y, rgb("#46d8f0"))
    # The near hill with the village, in morning light.
    land(img, 96, 5, NEAR, rgb("#3a6a3a"), rgb("#6aa04a"))
    for i, hx in enumerate([14, 34, 58]):
        g = ridge(hx + 6, 96, 5, NEAR) + 2
        house(img, hx, g, rgb("#e8c8a0"), rgb("#a8806a"), [rgb("#c8503c"), rgb("#8a5a3a")][i % 2],
              rgb("#7a2c26"), rgb("#ffd060"))
    for tx, s in [(88, 7), (270, 6), (290, 8)]:
        tree(img, tx, ridge(tx, 96, 5, NEAR) + 3, rgb("#2f6a35"), rgb("#224c2a"),
             rgb("#5a3a28"), s)
    path(img, [(120, H, 14), (150, 112, 6), (196, 99, 2)], rgb("#d8b080"), rgb("#a8805a"))
    flowers(img, 12, 100, [rgb("#ffe066"), rgb("#ff8ab0")], 120)
    hero(img, 138, 120)
    return img


# --- The ending (shown after the Overmind falls) ----------------------------


def ship_alone(img, cx, cy, hull, hull_dark, dome, light):
    """The ship of picture 3 without its beam, on its own layer."""
    d = ImageDraw.Draw(img)
    d.ellipse([cx - 40, cy - 6, cx + 40, cy + 8], fill=hull_dark)
    d.ellipse([cx - 40, cy - 8, cx + 40, cy + 5], fill=hull)
    d.ellipse([cx - 16, cy - 18, cx + 16, cy + 2], fill=dome)
    d.ellipse([cx - 10, cy - 15, cx - 2, cy - 9], fill=mix(dome, (255, 255, 255), 0.5))
    for i in range(-3, 4):
        disc(img, cx + i * 10, cy + 1, 1, light)


def smoke(img, points, seed):
    """Dark puffs along a line, bigger and paler further back."""
    rnd = random.Random(seed)
    for i, (x, y) in enumerate(points):
        r = 3 + i // 2
        shade = mix(rgb("#2a2030"), rgb("#6a5a6a"), min(1.0, i / len(points)))
        disc(img, x + rnd.randrange(-2, 3), y + rnd.randrange(-2, 3), r, shade)


def flames(img, x, y, size, seed):
    rnd = random.Random(seed)
    for _ in range(size * 3):
        fx, fy = x + rnd.randrange(-size, size + 1), y + rnd.randrange(-size, size // 2 + 1)
        disc(img, fx, fy, rnd.randrange(1, 3), rnd.choice([rgb("#ffd060"), rgb("#ff8a3a"),
                                                           rgb("#e04828")]))


def picture_fall():
    """Dusk: the burning mothership falls into the sea off the shore."""
    img = Image.new("RGBA", (W, H))
    sky(img, [rgb("#2a1a48"), rgb("#7a3a6a"), rgb("#e0704a"), rgb("#ffc070")], HORIZON + 4)
    disc(img, 136, HORIZON, 10, rgb("#fff0b0"))  # the sun going down into the sea
    for x, y, w in [(110, 26, 44), (230, 16, 36)]:
        cloud(img, x, y, w, rgb("#c06a7a"), rgb("#8a4a6a"))
    sea(img, HORIZON, [rgb("#5a4a8a"), rgb("#3a3a7a"), rgb("#2a2a60")], rgb("#ffb08a"), 8)
    for i in range(1, 12):  # the sun's path on the water
        w = 12 - i
        put_row = HORIZON + i * 4
        for x in range(136 - w, 136 + w, 2):
            put(img, x + i % 2, put_row, rgb("#ffd890"))
    # The shore and its cliff on the left, dark against the sunset.
    land(img, 88, 6, NEAR, rgb("#2a2a3a"), rgb("#3a3a4a"), right_edge=110)
    smoke(img, [(206 - i * 6, 58 - i * 5) for i in range(11)], 4)
    layer = Image.new("RGBA", (W, H))
    ship_alone(layer, 210, 66, rgb("#8a90a8"), rgb("#4a4e66"), rgb("#7a3aa8"), rgb("#ff8a3a"))
    layer = layer.rotate(-24, resample=Image.NEAREST, center=(210, 66))
    img.alpha_composite(layer)
    flames(img, 200, 62, 9, 6)
    flames(img, 226, 74, 6, 7)
    # Where it hits the water: a big white splash and rings on the sea.
    d = ImageDraw.Draw(img)
    for i in range(9):
        x = 222 + i * 4 - 16
        top = HORIZON - 8 - (8 - abs(i - 4) * 2)
        d.line([x, HORIZON + 2, x + (i - 4), top], fill=rgb("#f0f4ff"))
    for r in (14, 24, 34):
        d.arc([222 - r, HORIZON + 2 - r // 6, 222 + r, HORIZON + 4 + r // 6], 0, 180,
              fill=rgb("#c8c0e8"))
    hero(img, 52, ridge(52, 88, 6, NEAR, right_edge=110) + 1)  # watching from the cliff
    return img


def knight_small(img, x, ground, tabard, helmet=True, spear=False):
    """A knight seen from the front, small: steel armour, a coloured tabard."""
    d = ImageDraw.Draw(img)
    d.rectangle([x - 2, ground - 3, x - 1, ground], fill=rgb("#4a4a5a"))
    d.rectangle([x + 1, ground - 3, x + 2, ground], fill=rgb("#4a4a5a"))
    d.rectangle([x - 3, ground - 10, x + 3, ground - 4], fill=rgb("#b8bccc"))
    d.rectangle([x - 2, ground - 9, x + 2, ground - 4], fill=tabard)
    d.ellipse([x - 3, ground - 15, x + 3, ground - 9],
              fill=rgb("#c8ccdc") if helmet else rgb("#e8b890"))
    if helmet:
        d.line([x - 1, ground - 12, x + 1, ground - 12], fill=rgb("#3a3a4a"))
    else:
        put(img, x - 1, ground - 12, rgb("#2a2020"))
        put(img, x + 1, ground - 12, rgb("#2a2020"))
    if spear:
        d.line([x + 5, ground, x + 5, ground - 19], fill=rgb("#8a5a3a"))
        put(img, x + 5, ground - 20, rgb("#e8e8f0"))
    else:
        d.line([x + 4, ground - 3, x + 4, ground - 9], fill=rgb("#e8e8f0"))


TABARDS = [rgb("#c83a48"), rgb("#3a5ac8"), rgb("#3a9a5a"), rgb("#d8a83a"), rgb("#8a4ab0"),
           rgb("#c83a48")]


def picture_home():
    """Morning: the fields are green again and the knights walk home."""
    img = Image.new("RGBA", (W, H))
    sky(img, DAY["sky"], HORIZON + 4)
    disc(img, 262, 22, 9, rgb("#fff4b0"), rgb("#ffe080"))
    for x, y, w in [(30, 18, 40), (150, 12, 34), (205, 34, 28)]:
        cloud(img, x, y, w, rgb("#ffffff"), rgb("#d6e6f6"))
    kingdom(img, DAY, lit=False)
    # The last purple specks fading away in the grass.
    rnd = random.Random(41)
    for _ in range(30):
        x, y = rnd.randrange(160, W), rnd.randrange(100, H)
        if img.getpixel((x, y))[1] > img.getpixel((x, y))[2]:
            put(img, x, y, rgb("#c88ad8"))
    # The knights on the path, the captain in front.
    for i, (x, y) in enumerate([(146, 124), (160, 121), (134, 118), (150, 114), (128, 110),
                                (140, 107)]):
        knight_small(img, x, y, TABARDS[i], helmet=i % 2 == 1, spear=i in (2, 4))
    return img


def bonfire(img, x, ground):
    d = ImageDraw.Draw(img)
    d.line([x - 5, ground, x + 5, ground - 2], fill=rgb("#5a3a28"))
    d.line([x - 5, ground - 2, x + 5, ground], fill=rgb("#5a3a28"))
    d.polygon([(x - 5, ground - 1), (x + 5, ground - 1), (x, ground - 14)], fill=rgb("#ff8a3a"))
    d.polygon([(x - 3, ground - 1), (x + 3, ground - 1), (x + 1, ground - 9)], fill=rgb("#ffd060"))
    for r in range(18, 30, 3):  # warm light on the ground
        for a in range(0, 360, 7):
            gx = x + round(r * math.cos(math.radians(a)))
            gy = ground + round(r * 0.3 * math.sin(math.radians(a)))
            if 0 <= gx < W and 0 <= gy < H and (gx + gy) % 2 == 0:
                img.putpixel((gx, gy), mix(img.getpixel((gx, gy)), rgb("#ffb060"), 0.35))


def picture_feast():
    """Night: a feast in the village, a bonfire, lanterns and a long table."""
    img = Image.new("RGBA", (W, H))
    sky(img, NIGHT["sky"], HORIZON + 4)
    stars(img, 110, 7, HORIZON, [rgb("#ffffff"), rgb("#c8d0ff"), rgb("#fff0c0")])
    disc(img, 250, 20, 8, rgb("#f0f0d8"), rgb("#c8c8b0"))
    land(img, 70, 5, HILLS, NIGHT["far"], NIGHT["far_top"])
    castle(img, 60, ridge(60, 70, 5, HILLS) + 2, NIGHT["stone"], NIGHT["stone_dark"],
           NIGHT["roof"], NIGHT["window"], rgb("#e04848"))
    land(img, 96, 3, NEAR, rgb("#2a4a2a"), rgb("#3a5a32"))
    for i, hx in enumerate([10, 40, 236, 266]):
        g = ridge(hx + 6, 96, 3, NEAR) + 2
        house(img, hx, g, NIGHT["wall"], NIGHT["wall_dark"], NIGHT["house_roof"][i % 2],
              NIGHT["roof_dark"], NIGHT["window"])
    # Strings of lanterns across the square.
    d = ImageDraw.Draw(img)
    colours = [rgb("#ffd060"), rgb("#ff6a6a"), rgb("#6ad0ff"), rgb("#8aff8a")]
    for x0, x1, y in [(30, 150, 74), (150, 270, 74)]:
        for i in range(0, x1 - x0 + 1, 2):
            x = x0 + i
            sag = round(10 * math.sin(math.pi * i / (x1 - x0)))
            put(img, x, y + sag, rgb("#3a3040"))
            if i % 12 == 6:
                disc(img, x, y + sag + 2, 1, colours[(i // 12) % 4])
    bonfire(img, 150, 112)
    # The long table with people on both sides.
    d.rectangle([60, 116, 120, 119], fill=rgb("#8a5a3a"))
    d.rectangle([180, 116, 240, 119], fill=rgb("#8a5a3a"))
    rnd = random.Random(17)
    for tx in list(range(64, 120, 7)) + list(range(184, 240, 7)):
        body = rnd.choice([rgb("#c8503c"), rgb("#3a5ac8"), rgb("#e8d8b0"), rgb("#6a9a4a"),
                           rgb("#b8bccc")])
        d.rectangle([tx - 2, 109, tx + 2, 115], fill=body)
        disc(img, tx, 106, 2, rnd.choice([rgb("#e8b890"), rgb("#c8906a"), rgb("#a86a4a")]))
        put(img, tx + 1, 115, rgb("#ffd060") if tx % 3 == 0 else body)  # a cup
    for x in (70, 90, 110, 190, 210, 230):  # bread and pies on the table
        d.rectangle([x, 114, x + 3, 115], fill=rgb("#e8b060"))
    return img


def person_side(img, x, ground, body, head, hair, kneel=False, facing=1):
    """A small person seen from the side (facing 1: right, -1: left)."""
    d = ImageDraw.Draw(img)
    if kneel:
        a, b = sorted((x - 2 * facing, x + 3 * facing))
        d.rectangle([a, ground - 3, b, ground], fill=rgb("#3a3a4a"))
        top = ground - 9
    else:
        d.rectangle([x - 1, ground - 4, x + 1, ground], fill=rgb("#3a3a4a"))
        top = ground - 12
    d.rectangle([x - 2, top, x + 2, top + 7], fill=body)
    disc(img, x, top - 3, 3, head)
    d.rectangle([x - 3, top - 7, x + 3, top - 5], fill=hair)
    put(img, x - 3 * facing, top - 4, hair)


def picture_knighted():
    """Golden hour by the castle: Elder Wren knights the kneeling hero."""
    img = Image.new("RGBA", (W, H))
    sky(img, [rgb("#3a4a9a"), rgb("#8a7ac0"), rgb("#ffb08a"), rgb("#ffe0a0")], 100)
    for x, y, w in [(20, 24, 40), (220, 18, 46)]:
        cloud(img, x, y, w, rgb("#ffd0b0"), rgb("#d09a9a"))
    land(img, 84, 5, HILLS, rgb("#5a8a6a"), rgb("#7aaa7a"))
    castle(img, 150, ridge(150, 84, 5, HILLS) + 2, DAY["stone"], DAY["stone_dark"], DAY["roof"],
           DAY["window"], DAY["flag"])
    land(img, 104, 2, NEAR, rgb("#3f8a3c"), rgb("#69b34f"))
    flowers(img, 23, 108, DAY["flowers"], 120)
    d = ImageDraw.Draw(img)
    # Banners on poles either side.
    for bx, col in [(70, rgb("#c83a48")), (230, rgb("#3a5ac8"))]:
        d.line([bx, 120, bx, 86], fill=rgb("#6a4428"))
        d.polygon([(bx + 1, 87), (bx + 12, 87), (bx + 12, 101), (bx + 6, 98), (bx + 1, 101)],
                  fill=col)
        disc(img, bx + 6, 92, 2, rgb("#ffd060"))
    # Elder Wren (left, purple robe, white beard) holds the old sword over
    # the kneeling hero's shoulder.
    ground = 122
    person_side(img, 138, ground, rgb("#6a4aa8"), rgb("#e8c8a8"), rgb("#e8e8f0"), facing=1)
    d.line([138, ground - 9, 138, ground - 16], fill=rgb("#e8e8f0"))  # beard
    d.line([141, ground - 9, 156, ground - 12], fill=rgb("#e8e8f8"))  # the sword
    put(img, 141, ground - 9, rgb("#ffd060"))
    # The hero kneels, facing the elder: blue hair, red cape.
    d.polygon([(158, ground - 9), (164, ground - 9), (166, ground), (158, ground)],
              fill=rgb("#b83a3a"))
    person_side(img, 160, ground, rgb("#a8acc0"), rgb("#e8b890"), rgb("#2a4ab8"), kneel=True,
                facing=-1)
    # The knights stand in a row behind, and villagers cheer at the sides.
    for i, x in enumerate([100, 112, 124, 176, 188, 200]):
        knight_small(img, x, 112, TABARDS[i], helmet=i % 2 == 0, spear=i in (1, 4))
    rnd = random.Random(29)
    for x in [24, 34, 44, 256, 266, 276]:
        person_side(img, x, 126, rnd.choice([rgb("#c8503c"), rgb("#e8d8b0"), rgb("#6a9a4a")]),
                    rgb("#e8b890"), rnd.choice([rgb("#5a3a28"), rgb("#d8b060"), rgb("#2a2020")]),
                    facing=1 if x < 150 else -1)
    return img


def picture_second_star():
    """Years later, the calm kingdom at night; far away, a green star."""
    img = Image.new("RGBA", (W, H))
    sky(img, NIGHT["sky"], HORIZON + 4)
    stars(img, 160, 13, HORIZON, [rgb("#ffffff"), rgb("#c8d0ff"), rgb("#fff0c0")])
    disc(img, 44, 20, 8, rgb("#e8e8d0"), rgb("#b8b8a8"))
    disc(img, 47, 18, 7, NIGHT["sky"][0])
    kingdom(img, NIGHT, lit=True)
    # A small green star, blinking: a glow, a bright heart and a twinkle.
    d = ImageDraw.Draw(img)
    x, y = 236, 14
    for r, c in ((5, rgb("#1c4a3a")), (3, rgb("#2a8a5a"))):
        disc(img, x, y, r, c)
    disc(img, x, y, 1, rgb("#e8ffe0"))
    for dx, dy in ((6, 0), (-6, 0), (0, 6), (0, -6)):
        d.line([x, y, x + dx, y + dy], fill=rgb("#58ff9a"))
    return img


def main():
    pictures = {
        "story_01_kingdom.png": picture_kingdom(),
        "story_02_star.png": picture_star(),
        "story_03_invasion.png": picture_invasion(),
        "story_04_hero.png": picture_hero(),
        "ending_01_fall.png": picture_fall(),
        "ending_02_home.png": picture_home(),
        "ending_03_feast.png": picture_feast(),
        "ending_04_knighted.png": picture_knighted(),
        "ending_05_second_star.png": picture_second_star(),
    }
    for name, img in pictures.items():
        img.save(OUT + name)
        print("wrote", OUT + name)


if __name__ == "__main__":
    main()
