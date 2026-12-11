"""Draws the trophy shelf in the hero's cottage and the six trophies that
stand on it, one for each boss beaten and one for the Champion's Trial
(src/entities/objects/trophy_shelf.gd). Dark outline, lit from the top left,
like the other objects.

Writes into <project folder> (normally "."), overwriting the old pictures:

  assets/sprites/objects/trophy_shelf.png  64 x 70: a wooden cabinet with
                                           two shelves of three places, a
                                           little brass plaque under each.
  assets/sprites/objects/trophies.png      120 x 24: six frames of 20 x 24,
                                           each trophy on its own stand, the
                                           stand's foot on the bottom row:
                                           Thornmaw's thorn, King Pincer's
                                           claw, Cinderhulk's heart stone,
                                           Captain Vex's hat, Thalassor's
                                           scale, and the champion's cup.
Needs Python 3 with Pillow. From the project folder:
    python3 raw_assets/sprites/make_trophy_art.py .
Add a second path to also save an enlarged preview of a full cabinet.
"""

import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_art import BASALT, CORAL, GRASS, GREY, INK, ORANGE, RED, SEA, SHALLOW, YELLOW  # noqa: E402

OUTLINE = (20, 14, 18, 255)
WOOD = (118, 76, 44)
WOOD_DARK = (78, 48, 30)
WOOD_LIGHT = (156, 106, 64)
BRASS = (214, 170, 72)
BRASS_DARK = (150, 110, 40)

# Where the six trophies stand in the cabinet: three on the upper board, three
# on the lower one. Each is the middle of the place and the row the trophy's
# stand rests on (the top of the board). trophy_shelf.gd has the same numbers.
SLOT_X = [14, 32, 50]
BOARD_Y = [31, 60]
SLOTS = [(x, y) for y in BOARD_Y for x in SLOT_X]


def rgba(color):
    return color + (255,) if len(color) == 3 else color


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


def shade(img, light, dark):
    """Lightens the top-left edge of each shape and darkens its bottom-right
    edge (pixels next to empty ones)."""
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            p = src.getpixel((x, y))
            if not p[3]:
                continue

            def empty(dx, dy):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < img.width and 0 <= ny < img.height):
                    return True
                return src.getpixel((nx, ny))[3] == 0

            if empty(-1, 0) or empty(0, -1):
                img.putpixel((x, y), rgba(light(p[:3])))
            elif empty(1, 0) or empty(0, 1):
                img.putpixel((x, y), rgba(dark(p[:3])))
    return img


def lighter(c):
    return tuple(min(255, int(v * 1.25 + 18)) for v in c)


def darker(c):
    return tuple(int(v * 0.68) for v in c)


def stand(d):
    """The little wooden stand every trophy rests on (bottom of the frame)."""
    d.rectangle([4, 20, 15, 22], fill=rgba(WOOD))
    d.rectangle([6, 19, 13, 19], fill=rgba(WOOD_LIGHT))


def frame(draw_trophy):
    img = Image.new("RGBA", (20, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stand(d)
    draw_trophy(d, img)
    img = shade(img, lighter, darker)
    return outlined(img)


def thorn(d, img):
    """Thornmaw's thorn: a great curved jungle thorn, green with a red tip."""
    d.polygon([(5, 18), (13, 18), (12, 14), (12, 9), (13, 5), (16, 1), (10, 4), (8, 9),
               (6, 13)], fill=rgba(GRASS[1]))
    d.line([(8, 16), (9, 11), (11, 6)], fill=rgba(GRASS[3]))
    d.polygon([(13, 5), (16, 1), (12, 3)], fill=rgba(RED[2]))
    img.putpixel((12, 4), rgba(RED[1]))
    # A little side thorn.
    d.polygon([(12, 12), (15, 10), (12, 10)], fill=rgba(GRASS[2]))


def claw(d, img):
    """King Pincer's claw: a coral-red pincer standing open."""
    d.ellipse([4, 9, 15, 18], fill=rgba(RED[2]))
    d.polygon([(4, 12), (4, 6), (6, 2), (8, 1), (9, 4), (8, 9), (7, 12)], fill=rgba(RED[2]))
    d.polygon([(11, 10), (12, 6), (14, 3), (16, 4), (15, 9), (14, 11)], fill=rgba(RED[2]))
    for x, y in ((7, 13), (11, 15), (9, 11), (6, 5)):
        img.putpixel((x, y), rgba(CORAL[2]))
    d.line([(5, 16), (13, 16)], fill=rgba(RED[1]))


def heart_stone(d, img):
    """Cinderhulk's heart stone: a lump of basalt with glowing cracks."""
    d.ellipse([3, 5, 16, 19], fill=rgba(BASALT[1]))
    d.ellipse([7, 9, 12, 14], fill=rgba(ORANGE[0]))
    d.ellipse([8, 10, 11, 13], fill=rgba(YELLOW[0]))
    for line in (((9, 9), (8, 6)), ((12, 11), (15, 9)), ((10, 14), (11, 17)),
                 ((7, 12), (4, 13))):
        d.line(line, fill=rgba(ORANGE[1]))
    img.putpixel((9, 11), rgba(YELLOW[1]))


def hat(d, img):
    """Captain Vex's hat: a black tricorn with a gold trim and a red feather,
    on a peg."""
    d.rectangle([9, 14, 10, 19], fill=rgba((120, 80, 48)))
    d.polygon([(5, 11), (6, 6), (10, 4), (14, 6), (15, 11)], fill=rgba(INK[2]))
    d.polygon([(1, 10), (18, 10), (16, 14), (10, 12), (3, 14)], fill=rgba(GREY[0]))
    d.line([(2, 10), (17, 10)], fill=rgba(YELLOW[0]))
    d.line([(13, 6), (15, 3), (17, 1)], fill=rgba(RED[2]))
    d.line([(14, 6), (16, 3)], fill=rgba(RED[3]))
    img.putpixel((10, 7), rgba((236, 236, 236)))


def scale(d, img):
    """Thalassor's scale: a big sea-blue scale shining like a shell, in a
    little holder."""
    d.polygon([(4, 4), (8, 2), (11, 2), (15, 4), (16, 9), (13, 15), (10, 17), (7, 15),
               (4, 9)], fill=rgba(SEA[2]))
    for y, (x0, x1) in ((6, (6, 13)), (9, (6, 13)), (12, (8, 11))):
        d.line([(x0, y), (x1, y)], fill=rgba(SEA[3]))
    d.line([(6, 4), (8, 3)], fill=rgba(SEA[5]))
    for x, y in ((7, 7), (12, 10), (9, 13)):
        img.putpixel((x, y), rgba(SHALLOW[1]))
    d.rectangle([7, 16, 12, 18], fill=rgba((120, 80, 48)))


def cup(d, img):
    gold, dark = (240, 196, 70), (170, 120, 30)
    d.polygon([(4, 3), (15, 3), (14, 8), (12, 11), (7, 11), (5, 8)], fill=rgba(gold))
    d.rectangle([9, 11, 10, 15], fill=rgba(dark))
    d.rectangle([6, 16, 13, 18], fill=rgba(gold))
    d.line([(2, 4), (2, 7)], fill=rgba(gold))
    d.line([(17, 4), (17, 7)], fill=rgba(gold))
    d.line([(3, 8), (4, 9)], fill=rgba(gold))
    d.line([(16, 8), (15, 9)], fill=rgba(gold))
    img.putpixel((7, 5), rgba((255, 248, 210)))
    img.putpixel((8, 5), rgba((255, 248, 210)))


TROPHIES = [thorn, claw, heart_stone, hat, scale, cup]


def shelf():
    img = Image.new("RGBA", (64, 70), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # The back panel, then the top board, the two shelf boards and the sides.
    d.rectangle([3, 5, 60, 64], fill=rgba(WOOD_DARK))
    for x in range(12, 60, 14):
        d.line([(x, 6), (x, 63)], fill=rgba(darker(WOOD_DARK)))
    d.rectangle([0, 0, 63, 5], fill=rgba(WOOD))
    for board in BOARD_Y:
        d.rectangle([0, board, 63, board + 4], fill=rgba(WOOD))
    d.rectangle([0, 0, 3, 67], fill=rgba(WOOD))
    d.rectangle([60, 0, 63, 67], fill=rgba(WOOD))
    img = shade(img, lighter, darker)
    d = ImageDraw.Draw(img)
    for x, board in SLOTS:
        d.rectangle([x - 3, board + 1, x + 2, board + 3], fill=rgba(BRASS))
        d.line([(x + 2, board + 1), (x + 2, board + 3)], fill=rgba(BRASS_DARK))
    return outlined(img)


def main():
    root = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
    sheet = Image.new("RGBA", (120, 24), (0, 0, 0, 0))
    for i, draw_trophy in enumerate(TROPHIES):
        sheet.paste(frame(draw_trophy), (i * 20, 0))
    sheet.save(root + "assets/sprites/objects/trophies.png")
    board = shelf()
    board.save(root + "assets/sprites/objects/trophy_shelf.png")
    if len(sys.argv) > 2:
        full = board.copy()
        for i, (x, board) in enumerate(SLOTS):
            full.alpha_composite(sheet.crop((i * 20, 0, i * 20 + 20, 24)), (x - 10, board - 22))
        bg = Image.new("RGBA", full.size, (190, 160, 120, 255))
        bg.alpha_composite(full)
        bg.resize((full.width * 5, full.height * 5), Image.NEAREST).save(sys.argv[2])
    print("trophies")


if __name__ == "__main__":
    main()
