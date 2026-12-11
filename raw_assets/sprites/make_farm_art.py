"""Draws the farm: tilled soil, four crops as they grow, the shipping bin,
the seed stand and the seed packets.

Run from the project folder:  python3 raw_assets/sprites/make_farm_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/farm_soil.png      64 x 32, tilled soil: dry, then watered
  assets/sprites/objects/farm_crops.png    128 x 128, a row per crop (turnip,
                                           carrot, pumpkin, starmelon), a
                                           column per stage (seeds, sprout,
                                           young plant, ready to pick)
  assets/sprites/objects/shipping_bin.png   40 x 36, the wooden bin crops are sold in
  assets/sprites/objects/seed_stand.png     96 x 64, a stall with a striped awning
  assets/sprites/objects/sprinkler.png      32 x 32, a sprinkler on its patch
  assets/ui/icons/seed_packets.png          64 x 16, a packet per crop (same order)

Every picture has a dark outline, like the rest of the game's art. A crop
stands on the bottom of its 32 x 32 cell: the cell is the patch of soil.
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (34, 22, 20, 255)
CLEAR = (0, 0, 0, 0)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


def ellipse(img, cx, cy, rx, ry, color):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx = (x - cx) / max(rx, 0.1)
            dy = (y - cy) / max(ry, 0.1)
            if dx * dx + dy * dy <= 1.0:
                put(img, x, y, color)


def shaded_ellipse(img, cx, cy, rx, ry, dark, mid, light, shine=None):
    """A ball lit from the top left: dark rim, mid body, light spot."""
    ellipse(img, cx, cy, rx, ry, dark)
    ellipse(img, cx - 0.6, cy - 0.6, rx - 1.0, ry - 1.0, mid)
    ellipse(img, cx - rx * 0.3, cy - ry * 0.35, rx * 0.45, ry * 0.4, light)
    if shine is not None:
        put(img, round(cx - rx * 0.45), round(cy - ry * 0.5), shine)


def line(img, x0, y0, x1, y1, color):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        t = i / steps
        put(img, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), color)


def outline(img, box=None, color=OUTLINE):
    """Gives every shape in the box a 1-pixel dark edge on the outside."""
    x0, y0, x1, y1 = box if box else (0, 0, img.width - 1, img.height - 1)
    solid = set()
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if img.getpixel((x, y))[3] > 0:
                solid.add((x, y))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if (x, y) in solid:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) in solid:
                    put(img, x, y, color)
                    break


def leaf(img, x0, y0, x1, y1, width, dark, light):
    """A pointed leaf from (x0, y0) to its tip (x1, y1)."""
    length = math.hypot(x1 - x0, y1 - y0)
    steps = max(int(length * 2), 1)
    nx = -(y1 - y0) / max(length, 0.1)
    ny = (x1 - x0) / max(length, 0.1)
    for i in range(steps + 1):
        t = i / steps
        half = width * math.sin(math.pi * min(t * 1.15, 1.0)) / 2.0
        cx = x0 + (x1 - x0) * t
        cy = y0 + (y1 - y0) * t
        for k in range(-int(half * 2), int(half * 2) + 1):
            s = k / 2.0
            put(img, round(cx + nx * s), round(cy + ny * s), light if s < 0 else dark)
    line(img, x0, y0, round(x0 + (x1 - x0) * 0.8), round(y0 + (y1 - y0) * 0.8), dark)


# --- Soil -------------------------------------------------------------------


def draw_soil():
    """Each picture fills its whole cell, so tilled patches side by side make
    one field (the game draws a dark edge where a patch meets grass)."""
    img = Image.new("RGBA", (64, 32), CLEAR)
    looks = [
        # dark furrow, body, ridge light, specks
        ((92, 58, 38, 255), (128, 84, 52, 255), (160, 112, 70, 255), (176, 136, 96, 255)),
        ((60, 38, 28, 255), (84, 56, 40, 255), (108, 74, 52, 255), (130, 170, 200, 255)),
    ]
    for frame, (furrow, body, ridge, speck) in enumerate(looks):
        ox = frame * 32
        rect(img, ox, 0, ox + 31, 31, body)
        # Four furrows across the bed: a lit ridge, then a dark groove. They
        # line up with the furrows of the patches left and right.
        for row in (4, 12, 20, 28):
            for x in range(32):
                wobble = 1 if (x * 7 + row) % 11 == 0 else 0
                put(img, ox + x, row - 1 + wobble, ridge)
                put(img, ox + x, row + 1 + wobble, furrow)
                put(img, ox + x, row + 2 + wobble, furrow)
        # Small stones and crumbs (or drops of water on watered soil).
        for i in range(14):
            x = 2 + (i * 37 + frame * 5) % 28
            y = 2 + (i * 23 + 7) % 28
            put(img, ox + x, y, speck)
            if frame == 0 and i % 3 == 0:
                put(img, ox + x + 1, y, (110, 72, 46, 255))
    img.save(ROOT + "assets/sprites/objects/farm_soil.png")


# --- Crops ------------------------------------------------------------------

GREEN_DARK = (40, 104, 48, 255)
GREEN = (72, 160, 64, 255)
GREEN_LIGHT = (132, 206, 92, 255)
MOUND = (96, 62, 40, 255)
MOUND_LIGHT = (140, 96, 60, 255)
SEED = (236, 214, 160, 255)


def seeds(img, ox, oy, seed_color):
    """Stage 0: a little mound with seeds pressed into it."""
    ellipse(img, ox + 16, oy + 24, 7, 3, MOUND)
    ellipse(img, ox + 15, oy + 23, 5, 2, MOUND_LIGHT)
    for sx, sy in ((12, 23), (16, 22), (19, 24)):
        put(img, ox + sx, oy + sy, seed_color)
        put(img, ox + sx + 1, oy + sy, seed_color)
    outline(img, (ox, oy, ox + 31, oy + 31))


def sprout(img, ox, oy, dark, light):
    """Stage 1: two small leaves out of a mound."""
    ellipse(img, ox + 16, oy + 26, 6, 2, MOUND)
    line(img, ox + 16, oy + 25, ox + 16, oy + 19, dark)
    leaf(img, ox + 16, oy + 20, ox + 10, oy + 15, 4, dark, light)
    leaf(img, ox + 16, oy + 20, ox + 22, oy + 15, 4, dark, light)
    outline(img, (ox, oy, ox + 31, oy + 31))


def draw_turnip(img, ox, oy, stage):
    if stage == 2:
        for tip in ((8, 10), (16, 6), (24, 10), (12, 8), (20, 8)):
            leaf(img, ox + 16, oy + 24, ox + tip[0], oy + tip[1], 5, GREEN_DARK, GREEN)
        shaded_ellipse(img, ox + 16, oy + 25, 4, 2.5, (180, 150, 190, 255),
                       (226, 210, 230, 255), (250, 244, 250, 255))
    else:
        shaded_ellipse(img, ox + 16, oy + 23, 7, 6, (150, 76, 150, 255),
                       (196, 120, 196, 255), (230, 180, 226, 255))
        # The lower half of the bulb is white.
        for y in range(oy + 24, oy + 30):
            for x in range(ox + 9, ox + 24):
                if img.getpixel((x, y))[3] > 0:
                    shade = (232, 226, 236, 255) if x < ox + 19 else (196, 186, 206, 255)
                    put(img, x, y, shade)
        put(img, ox + 16, oy + 30, (196, 186, 206, 255))
        for tip in ((7, 6), (16, 2), (25, 6), (11, 4), (21, 4)):
            leaf(img, ox + 16, oy + 17, ox + tip[0], oy + tip[1], 6, GREEN_DARK, GREEN_LIGHT)
    outline(img, (ox, oy, ox + 31, oy + 31))


def draw_carrot(img, ox, oy, stage):
    frond_dark = (44, 120, 52, 255)
    frond = (96, 188, 72, 255)
    tips = ((9, 9), (13, 5), (16, 4), (19, 5), (23, 9))
    if stage == 2:
        tips = ((11, 12), (16, 8), (21, 12))
    for tip in tips:
        line(img, ox + 16, oy + 23, ox + tip[0], oy + tip[1], frond_dark)
        line(img, ox + 16, oy + 22, ox + tip[0] + 1, oy + tip[1], frond)
        for k in range(3):
            fx = ox + 16 + (tip[0] - 16) * (k + 1) // 4
            fy = oy + 23 + (tip[1] - 23) * (k + 1) // 4
            put(img, fx - 1, fy, frond)
            put(img, fx + 1, fy, frond_dark)
    if stage == 3:
        # The orange top shows above the soil.
        ellipse(img, ox + 16, oy + 25, 5, 3, (204, 96, 28, 255))
        ellipse(img, ox + 15, oy + 24, 3.5, 2, (240, 140, 48, 255))
        put(img, ox + 14, oy + 23, (255, 196, 110, 255))
        for x in (13, 17, 19):
            put(img, ox + x, oy + 26, (166, 72, 24, 255))
    else:
        ellipse(img, ox + 16, oy + 25, 3, 1.5, MOUND)
    outline(img, (ox, oy, ox + 31, oy + 31))


def draw_pumpkin(img, ox, oy, stage):
    vine = (58, 126, 50, 255)
    if stage == 2:
        line(img, ox + 6, oy + 26, ox + 26, oy + 24, vine)
        for cx, cy in ((9, 20), (17, 18), (24, 20)):
            shaded_ellipse(img, ox + cx, oy + cy, 4.5, 4, GREEN_DARK, GREEN, GREEN_LIGHT)
        ellipse(img, ox + 20, oy + 26, 2, 1.5, (230, 200, 80, 255))
    else:
        line(img, ox + 3, oy + 27, ox + 29, oy + 25, vine)
        shaded_ellipse(img, ox + 5, oy + 20, 4, 3.5, GREEN_DARK, GREEN, GREEN_LIGHT)
        shaded_ellipse(img, ox + 27, oy + 19, 4, 3.5, GREEN_DARK, GREEN, GREEN_LIGHT)
        # A big ribbed pumpkin.
        shaded_ellipse(img, ox + 16, oy + 22, 10, 7.5, (186, 80, 20, 255),
                       (232, 122, 32, 255), (252, 172, 72, 255), (255, 222, 150, 255))
        for rib in (11, 16, 21):
            for y in range(oy + 16, oy + 29):
                if img.getpixel((ox + rib, y))[3] > 0 and img.getpixel((ox + rib, y)) != vine:
                    put(img, ox + rib, y, (190, 86, 22, 255))
        rect(img, ox + 15, oy + 12, ox + 17, oy + 15, (98, 74, 36, 255))
        put(img, ox + 18, oy + 12, vine)
        put(img, ox + 19, oy + 11, vine)
    outline(img, (ox, oy, ox + 31, oy + 31))


def draw_starmelon(img, ox, oy, stage):
    leaf_dark = (82, 48, 124, 255)
    leaf_mid = (132, 86, 186, 255)
    vine = (96, 70, 150, 255)
    if stage == 2:
        line(img, ox + 6, oy + 26, ox + 26, oy + 25, vine)
        for cx, cy in ((9, 20), (23, 19)):
            shaded_ellipse(img, ox + cx, oy + cy, 4.5, 3.5, leaf_dark, leaf_mid,
                           (176, 136, 222, 255))
        ellipse(img, ox + 16, oy + 24, 2.5, 2, (120, 220, 210, 255))
    else:
        line(img, ox + 2, oy + 27, ox + 29, oy + 26, vine)
        shaded_ellipse(img, ox + 5, oy + 19, 4, 3.5, leaf_dark, leaf_mid, (176, 136, 222, 255))
        shaded_ellipse(img, ox + 27, oy + 20, 4, 3.5, leaf_dark, leaf_mid, (176, 136, 222, 255))
        # A round teal melon with a glowing star on it.
        shaded_ellipse(img, ox + 16, oy + 21, 9, 8, (28, 120, 128, 255),
                       (52, 186, 184, 255), (132, 236, 222, 255), (230, 255, 250, 255))
        star = (255, 236, 120, 255)
        for i in range(5):
            a = -math.pi / 2 + i * 2 * math.pi / 5
            line(img, ox + 16, oy + 22, round(ox + 16 + math.cos(a) * 4),
                 round(oy + 22 + math.sin(a) * 4), star)
        put(img, ox + 16, oy + 22, (255, 255, 230, 255))
        # Specks of light around it.
        for sx, sy in ((6, 10), (25, 9), (28, 14)):
            put(img, ox + sx, oy + sy, (200, 255, 246, 255))
    outline(img, (ox, oy, ox + 31, oy + 31))


def draw_crops():
    img = Image.new("RGBA", (128, 128), CLEAR)
    kinds = [
        (draw_turnip, (230, 220, 200, 255), GREEN_DARK, GREEN_LIGHT),
        (draw_carrot, (200, 140, 80, 255), (44, 120, 52, 255), (96, 188, 72, 255)),
        (draw_pumpkin, (250, 230, 170, 255), GREEN_DARK, GREEN_LIGHT),
        (draw_starmelon, (150, 240, 230, 255), (82, 48, 124, 255), (176, 136, 222, 255)),
    ]
    for row, (draw, seed_color, dark, light) in enumerate(kinds):
        oy = row * 32
        seeds(img, 0, oy, seed_color)
        sprout(img, 32, oy, dark, light)
        draw(img, 64, oy, 2)
        draw(img, 96, oy, 3)
    img.save(ROOT + "assets/sprites/objects/farm_crops.png")
    return img


# --- Shipping bin ------------------------------------------------------------


def draw_bin():
    img = Image.new("RGBA", (40, 36), CLEAR)
    wood_dark = (98, 58, 34, 255)
    wood = (150, 94, 52, 255)
    wood_light = (196, 136, 78, 255)
    band = (84, 88, 100, 255)
    band_light = (156, 162, 176, 255)
    # The box.
    rect(img, 2, 14, 37, 34, wood)
    for y in (19, 25, 31):
        rect(img, 2, y, 37, y, wood_dark)
        rect(img, 2, y - 1, 37, y - 1, wood_light)
    for x in (2, 37):
        rect(img, x, 14, x, 34, wood_dark)
    # Metal corners.
    for x in (3, 34):
        rect(img, x, 14, x + 2, 34, band)
        rect(img, x, 14, x, 34, band_light)
    # The lid, open a little and tilted back.
    for i in range(8):
        rect(img, 1 + i // 4, 6 + i, 38 - i // 4, 6 + i, wood_light if i < 3 else wood)
    rect(img, 1, 13, 38, 13, wood_dark)
    rect(img, 3, 5, 36, 5, wood_dark)
    # A coin painted on the front.
    shaded_ellipse(img, 20, 25, 4, 4, (176, 120, 20, 255), (240, 190, 50, 255),
                   (255, 236, 140, 255))
    put(img, 20, 25, (176, 120, 20, 255))
    put(img, 20, 24, (176, 120, 20, 255))
    put(img, 20, 26, (176, 120, 20, 255))
    # Crops peeking out under the lid.
    shaded_ellipse(img, 12, 13, 3, 2, (186, 80, 20, 255), (232, 122, 32, 255),
                   (252, 172, 72, 255))
    shaded_ellipse(img, 27, 13, 3, 2, (150, 76, 150, 255), (196, 120, 196, 255),
                   (230, 180, 226, 255))
    outline(img)
    img.save(ROOT + "assets/sprites/objects/shipping_bin.png")


# --- Seed stand --------------------------------------------------------------


def draw_stand(crops):
    img = Image.new("RGBA", (96, 64), CLEAR)
    wood_dark = (98, 58, 34, 255)
    wood = (150, 94, 52, 255)
    wood_light = (196, 136, 78, 255)
    # Two posts.
    for x in (8, 86):
        rect(img, x, 10, x + 2, 62, wood)
        rect(img, x, 10, x, 62, wood_light)
    # The counter.
    rect(img, 4, 40, 91, 44, wood_light)
    rect(img, 6, 45, 89, 62, wood)
    for y in (50, 56):
        rect(img, 6, y, 89, y, wood_dark)
    rect(img, 4, 44, 91, 44, wood_dark)
    # A striped awning with a scalloped edge.
    stripes = [(220, 70, 60, 255), (244, 232, 210, 255)]
    for y in range(4, 16):
        for x in range(2 + (15 - y) // 4, 94 - (15 - y) // 4):
            put(img, x, y, stripes[(x // 8) % 2])
    for x in range(2, 94):
        if (x % 8) in (2, 3, 4, 5):
            put(img, x, 16, stripes[(x // 8) % 2])
            if (x % 8) in (3, 4):
                put(img, x, 17, stripes[(x // 8) % 2])
    rect(img, 4, 4, 91, 4, (150, 40, 40, 255))
    # Sacks of seed and the grown crops on the counter.
    for i, cx in enumerate((22, 40, 58, 76)):
        shaded_ellipse(img, cx, 36, 7, 5, (150, 120, 80, 255), (204, 172, 120, 255),
                       (232, 210, 166, 255))
        rect(img, cx - 2, 30, cx + 2, 31, (120, 92, 60, 255))
        ripe = crops.crop((96, i * 32 + 12, 128, i * 32 + 32)).resize((16, 10), Image.NEAREST)
        img.alpha_composite(ripe, (cx - 8, 20 + 0))
    outline(img)
    img.save(ROOT + "assets/sprites/objects/seed_stand.png")


# --- Sprinkler ----------------------------------------------------------------


def draw_sprinkler():
    img = Image.new("RGBA", (32, 32), CLEAR)
    stone = (128, 132, 140, 255)
    stone_light = (176, 180, 188, 255)
    brass_dark = (150, 100, 30, 255)
    brass = (214, 160, 52, 255)
    brass_light = (250, 214, 120, 255)
    # A round stone base on the soil.
    shaded_ellipse(img, 16, 25, 9, 4, (92, 96, 104, 255), stone, stone_light)
    # The pipe.
    rect(img, 14, 12, 18, 24, brass)
    rect(img, 14, 12, 14, 24, brass_light)
    rect(img, 18, 12, 18, 24, brass_dark)
    # The spinning head with its two arms.
    shaded_ellipse(img, 16, 10, 4, 3, brass_dark, brass, brass_light)
    rect(img, 6, 9, 26, 10, brass)
    rect(img, 6, 9, 26, 9, brass_light)
    rect(img, 5, 8, 6, 11, brass_dark)
    rect(img, 26, 8, 27, 11, brass_dark)
    # Water drops flying off.
    for x, y in ((3, 5), (28, 4), (1, 12), (30, 13)):
        put(img, x, y, (150, 210, 255, 255))
    outline(img)
    img.save(ROOT + "assets/sprites/objects/sprinkler.png")


# --- Seed packets -------------------------------------------------------------


def draw_packets(crops):
    img = Image.new("RGBA", (64, 16), CLEAR)
    paper = [(240, 226, 196, 255), (232, 212, 176, 255), (220, 200, 160, 255),
             (210, 220, 236, 255)]
    for i in range(4):
        ox = i * 16
        rect(img, ox + 2, 1, ox + 13, 14, paper[i])
        rect(img, ox + 2, 1, ox + 13, 2, (196, 70, 60, 255))
        rect(img, ox + 2, 13, ox + 13, 14, (196, 70, 60, 255) if i < 3 else (90, 70, 170, 255))
        ripe = crops.crop((96 + 4, i * 32 + 6, 128 - 4, i * 32 + 30)).resize(
            (10, 10), Image.NEAREST)
        img.alpha_composite(ripe, (ox + 3, 3))
        outline(img, (ox, 0, ox + 15, 15))
    img.save(ROOT + "assets/ui/icons/seed_packets.png")


if __name__ == "__main__":
    draw_soil()
    crop_sheet = draw_crops()
    draw_bin()
    draw_sprinkler()
    draw_stand(crop_sheet)
    draw_packets(crop_sheet)
    print("farm art written")
