"""Draws Hedda the smith's forge in Meadow Village, the alien scrap the
aliens drop, and the pictures of the mail she forges from it, in the
villagers' style (dark outline, each part shaded from the top left, see
make_villagers.py).

Writes into <project folder> (normally "."), overwriting the old pictures:

  assets/sprites/objects/forge.png   288 x 80: three 96 x 80 frames of the
                                     forge, the coals glowing brighter and
                                     dimmer. On the left the bellows and a
                                     stone hearth under a brick chimney, with
                                     a bed of coals; on the right an anvil on
                                     a tree stump. Everything stands on the bottom
                                     rows of the picture.
  assets/sprites/items/scrap.png     48 x 12: four 12 x 12 frames of a
                                     twisted shard of alien metal, its green
                                     seam glinting.
  assets/ui/hud/hud_scrap.png        7 x 7: the shard, for the HUD counter.
  assets/ui/hud/plate_full.png       7 x 7: a steel plate guarding a heart
  assets/ui/hud/plate_empty.png      7 x 7: a plate knocked away (src/core/
                                     armor.gd).
  assets/ui/icons/icon_mail.png      10 x 10: a shirt of iron mail.
  assets/ui/icons/icon_star_mail.png 10 x 10: the same mail tempered with
                                     alien scrap: darker, with green seams.

Needs Python 3 with numpy and Pillow, and make_villagers.py next to this
file. From the project folder:
    python3 raw_assets/sprites/make_smithy_art.py .
Add a second path to also save an enlarged preview of the forge.
"""

import sys

import numpy as np
from PIL import Image

import make_villagers as mv

STONE = (132, 128, 136)
STONE_DARK = (96, 92, 104)
BRICK = (150, 72, 54)
MORTAR = (188, 170, 150)
COAL = (40, 34, 36)
EMBER = (255, 140, 40)
EMBER_HOT = (255, 226, 120)
IRON = (96, 100, 114)
IRON_LIGHT = (176, 182, 198)
WOOD = (128, 86, 50)
LEATHER = (110, 70, 44)
SCRAP = (124, 112, 150)
SEAM = (120, 255, 150)
OUTLINE = (12, 10, 16, 255)


def forge(glow):
    """One frame of the forge; glow (0 to 2) sets how bright the coals are."""
    mv.W, mv.H = 96, 80
    c = mv.Canvas()
    # Everything of the hearth is drawn this far right, leaving room for the
    # bellows on its left.
    h = 8
    # The chimney behind the hearth, brick, with a darker cap.
    c.part(c.rect(h + 10, 4, h + 29, 44), BRICK)
    c.part(c.rect(h + 8, 2, h + 31, 6), STONE_DARK, shading=False)
    for row, y in enumerate(range(9, 44, 5)):
        c.line([(x, y) for x in range(h + 10, h + 30)], 3)
        offset = 0 if row % 2 else 5
        c.line([(x, yy) for x in range(h + 11 + offset, h + 30, 10)
                for yy in range(y + 1, y + 5)], 3)
    c.pixels([(h + x, y) for x in (13, 23) for y in (12, 22, 32)], MORTAR)
    # The stone hearth: a wide block with a dark mouth full of coals.
    c.part(c.rect(h, 38, h + 42, 76), STONE)
    c.part(c.rect(h - 2, 34, h + 44, 40), STONE_DARK, shading=False)
    for y in (48, 58, 68):
        c.line([(x, y) for x in range(h + 1, h + 42)], 3)
    for y0, xs in ((41, (10, 26)), (49, (5, 20, 34)), (59, (12, 28)), (69, (6, 22, 36))):
        c.line([(h + x, y) for x in xs for y in range(y0, y0 + 7)], 3)
    c.part(c.rect(h + 8, 44, h + 34, 62), COAL, shading=False)
    # The coals: an ember bed, brighter in the middle, with hot spots.
    rng = np.random.default_rng(7 + glow)
    hot = [EMBER_HOT, EMBER, (220, 90, 30)]
    middle = h + 21
    for y in range(52, 62):
        for x in range(h + 9, h + 34):
            heat = 1.0 - abs(x - middle) / 14.0 - (61 - y) / 14.0 + glow * 0.18
            heat += rng.uniform(-0.25, 0.25)
            if heat > 0.65:
                c.pixels([(x, y)], hot[0])
            elif heat > 0.3:
                c.pixels([(x, y)], hot[1])
            elif heat > 0.0:
                c.pixels([(x, y)], hot[2])
    # Little flames licking up from the coals.
    for fx, tall in ((h + 14, 3 + glow), (h + 21, 5 + glow), (h + 28, 2 + glow)):
        c.pixels([(fx, 51 - i) for i in range(tall)], EMBER)
        c.pixels([(fx, 51 - i) for i in range(max(tall - 2, 0))], EMBER_HOT)
    # The bellows against the hearth's left side: leather between two
    # boards, the nozzle pointing into the fire.
    c.part(c.rect(1, 63, 9, 64), WOOD, shading=False)
    c.part(c.trapezoid(65, 72, 7, 10, cx=5), LEATHER)
    c.line([(x, 68) for x in range(1, 10)], 3)
    c.part(c.rect(1, 73, 9, 74), WOOD, shading=False)
    c.part(c.rect(0, 75, 2, 76), WOOD, shading=False)
    # The anvil on a stump.
    c.part(c.rect(62, 62, 80, 77), WOOD)
    c.line([(x, 63) for x in range(63, 80)], 0)
    c.line([(70, y) for y in range(65, 77)], 3)
    c.pixels([(66, 66), (75, 70), (67, 73)], mv.shade(WOOD, 0.6))
    c.part(c.rect(66, 52, 76, 61), IRON)
    c.part(c.rect(58, 46, 86, 52) | c.trapezoid(46, 51, 2, 12, cx=88), IRON, gloss=True)
    c.line([(x, 46) for x in range(59, 86)], 0)
    # A hammer resting on the anvil.
    c.part(c.rect(66, 42, 79, 43), WOOD, shading=False)
    c.part(c.rect(62, 39, 66, 45), IRON_LIGHT, shading=False)
    image = c.image()
    # Warm light from the coals on the stones round the mouth.
    tint = np.array([255, 150, 60]) * (0.16 + glow * 0.05)
    for y in range(40, 70):
        for x in range(h, h + 43):
            if image[y, x, 3] and not (h + 8 <= x <= h + 34 and 44 <= y <= 62):
                near = max(0.0, 1.0 - (abs(x - middle) + abs(y - 53)) / 30.0)
                image[y, x, :3] = np.clip(image[y, x, :3] + tint * near, 0, 255)
    return image


SHARD = [
    "....aaS.....",
    "...aAAaS....",
    "..aAAgaa....",
    "..aAgAAa....",
    ".aAAgaa.....",
    ".aAgAAaa....",
    "aaAgaAAAa...",
    ".aaAgAAAaS..",
    "..aaagAAAa..",
    "....aaagaa..",
    "......aaa...",
    "............",
]


def scrap_frames():
    """Four frames of the shard; the glint runs down its green seam."""
    colors = {"A": mv.light(SCRAP), "a": SCRAP, "S": IRON_LIGHT}
    frames = []
    seam = [(x, y) for y, row in enumerate(SHARD) for x, ch in enumerate(row) if ch == "g"]
    seam.sort(key=lambda p: p[1])
    for f in range(4):
        img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
        for y, row in enumerate(SHARD):
            for x, ch in enumerate(row):
                if ch in colors:
                    img.putpixel((x, y), colors[ch] + (255,))
        for i, (x, y) in enumerate(seam):
            bright = i // 2 == f
            img.putpixel((x, y), ((220, 255, 230) if bright else SEAM) + (255,))
        frames.append(outlined(img))
    sheet = Image.new("RGBA", (48, 12), (0, 0, 0, 0))
    for f, img in enumerate(frames):
        sheet.paste(img, (f * 12, 0))
    return sheet


def outlined(img):
    """A dark ring round everything drawn so far."""
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src.getpixel((nx, ny))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break
    return img


def small(rows, colors, size):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colors:
                img.putpixel((x, y), colors[ch] + (255,) if len(colors[ch]) == 3 else colors[ch])
    return img


# 7 x 7 HUD pictures, drawn with their own outline (O).
HUD_SCRAP = [
    "..OOO..",
    ".OAaO..",
    ".OAgaO.",
    "OAgAaO.",
    "OaAgaaO",
    ".OaagO.",
    "..OOO..",
]
# A plate shaped like the hearts beside it, steel with a rivet.
PLATE_FULL = [
    ".OO.OO.",
    "OLLOSSO",
    "OLWSSSO",
    "OLSrSdO",
    ".OSSdO.",
    "..OdO..",
    "...O...",
]
PLATE_EMPTY = [
    ".OO.OO.",
    "O..O..O",
    "O.....O",
    "O.....O",
    ".O...O.",
    "..O.O..",
    "...O...",
]
# 8 x 8 mail shirts, drawn one pixel in from the edge, outlined after.
MAIL = [
    ".MM..MM.",
    "MmMMMMmM",
    "MMmMMmMM",
    ".MMMMMM.",
    ".MmMMmM.",
    ".MMMMMM.",
    ".mMmMmM.",
    ".MMMMMM.",
]


def hud_pictures(root):
    o = OUTLINE
    scrap = {"O": o, "A": mv.light(SCRAP), "a": SCRAP, "g": SEAM}
    small(HUD_SCRAP, scrap, 7).save(root + "assets/ui/hud/hud_scrap.png")
    steel = {"O": o, "L": (236, 240, 250), "W": (255, 255, 255), "S": (170, 180, 200),
             "d": (110, 118, 140), "r": (70, 74, 90)}
    small(PLATE_FULL, steel, 7).save(root + "assets/ui/hud/plate_full.png")
    empty = {"O": (90, 96, 120, 255)}
    small(PLATE_EMPTY, empty, 7).save(root + "assets/ui/hud/plate_empty.png")
    for name, light_, dark in (("icon_mail", (196, 202, 216), (120, 126, 144)),
                               ("icon_star_mail", (118, 112, 150), SEAM)):
        img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
        for y, row in enumerate(MAIL):
            for x, ch in enumerate(row):
                if ch == "M":
                    img.putpixel((1 + x, 1 + y), light_ + (255,))
                elif ch == "m":
                    img.putpixel((1 + x, 1 + y), dark + (255,))
        outlined(img).save(root + f"assets/ui/icons/{name}.png")


def main():
    root = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
    frames = [forge(g) for g in (1, 2, 0)]
    sheet = np.concatenate(frames, axis=1)
    Image.fromarray(sheet, "RGBA").save(root + "assets/sprites/objects/forge.png")
    scrap_frames().save(root + "assets/sprites/items/scrap.png")
    hud_pictures(root)
    if len(sys.argv) > 2:
        img = Image.fromarray(sheet, "RGBA")
        bg = Image.new("RGBA", img.size, (74, 110, 60, 255))
        bg.alpha_composite(img)
        bg.resize((img.width * 4, img.height * 4), Image.NEAREST).save(sys.argv[2])
    print("smithy")


if __name__ == "__main__":
    main()
