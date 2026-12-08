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
                                           the Horned Brute's horn, the
                                           Burrower Queen's fang, the Great
                                           Hopper's crest, the Crypt Warden's
                                           broken blade, the Overmind's eye in
                                           a jar, and the champion's cup.

Needs Python 3 with Pillow. From the project folder:
    python3 raw_assets/sprites/make_trophy_art.py .
Add a second path to also save an enlarged preview of a full cabinet.
"""

import math
import sys

from PIL import Image, ImageDraw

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


def horn(d, img):
    bone, tip = (232, 220, 188), (176, 160, 128)
    d.polygon([(6, 18), (12, 18), (12, 12), (14, 7), (15, 2), (12, 4), (9, 9), (7, 13)],
              fill=rgba(bone))
    for y, x0 in ((13, 7), (10, 9), (7, 11)):
        d.line([(x0, y), (x0 + 3, y)], fill=rgba(tip))
    d.line([(14, 3), (15, 2)], fill=rgba(tip))


def fang(d, img):
    """A curved mandible, base on the stand and point up and to the right,
    with little teeth along its inner edge."""
    chitin, root = (196, 124, 58), (112, 62, 36)
    for y in range(1, 20):
        for x in range(3, 17):
            dx, dy = x + 0.5 - 12.5, y + 0.5 - 10.0
            dist = math.hypot(dx, dy)
            a = math.degrees(math.atan2(dy, -dx))
            if not -110 <= a <= 90:
                continue
            s = (90 - a) / 200
            inner = 3.4 + 5.0 * s ** 1.6
            if any(abs(s - t) < 0.04 for t in (0.34, 0.5, 0.65)):
                inner -= 2.4
            if inner <= dist <= 8.8:
                img.putpixel((x, y), rgba(root if s < 0.1 else chitin))


def crest(d, img):
    red, dark = (214, 56, 48), (140, 30, 34)
    d.polygon([(9, 18), (3, 6), (6, 9), (7, 2), (9, 8), (11, 1), (12, 8), (14, 3), (14, 9),
               (17, 6), (11, 18)], fill=rgba(red))
    for x, y in ((6, 11), (9, 12), (12, 11)):
        d.line([(x, y), (x + 1, y + 4)], fill=rgba(dark))
    d.rectangle([8, 16, 11, 18], fill=rgba((90, 60, 50)))


def blade(d, img):
    steel, purple = (176, 186, 204), (150, 70, 170)
    # The broken blade, point up and snapped off, in a purple growth.
    d.polygon([(8, 15), (8, 5), (10, 2), (12, 4), (11, 6), (12, 15)], fill=rgba(steel))
    d.line([(9, 6), (9, 14)], fill=rgba((230, 236, 246)))
    d.rectangle([5, 15, 15, 16], fill=rgba((112, 98, 70)))
    d.ellipse([5, 15, 10, 19], fill=rgba(purple))
    d.ellipse([10, 16, 15, 19], fill=rgba(purple))
    img.putpixel((7, 16), rgba((214, 130, 230)))
    img.putpixel((12, 17), rgba((214, 130, 230)))


def eye(d, img):
    glass, liquid = (150, 200, 210), (70, 170, 100)
    d.rectangle([4, 4, 15, 18], fill=rgba(glass))
    d.rectangle([5, 7, 14, 17], fill=rgba(liquid))
    d.rectangle([5, 2, 14, 4], fill=rgba((110, 110, 120)))
    d.ellipse([6, 8, 13, 15], fill=rgba((236, 244, 220)))
    d.ellipse([8, 10, 11, 13], fill=rgba((160, 40, 160)))
    img.putpixel((9, 11), rgba((20, 10, 24)))
    d.line([(5, 6), (5, 16)], fill=rgba((214, 240, 246)))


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


TROPHIES = [horn, fang, crest, blade, eye, cup]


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
