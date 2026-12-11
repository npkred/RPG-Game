"""Draws the bomb, its explosion, the cracked walls and the bomb icons.

Run from the project folder:  python3 raw_assets/sprites/make_bomb_art.py
Needs Pillow and numpy. Writes into assets/ (overwriting the old pictures):

  assets/sprites/weapons/bomb.png            2 frames of 24 x 24 (plain, flashing)
  assets/sprites/effects/explosion.png       6 frames of 96 x 96
  assets/sprites/objects/cracked_cliff.png   64 x 32, island rock wall with cracks
  assets/sprites/objects/cracked_rock.png    32 x 64, the same, standing upright
  assets/sprites/objects/cracked_tide_wall.png 32 x 64, Tide Temple wall with cracks
  assets/sprites/objects/cracked_basalt.png  32 x 64, Ember Isle basalt wall, cracks glowing
  assets/sprites/objects/cracked_ember_wall.png 32 x 64, Ember Temple wall, cracks glowing
  assets/sprites/objects/cracked_fort_wall.png 32 x 64, Blackgale Fort wall with cracks
  assets/ui/hud/hud_bomb.png                 7 x 7, next to the bomb count
  assets/ui/icons/icon_bombs.png             10 x 10, shop and chest icon

The cracked walls are cut out of the tile sheets, so they match the walls
around them; redraw the tiles first, then run this again.
"""

import math
import random
import sys

import numpy as np
from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

OUTLINE = (20, 16, 30, 255)
BODY_DARK = (38, 40, 64, 255)
BODY = (58, 62, 96, 255)
BODY_LIGHT = (96, 104, 150, 255)
SHINE = (190, 200, 235, 255)
CAP = (150, 120, 70, 255)
CAP_DARK = (100, 76, 44, 255)
FUSE = (200, 170, 110, 255)
SPARK = (255, 236, 120, 255)
SPARK_HOT = (255, 255, 230, 255)
FLASH_BODY = (235, 90, 80, 255)
FLASH_LIGHT = (255, 170, 150, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def draw_bomb(flash):
    """One 24 x 24 bomb picture: a round body, a metal cap and a lit fuse."""
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    cx, cy, r = 11.5, 14.5, 7.6
    for y in range(24):
        for x in range(24):
            d = math.hypot(x - cx, y - cy)
            if d <= r + 0.5:
                if d > r - 0.7:
                    color = OUTLINE
                else:
                    # Light from the top left.
                    shade = ((x - cx) + (y - cy)) / (2 * r)
                    if flash:
                        color = FLASH_LIGHT if shade < -0.25 else FLASH_BODY
                    elif shade < -0.3:
                        color = BODY_LIGHT
                    elif shade < 0.25:
                        color = BODY
                    else:
                        color = BODY_DARK
                put(img, x, y, color)
    for x, y in [(8, 10), (9, 10), (8, 11), (7, 12)]:
        put(img, x, y, SHINE)
    # Metal cap on top.
    for x in range(10, 15):
        put(img, x, 6, OUTLINE)
        put(img, x, 7, CAP if x < 13 else CAP_DARK)
    put(img, 9, 7, OUTLINE)
    put(img, 15, 7, OUTLINE)
    # Fuse curling up and to the right, with a spark at the end.
    for x, y in [(13, 5), (14, 4), (15, 4), (16, 3)]:
        put(img, x, y, FUSE)
    for x, y in [(17, 2), (18, 1), (16, 1), (18, 3), (17, 0)]:
        put(img, x, y, SPARK)
    put(img, 17, 1, SPARK_HOT)
    return img


def explosion_frames():
    """Six 96 x 96 pictures: a white flash, a fireball, then smoke that drifts
    apart. Each picture is a cloud of round puffs coloured in hard bands."""
    rng = random.Random(7)
    puffs = [(rng.uniform(0, 2 * math.pi), rng.uniform(0.2, 1.0), rng.uniform(0.32, 0.5))
             for _ in range(16)]
    yy, xx = np.mgrid[0:96, 0:96]
    # Per picture: cloud size, how hot (1 = white core), smoke fade, drift up.
    steps = [(22, 1.0, 0.0, 0), (36, 0.85, 0.0, 1), (43, 0.6, 0.0, 3),
             (45, 0.35, 0.25, 6), (46, 0.12, 0.55, 9), (47, 0.0, 0.8, 12)]
    sheet = Image.new("RGBA", (96 * 6, 96), (0, 0, 0, 0))
    noise = np.array(Image.effect_noise((96, 96), 90)) / 255.0
    for f, (size, heat, fade, drift) in enumerate(steps):
        field = np.zeros((96, 96))
        for angle, dist, rad in puffs:
            spread = 0.75 + 0.25 * f / 5.0
            px = 48 + math.cos(angle) * dist * size * 0.62 * spread
            py = 48 + math.sin(angle) * dist * size * 0.62 * spread - drift
            pr = size * rad
            field = np.maximum(field, 1.0 - np.hypot(xx - px, yy - py) / pr)
        field = np.maximum(field, 1.0 - np.hypot(xx - 48, yy - 48 + drift) / (size * 0.7))
        if fade > 0:
            field = field - fade * noise * 0.9
        out = np.zeros((96, 96, 4), np.uint8)
        smoke = (86, 70, 84) if f < 4 else (110, 100, 112)
        out[field > 0.0] = (*smoke, 255)
        if heat > 0:
            out[field > 0.08] = (196, 58, 44, 255)
            out[field > 0.08 + (1 - heat) * 0.5] = (255, 128, 40, 255)
            out[field > 0.3 + (1 - heat) * 0.55] = (255, 214, 92, 255)
            out[field > 0.55 + (1 - heat) * 0.6] = (255, 252, 226, 255)
        if f == 0:
            ring = np.abs(np.hypot(xx - 48, yy - 48) - (size + 6)) < 1.6
            out[ring] = (255, 255, 255, 255)
        if f >= 4:
            # Thin, dark outline only round the solid parts.
            pass
        sheet.paste(Image.fromarray(out, "RGBA"), (f * 96, 0))
    return sheet


def add_cracks(img, seed, dark, light, starts):
    """Draws crooked dark cracks with a light edge, from each start point."""
    rng = random.Random(seed)
    px = img.load()
    for sx, sy, angle, length in starts:
        x, y = float(sx), float(sy)
        for _ in range(length):
            ix, iy = int(round(x)), int(round(y))
            if 0 <= ix < img.width and 0 <= iy < img.height:
                px[ix, iy] = dark
                if 0 <= iy + 1 < img.height:
                    px[ix, iy + 1] = dark
                if 0 <= ix - 1 < img.width:
                    px[ix - 1, iy] = dark
                if 0 <= ix + 1 < img.width and px[ix + 1, iy] != dark:
                    px[ix + 1, iy] = light
            angle += rng.uniform(-0.6, 0.6)
            x += math.cos(angle)
            y += math.sin(angle)
            if rng.random() < 0.12:
                # A small side crack.
                bx, by, ba = x, y, angle + rng.choice((-1.2, 1.2))
                for _ in range(rng.randint(2, 5)):
                    bx += math.cos(ba)
                    by += math.sin(ba)
                    jx, jy = int(round(bx)), int(round(by))
                    if 0 <= jx < img.width and 0 <= jy < img.height:
                        px[jx, jy] = dark
    return img


def tile(sheet, col, row):
    return sheet.crop((col * 32, row * 32, col * 32 + 32, row * 32 + 32))


def island_tile(name):
    """One tile of the island sheet by its name in raw_assets/maps/island_tiles.json."""
    import json

    with open(ROOT + "raw_assets/maps/island_tiles.json", encoding="utf-8") as f:
        col, row = json.load(f)["tiles"][name]["cell"]
    sheet = Image.open(ROOT + "assets/tilesets/overworld/islands_top.png").convert("RGBA")
    return tile(sheet, col, row)


def cracked_cliff():
    """64 x 32: two tiles of island rock wall (R in the room plans), cracked."""
    rock = island_tile("rock")
    img = Image.new("RGBA", (64, 32))
    img.paste(rock, (0, 0))
    img.paste(rock.transpose(Image.FLIP_LEFT_RIGHT), (32, 0))
    # A hollow, darker patch where the rock has given way a little.
    px = img.load()
    for y in range(6, 32):
        for x in range(64):
            d = ((x - 32) / 22.0) ** 2 + ((y - 24) / 15.0) ** 2
            if d < 1.0:
                r, g, b, a = px[x, y]
                k = 0.78 + 0.22 * d
                px[x, y] = (int(r * k), int(g * k), int(b * k), a)
    img = add_cracks(img, 11, (34, 36, 52, 255), (226, 230, 240, 255),
                     [(32, 5, 1.6, 26), (31, 14, 2.8, 18), (34, 15, 0.4, 18), (28, 22, 2.2, 8)])
    # Loose stones at the foot of the wall.
    for x, y in [(22, 30), (23, 30), (40, 29), (41, 29), (40, 30), (41, 30), (30, 31), (36, 31)]:
        px[x, y] = (132, 136, 150, 255)
    return img


def cracked_upright(name, seed, dark, light):
    """32 x 64: two tiles of a wall from the island sheet, one above the other, cracked."""
    wall = island_tile(name)
    img = Image.new("RGBA", (32, 64))
    img.paste(wall, (0, 0))
    img.paste(wall.transpose(Image.FLIP_LEFT_RIGHT), (0, 32))
    return add_cracks(img, seed, dark, light,
                      [(16, 4, 1.5, 26), (16, 30, 1.7, 28), (14, 22, 3.4, 10), (18, 40, -0.3, 10)])


def cracked_rock():
    return cracked_upright("rock", 12, (34, 36, 52, 255), (226, 230, 240, 255))


def cracked_tide_wall():
    return cracked_upright("tide_wall", 13, (16, 40, 96, 255), (190, 236, 255, 255))


# On Ember Isle the cracks glow with the lava behind them.
def cracked_basalt():
    return cracked_upright("basalt_wall", 14, (26, 20, 48, 255), (255, 198, 90, 255))


def cracked_ember_wall():
    return cracked_upright("ember_wall", 15, (26, 20, 48, 255), (255, 198, 90, 255))


def cracked_fort_wall():
    return cracked_upright("fort_wall", 16, (26, 20, 48, 255), (238, 241, 251, 255))


# Small bombs for the HUD (7 x 7) and the shop / chest icon (10 x 10), drawn
# pixel by pixel: o outline, b body, l light, w shine, c cap, s spark.
HUD_BOMB = [
    "....s..",
    "..oco..",
    ".oblbo.",
    "obwbbbo",
    "oblbbbo",
    ".obbbo.",
    "..ooo..",
]
ICON_BOMB = [
    "......s.s.",
    "......cs..",
    "...ooco...",
    "..olllbo..",
    ".olwlbbbo.",
    ".olwbbbbo.",
    ".olbbbbdo.",
    ".obbbbddo.",
    "..obbddo..",
    "...oooo...",
]
PIXEL_COLORS = {"o": OUTLINE, "b": BODY, "l": BODY_LIGHT, "w": SHINE, "c": CAP, "s": SPARK,
                "d": BODY_DARK}


def small_bomb(rows):
    img = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in PIXEL_COLORS:
                img.putpixel((x, y), PIXEL_COLORS[ch])
    return img


def main():
    bomb = Image.new("RGBA", (48, 24), (0, 0, 0, 0))
    bomb.paste(draw_bomb(False), (0, 0))
    bomb.paste(draw_bomb(True), (24, 0))
    bomb.save(ROOT + "assets/sprites/weapons/bomb.png")
    explosion_frames().save(ROOT + "assets/sprites/effects/explosion.png")
    cracked_cliff().save(ROOT + "assets/sprites/objects/cracked_cliff.png")
    cracked_rock().save(ROOT + "assets/sprites/objects/cracked_rock.png")
    cracked_tide_wall().save(ROOT + "assets/sprites/objects/cracked_tide_wall.png")
    cracked_basalt().save(ROOT + "assets/sprites/objects/cracked_basalt.png")
    cracked_ember_wall().save(ROOT + "assets/sprites/objects/cracked_ember_wall.png")
    cracked_fort_wall().save(ROOT + "assets/sprites/objects/cracked_fort_wall.png")
    small_bomb(HUD_BOMB).save(ROOT + "assets/ui/hud/hud_bomb.png")
    small_bomb(ICON_BOMB).save(ROOT + "assets/ui/icons/icon_bombs.png")
    print("Bomb pictures written.")


if __name__ == "__main__":
    main()
