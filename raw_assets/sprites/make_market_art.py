"""Draws the two new buildings of the village's Market Square: the Lucky Star
casino and Hearth & Home, the furniture shop.

Run from the project folder:  python3 raw_assets/sprites/make_market_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/casino.png          192 x 160, the Lucky Star: purple
                                             walls, gold trim, a sign of light
                                             bulbs and a red carpet at the door
  assets/sprites/objects/furniture_shop.png  176 x 128, Hearth & Home: a
                                             timber shop with a green awning
                                             and a window full of furniture

Like the other houses, the door is at the middle of the bottom edge and the
bottom row of the picture is the ground.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (30, 20, 28, 255)
CLEAR = (0, 0, 0, 0)

# A small block font (5 x 7) for the signs.
FONT = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    "&": ["01100", "10010", "10100", "01000", "10101", "10010", "01101"],
    " ": ["000", "000", "000", "000", "000", "000", "000"],
}


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


def text_width(text):
    return sum(len(FONT[c][0]) + 1 for c in text) - 1


def write(img, x, y, text, color, shadow=None):
    for c in text:
        rows = FONT[c]
        for dy, row in enumerate(rows):
            for dx, bit in enumerate(row):
                if bit == "1":
                    if shadow:
                        put(img, x + dx + 1, y + dy + 1, shadow)
                    put(img, x + dx, y + dy, color)
        x += len(rows[0]) + 1


def outline(img):
    solid = {(x, y) for y in range(img.height) for x in range(img.width)
             if img.getpixel((x, y))[3] > 0}
    for y in range(img.height):
        for x in range(img.width):
            if (x, y) in solid:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) in solid:
                    put(img, x, y, OUTLINE)
                    break


def stone_base(img, x0, y0, x1, y1, dark, mid, light):
    rect(img, x0, y0, x1, y1, mid)
    for y in range(y0, y1 + 1, 5):
        rect(img, x0, y, x1, y, dark)
        shift = 0 if (y - y0) // 5 % 2 == 0 else 6
        for x in range(x0 + shift, x1 + 1, 12):
            rect(img, x, y, x, min(y + 4, y1), dark)
            put(img, x + 1, y + 1, light)


def window(img, x0, y0, w, h, frame, glass, glow):
    rect(img, x0, y0, x0 + w - 1, y0 + h - 1, frame)
    rect(img, x0 + 2, y0 + 2, x0 + w - 3, y0 + h - 3, glass)
    rect(img, x0 + 2, y0 + 2, x0 + w - 3, y0 + 3, glow)
    rect(img, x0 + w // 2, y0 + 2, x0 + w // 2, y0 + h - 3, frame)
    rect(img, x0 + 2, y0 + h // 2, x0 + w - 3, y0 + h // 2, frame)


def star(img, cx, cy, color, size=2):
    for i in range(-size, size + 1):
        put(img, cx + i, cy, color)
        put(img, cx, cy + i, color)
    put(img, cx - 1, cy - 1, color)
    put(img, cx + 1, cy - 1, color)
    put(img, cx - 1, cy + 1, color)
    put(img, cx + 1, cy + 1, color)


def draw_casino():
    w, h = 192, 160
    img = Image.new("RGBA", (w, h), CLEAR)
    wall_dark = (62, 36, 92, 255)
    wall = (98, 58, 140, 255)
    wall_light = (128, 84, 172, 255)
    gold_dark = (156, 108, 32, 255)
    gold = (226, 176, 64, 255)
    gold_light = (255, 230, 140, 255)
    bulb = (255, 246, 190, 255)
    bulb_off = (200, 150, 70, 255)
    # The roof: a flat top with a gold cornice.
    rect(img, 4, 36, w - 5, 44, gold)
    rect(img, 4, 36, w - 5, 37, gold_light)
    rect(img, 4, 44, w - 5, 44, gold_dark)
    rect(img, 8, 30, w - 9, 35, wall_dark)
    # The walls.
    rect(img, 8, 45, w - 9, h - 18, wall)
    for x in range(8, w - 8, 16):
        rect(img, x, 45, x + 1, h - 18, wall_light)
        rect(img, x + 2, 45, x + 2, h - 18, wall_dark)
    # Gold pillars at the corners and by the door.
    for x in (8, w - 17, 72, w - 81):
        rect(img, x, 45, x + 8, h - 18, gold)
        rect(img, x, 45, x + 1, h - 18, gold_light)
        rect(img, x + 7, 45, x + 8, h - 18, gold_dark)
        rect(img, x - 1, 45, x + 9, 48, gold_light)
    # A stone base.
    stone_base(img, 6, h - 17, w - 7, h - 1, (70, 64, 80, 255), (110, 104, 122, 255),
               (150, 146, 160, 255))
    # The big sign on the roof, framed in light bulbs.
    sx0, sy0, sx1, sy1 = 34, 2, w - 35, 30
    rect(img, sx0, sy0, sx1, sy1, (46, 22, 70, 255))
    rect(img, sx0, sy0, sx1, sy0 + 1, gold)
    rect(img, sx0, sy1 - 1, sx1, sy1, gold)
    rect(img, sx0, sy0, sx0 + 1, sy1, gold)
    rect(img, sx1 - 1, sy0, sx1, sy1, gold)
    for i, x in enumerate(range(sx0 + 4, sx1 - 2, 6)):
        put(img, x, sy0 + 1, bulb if i % 2 == 0 else bulb_off)
        put(img, x, sy1 - 1, bulb_off if i % 2 == 0 else bulb)
    for i, y in enumerate(range(sy0 + 5, sy1 - 2, 6)):
        put(img, sx0 + 1, y, bulb)
        put(img, sx1 - 1, y, bulb)
    words = "LUCKY STAR"
    write(img, (w - text_width(words)) // 2, 7, words, gold_light, (140, 60, 40, 255))
    write(img, (w - text_width("CASINO")) // 2, 17, "CASINO", (255, 140, 200, 255),
          (110, 30, 80, 255))
    star(img, sx0 + 9, 16, gold_light)
    star(img, sx1 - 9, 16, gold_light)
    # Arched windows with warm light and a star on the glass.
    for x in (24, 46, w - 66, w - 44):
        window(img, x, 62, 18, 30, gold_dark, (255, 190, 110, 255), (255, 236, 170, 255))
        rect(img, x, 60, x + 17, 61, gold)
    for x in (24, 46, w - 66, w - 44):
        window(img, x, 102, 18, 24, gold_dark, (240, 160, 90, 255), (255, 220, 150, 255))
    # The doors: tall, gold-framed, with a big star over them.
    dx0, dx1 = 82, w - 83
    rect(img, dx0 - 2, 70, dx1 + 2, h - 18, gold)
    rect(img, dx0, 74, dx1, h - 18, (120, 24, 44, 255))
    rect(img, (dx0 + dx1) // 2, 74, (dx0 + dx1) // 2, h - 18, (70, 10, 26, 255))
    for x in (dx0 + 3, dx1 - 6):
        rect(img, x, 80, x + 3, 128, (150, 40, 60, 255))
    put(img, (dx0 + dx1) // 2 - 2, 112, gold_light)
    put(img, (dx0 + dx1) // 2 + 2, 112, gold_light)
    star(img, (dx0 + dx1) // 2, 58, gold_light, 4)
    star(img, (dx0 + dx1) // 2, 58, (255, 255, 255, 255), 1)
    # A red carpet down the steps.
    rect(img, dx0 - 4, h - 17, dx1 + 4, h - 1, (176, 30, 50, 255))
    rect(img, dx0 - 4, h - 17, dx0 - 3, h - 1, gold)
    rect(img, dx1 + 3, h - 17, dx1 + 4, h - 1, gold)
    rect(img, dx0 - 2, h - 9, dx1 + 2, h - 9, (130, 20, 36, 255))
    # Lamps either side of the door.
    for x in (dx0 - 10, dx1 + 7):
        rect(img, x, 84, x + 3, 92, gold_dark)
        rect(img, x, 84, x + 3, 89, bulb)
    outline(img)
    img.save(ROOT + "assets/sprites/objects/casino.png")


def draw_furniture_shop():
    w, h = 176, 128
    img = Image.new("RGBA", (w, h), CLEAR)
    roof_dark = (92, 52, 36, 255)
    roof = (140, 82, 50, 255)
    roof_light = (178, 116, 72, 255)
    wall = (226, 206, 168, 255)
    wall_dark = (190, 166, 128, 255)
    beam = (98, 62, 38, 255)
    # A shingle roof.
    for row in range(8):
        y = 6 + row * 5
        inset = max(0, 7 - row) * 2
        rect(img, 6 + inset, y, w - 7 - inset, y + 4, roof)
        rect(img, 6 + inset, y, w - 7 - inset, y, roof_light)
        for x in range(6 + inset + (row % 2) * 4, w - 7 - inset, 8):
            rect(img, x, y + 1, x, y + 4, roof_dark)
    rect(img, 4, 46, w - 5, 48, roof_dark)
    # A chimney.
    rect(img, w - 40, 0, w - 30, 12, (150, 70, 60, 255))
    rect(img, w - 42, 0, w - 28, 2, (110, 50, 44, 255))
    # Timber-framed walls.
    rect(img, 10, 49, w - 11, h - 14, wall)
    for x in (10, 52, w - 53, w - 15):
        rect(img, x, 49, x + 4, h - 14, beam)
    rect(img, 10, 49, w - 11, 52, beam)
    for y in range(56, h - 14, 9):
        rect(img, 15, y, 51, y, wall_dark)
        rect(img, w - 48, y, w - 16, y, wall_dark)
    # A stone base.
    stone_base(img, 8, h - 13, w - 9, h - 1, (84, 80, 88, 255), (128, 124, 132, 255),
               (166, 162, 170, 255))
    # A green awning over the big window.
    for x in range(56, w - 56):
        stripe = (60, 140, 80, 255) if (x // 7) % 2 == 0 else (236, 230, 206, 255)
        rect(img, x, 54, x, 62, stripe)
        if (x % 7) in (2, 3, 4):
            put(img, x, 63, stripe)
    # The big window with a chair, a lamp and a rug on show.
    gx0, gy0, gx1, gy1 = 58, 66, w - 59, 96
    rect(img, gx0 - 2, gy0 - 2, gx1 + 2, gy1 + 2, beam)
    rect(img, gx0, gy0, gx1, gy1, (120, 170, 190, 255))
    rect(img, gx0, gy0, gx1, gy0 + 2, (196, 228, 236, 255))
    # The rug.
    rect(img, gx0 + 4, gy1 - 6, gx0 + 26, gy1 - 2, (176, 60, 60, 255))
    rect(img, gx0 + 6, gy1 - 5, gx0 + 24, gy1 - 3, (226, 170, 80, 255))
    # The chair.
    rect(img, gx0 + 10, gy0 + 10, gx0 + 12, gy1 - 6, (130, 80, 44, 255))
    rect(img, gx0 + 10, gy0 + 18, gx0 + 20, gy0 + 20, (170, 110, 60, 255))
    rect(img, gx0 + 19, gy0 + 20, gx0 + 20, gy1 - 6, (130, 80, 44, 255))
    # The lamp.
    lx = gx1 - 12
    rect(img, lx, gy0 + 12, lx + 1, gy1 - 3, (80, 70, 60, 255))
    rect(img, lx - 4, gy0 + 6, lx + 5, gy0 + 12, (250, 220, 130, 255))
    rect(img, lx - 3, gy1 - 3, lx + 4, gy1 - 2, (80, 70, 60, 255))
    # The door on the left side of the front.
    dx0 = 24
    rect(img, dx0 - 2, 72, dx0 + 20, h - 14, beam)
    rect(img, dx0, 74, dx0 + 18, h - 14, (70, 120, 80, 255))
    rect(img, dx0 + 2, 77, dx0 + 16, 90, (140, 190, 200, 255))
    put(img, dx0 + 15, 100, (230, 200, 90, 255))
    # A hanging sign with a chair on it, over the door.
    rect(img, dx0 - 4, 60, dx0 + 22, 69, (110, 70, 40, 255))
    rect(img, dx0 - 3, 61, dx0 + 21, 68, (236, 214, 160, 255))
    write(img, dx0 - 1, 62, "HOME", beam)
    # A window on the right side.
    window(img, w - 44, 70, 22, 22, beam, (255, 200, 120, 255), (255, 236, 180, 255))
    # The shop's name under the roof.
    words = "HEARTH & HOME"
    write(img, (w - text_width(words)) // 2, 38, words, (255, 240, 200, 255), roof_dark)
    # A potted plant and a stool by the door.
    rect(img, 8, h - 12, 16, h - 4, (170, 90, 60, 255))
    rect(img, 6, h - 24, 18, h - 13, (70, 150, 70, 255))
    rect(img, 9, h - 26, 15, h - 24, (100, 180, 90, 255))
    outline(img)
    img.save(ROOT + "assets/sprites/objects/furniture_shop.png")


if __name__ == "__main__":
    draw_casino()
    draw_furniture_shop()
    print("market art written")
