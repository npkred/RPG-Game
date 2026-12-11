"""Draws the things of the Lucky Star casino on Market Row.

Run from the project folder:  python3 raw_assets/sprites/make_casino_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/slot_machine.png       2 frames of 40 x 64: a red
                                                slot machine whose lights blink
  assets/sprites/objects/slot_machine_gold.png  the same in gold (high stakes)
  assets/sprites/objects/blackjack_table.png    2 frames of 96 x 56: a green
                                                card table with chips and cards
  assets/sprites/objects/high_low_table.png     the same with purple cloth
  assets/sprites/objects/casino_sign.png        160 x 32: LUCKY STAR in lights,
                                                for the wall inside
  assets/ui/menus/slot_symbols.png              6 pictures of 24 x 24 for the
                                                reels: cherry, bell, coin,
                                                clover, star, crystal
  assets/ui/menus/playing_cards.png             53 cards of 24 x 34 in a grid
                                                of 13 x 5: four rows of ace to
                                                king (hearts, diamonds, clubs,
                                                spades), then the back

Each object stands on the bottom of its picture; frame 2 differs only in its
lights, so the game blinks between the two.
"""

import math
import sys

from PIL import Image

ROOT = sys.argv[1] if len(sys.argv) > 1 else ""
CLEAR = (0, 0, 0, 0)
OUTLINE = (24, 14, 30, 255)
GOLD = (226, 176, 64, 255)
GOLD_DARK = (156, 108, 32, 255)
GOLD_LIGHT = (255, 230, 140, 255)
WHITE = (250, 246, 236, 255)

FONT = {
    "A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"], "J": ["001", "001", "001", "101", "010"],
    "K": ["101", "101", "110", "101", "101"], "L": ["100", "100", "100", "100", "111"],
    "Q": ["010", "101", "101", "110", "011"], "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"], "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"], "Y": ["101", "101", "010", "010", "010"],
    "0": ["010", "101", "101", "101", "010"], "1": ["010", "110", "010", "010", "111"],
    "2": ["110", "001", "010", "100", "111"], "3": ["110", "001", "010", "001", "110"],
    "4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "110", "001", "110"],
    "6": ["011", "100", "110", "101", "010"], "7": ["111", "001", "010", "010", "010"],
    "8": ["010", "101", "010", "101", "010"], "9": ["010", "101", "011", "001", "110"],
    " ": ["000", "000", "000", "000", "000"],
}


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


def stamp(img, rows, x0, y0, color):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in "X1":
                put(img, x0 + i, y0 + j, color)


def outline(img):
    """A dark line round everything drawn."""
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if src.getpixel((x, y))[3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height:
                    if src.getpixel((nx, ny))[3] != 0 and src.getpixel((nx, ny)) != OUTLINE:
                        put(img, x, y, OUTLINE)
                        break


def ellipse(img, cx, cy, rx, ry, color):
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0:
                put(img, x, y, color)


# ---------------------------------------------------------------- symbols
CHERRY = [
    "..........GG....",
    "........GG.G....",
    ".......G...G....",
    "......G....G....",
    ".....G......G...",
    "....G.......G...",
    "..RRR......RRR..",
    ".RRWRR....RRWRR.",
    ".RRRRR....RRRRR.",
    ".RRRRR....RRRRR.",
    "..RRR......RRR..",
]
BELL = [
    "......YY......",
    ".....YYYY.....",
    "....YYWYYY....",
    "...YYWYYYYY...",
    "...YYWYYYYY...",
    "...YYYYYYYY...",
    "..YYYYYYYYYY..",
    "..YYYYYYYYYY..",
    ".YYYYYYYYYYYY.",
    "DDDDDDDDDDDDDD",
    ".....DDDD.....",
    "......DD......",
]
CLOVER = [
    "...GGG..GGG...",
    "..GGHGG.GHGGG.",
    "..GGGGGGGGGG..",
    "...GGGGGGGG...",
    "GGG.GGGGGG.GGG",
    "GHGGGGGGGGGGHG",
    "GGGGGGGGGGGGGG",
    ".GGGGGGGGGGGG.",
    "..GGGG..GGGG..",
    "......DD......",
    ".......DD.....",
    "........DD....",
]


def symbol_sheet():
    img = Image.new("RGBA", (24 * 6, 24), CLEAR)
    colors = {
        "R": (214, 38, 52, 255), "W": (255, 220, 220, 255), "G": (60, 160, 70, 255),
        "H": (150, 230, 130, 255), "Y": (246, 196, 60, 255), "D": (170, 110, 30, 255),
    }

    def draw(rows, ox, oy):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in colors:
                    put(img, ox + i, oy + j, colors[ch])

    # 0 cherry
    draw(CHERRY, 4, 6)
    # 1 bell
    draw(BELL, 24 + 5, 5)
    # 2 coin
    ellipse(img, 48 + 12, 12, 8, 8, GOLD_DARK)
    ellipse(img, 48 + 12, 12, 7, 7, GOLD)
    ellipse(img, 48 + 11, 11, 4, 4, GOLD_LIGHT)
    rect(img, 48 + 11, 8, 48 + 12, 16, GOLD_DARK)
    rect(img, 48 + 9, 9, 48 + 14, 9, GOLD_DARK)
    rect(img, 48 + 9, 15, 48 + 14, 15, GOLD_DARK)
    # 3 clover
    draw(CLOVER, 72 + 5, 6)
    # 4 star
    cx, cy = 96 + 12, 12
    for y in range(24):
        for x in range(96, 120):
            dx, dy = x - cx + 0.5, y - cy + 0.5
            ang = math.atan2(dy, dx)
            r = math.hypot(dx, dy)
            k = (math.cos(5 * (ang + math.pi / 2)) + 1) / 2
            limit = 4.5 + 5.5 * k
            if r <= limit:
                put(img, x, y, (255, 214, 60, 255) if r > limit - 2 else (255, 244, 150, 255))
    # 5 crystal (the alien gem, the jackpot)
    gem = [
        ".....PPPP.....",
        "...PPLLPPPP...",
        "..PLLLPPPPPP..",
        ".PPLLPPPPPPMP.",
        "PPPPPPPPPPMMMP",
        ".PPPPPPPPMMMP.",
        "..PPPPPPMMMP..",
        "...PPPPPMMP...",
        "....PPPPMP....",
        ".....PPPP.....",
        "......PP......",
    ]
    gcol = {"P": (220, 90, 220, 255), "L": (255, 200, 255, 255), "M": (150, 40, 170, 255)}
    for j, row in enumerate(gem):
        for i, ch in enumerate(row):
            if ch in gcol:
                put(img, 120 + 5 + i, 6 + j, gcol[ch])
    outline(img)
    return img


# ---------------------------------------------------------------- cards
SUITS = [
    (["X.X.", "XXXX", "XXXX", ".XX."], (196, 36, 48, 255)),      # hearts
    ([".X..", "XXX.", "XXX.", ".X.."], (196, 36, 48, 255)),      # diamonds
    ([".XX.", "XXXX", ".XX.", ".XX."], (36, 34, 48, 255)),       # clubs
    ([".XX.", "XXXX", "XXXX", ".XX."], (36, 34, 48, 255)),       # spades
]
BIG = {
    0: [
        "..XX.XX..", ".XXXXXXX.", "XXXXXXXXX", "XXXXXXXXX", ".XXXXXXX.", "..XXXXX..",
        "...XXX...", "....X....",
    ],
    1: [
        "....X....", "...XXX...", "..XXXXX..", ".XXXXXXX.", "XXXXXXXXX", ".XXXXXXX.",
        "..XXXXX..", "...XXX...", "....X....",
    ],
    2: [
        "...XXX...", "..XXXXX..", "...XXX...", "XX.XXX.XX", "XXXXXXXXX", "XX..X..XX",
        "....X....", "...XXX...",
    ],
    3: [
        "....X....", "...XXX...", "..XXXXX..", ".XXXXXXX.", "XXXXXXXXX", "XXXXXXXXX",
        ".XX.X.XX.", "....X....", "...XXX...",
    ],
}
RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
CW, CH = 24, 34


def card_blank(fill):
    img = Image.new("RGBA", (CW, CH), CLEAR)
    for y in range(CH):
        for x in range(CW):
            if x in (0, CW - 1) and y in (0, CH - 1):
                continue
            edge = x in (0, CW - 1) or y in (0, CH - 1)
            put(img, x, y, (40, 36, 52, 255) if edge else fill)
    return img


def card_face(rank, suit):
    img = card_blank((246, 240, 222, 255))
    for y in range(2, CH - 1):
        put(img, CW - 2, y, (222, 210, 182, 255))
    for x in range(2, CW - 1):
        put(img, x, CH - 2, (222, 210, 182, 255))
    shape, color = SUITS[suit]
    label = RANKS[rank]
    x = 2
    for ch in label:
        if ch == "1":
            stamp(img, ["1", "1", "1", "1", "1"], x, 2, color)
            x += 2
        else:
            stamp(img, FONT[ch], x, 2, color)
            x += 4
    stamp(img, shape, 2, 8, color)
    big = BIG[suit]
    if rank >= 10:
        # A face card: a gold frame with the letter in it.
        rect(img, 7, 9, 19, 29, (236, 214, 150, 255))
        rect(img, 7, 9, 19, 9, GOLD_DARK)
        rect(img, 7, 29, 19, 29, GOLD_DARK)
        rect(img, 7, 9, 7, 29, GOLD_DARK)
        rect(img, 19, 9, 19, 29, GOLD_DARK)
        letter = [row.replace("1", "X").replace("0", ".") for row in FONT[label]]
        big_letter = []
        for row in letter:
            wide = "".join(ch * 2 for ch in row)
            big_letter += [wide, wide]
        stamp(img, big_letter, 10, 12, color)
        stamp(img, shape, 11, 24, color)
    else:
        stamp(img, big, 8, 14, color)
    return img


def card_back():
    navy, dark = (120, 30, 60, 255), (84, 18, 42, 255)
    img = card_blank(navy)
    for y in range(3, CH - 3):
        for x in range(3, CW - 3):
            if (x + y) % 5 == 0 or (x - y) % 5 == 0:
                put(img, x, y, dark)
    for x in range(3, CW - 3):
        put(img, x, 3, GOLD)
        put(img, x, CH - 4, GOLD)
    for y in range(3, CH - 3):
        put(img, 3, y, GOLD)
        put(img, CW - 4, y, GOLD)
    ellipse(img, 12, 17, 4, 4, GOLD)
    ellipse(img, 12, 17, 2, 2, GOLD_LIGHT)
    return img


def card_sheet():
    img = Image.new("RGBA", (CW * 13, CH * 5), CLEAR)
    for suit in range(4):
        for rank in range(13):
            img.paste(card_face(rank, suit), (rank * CW, suit * CH))
    img.paste(card_back(), (0, 4 * CH))
    return img


# ---------------------------------------------------------------- slot machines
def slot_machine(body, body_dark, body_light, lit):
    w, h = 40, 64
    frames = []
    for frame in range(2):
        img = Image.new("RGBA", (w, h), CLEAR)
        # The cabinet.
        rect(img, 5, 14, 34, 61, body)
        rect(img, 5, 14, 7, 61, body_light)
        rect(img, 32, 14, 34, 61, body_dark)
        rect(img, 4, 58, 35, 63, body_dark)
        # The top with a row of lights.
        rect(img, 7, 4, 32, 13, body_dark)
        ellipse(img, 19, 6, 12, 5, body)
        rect(img, 8, 8, 31, 13, GOLD)
        for i, x in enumerate(range(9, 31, 4)):
            on = (i + frame) % 2 == 0
            put(img, x, 10, lit if on else GOLD_DARK)
            put(img, x + 1, 10, lit if on else GOLD_DARK)
            put(img, x, 11, lit if on else GOLD_DARK)
            put(img, x + 1, 11, lit if on else GOLD_DARK)
        # A star on the crown.
        put(img, 19, 3, GOLD_LIGHT)
        rect(img, 18, 4, 20, 5, GOLD_LIGHT)
        # The window with three reels.
        rect(img, 8, 18, 31, 32, GOLD)
        rect(img, 9, 19, 30, 31, (30, 24, 40, 255))
        for i, rx in enumerate((10, 17, 24)):
            rect(img, rx, 20, rx + 5, 30, WHITE)
            colors = [(214, 38, 52, 255), (246, 196, 60, 255), (220, 90, 220, 255)]
            c = colors[(i + frame) % 3]
            rect(img, rx + 1, 23, rx + 4, 27, c)
        rect(img, 9, 25, 30, 25, (214, 38, 52, 180))
        # The coin tray and the button.
        rect(img, 10, 38, 29, 40, (40, 30, 50, 255))
        rect(img, 11, 36, 15, 37, (230, 60, 60, 255) if frame == 0 else (255, 140, 120, 255))
        rect(img, 24, 36, 28, 37, (60, 160, 230, 255))
        rect(img, 9, 48, 30, 53, (60, 46, 70, 255))
        rect(img, 10, 52, 29, 53, GOLD_DARK)
        put(img, 14, 51, GOLD_LIGHT)
        put(img, 20, 51, GOLD)
        # The lever on the right side.
        rect(img, 35, 24, 37, 34, (150, 150, 160, 255))
        rect(img, 36, 12, 36, 24, (190, 190, 200, 255))
        ellipse(img, 36, 11, 2, 2, (220, 40, 50, 255))
        outline(img)
        frames.append(img)
    out = Image.new("RGBA", (w * 2, h), CLEAR)
    out.paste(frames[0], (0, 0))
    out.paste(frames[1], (w, 0))
    return out


def card_table(felt, felt_dark, felt_light):
    w, h = 96, 56
    frames = []
    for frame in range(2):
        img = Image.new("RGBA", (w, h), CLEAR)
        # Wooden legs and rim.
        for x in (14, 78):
            rect(img, x, 36, x + 4, 53, (90, 56, 34, 255))
        ellipse(img, 48, 26, 46, 22, (120, 74, 44, 255))
        ellipse(img, 48, 25, 44, 20, (160, 104, 62, 255))
        ellipse(img, 48, 25, 40, 17, felt_dark)
        ellipse(img, 48, 24, 39, 16, felt)
        # A gold line on the cloth.
        for x in range(16, 81):
            dy = int(9 * (1 - ((x - 48) / 34.0) ** 2) ** 0.5) if abs(x - 48) <= 34 else 0
            put(img, x, 22 + dy, felt_light)
        # Cards: the dealer's and the player's.
        for cx, cy in ((40, 12), (46, 12), (38, 27), (45, 28)):
            rect(img, cx, cy, cx + 5, cy + 7, WHITE)
            rect(img, cx + 1, cy + 1, cx + 2, cy + 2, (196, 36, 48, 255))
        rect(img, 52, 12, 57, 19, (120, 30, 60, 255))
        # Stacks of chips.
        for i, (cx, cy, c) in enumerate(((22, 22, (220, 50, 50, 255)),
                                         (27, 24, (60, 120, 220, 255)),
                                         (68, 20, (240, 240, 240, 255)),
                                         (72, 23, (40, 40, 50, 255)))):
            for k in range(3 + i % 2):
                ellipse(img, cx, cy - k * 2, 3, 1, c)
                put(img, cx - 2, cy - k * 2, GOLD)
        # A candle that flickers.
        rect(img, 82, 12, 84, 18, (240, 230, 200, 255))
        if frame == 0:
            rect(img, 83, 9, 83, 11, (255, 200, 80, 255))
            put(img, 83, 8, (255, 240, 180, 255))
        else:
            rect(img, 82, 10, 83, 11, (255, 200, 80, 255))
            put(img, 82, 9, (255, 240, 180, 255))
        outline(img)
        frames.append(img)
    out = Image.new("RGBA", (w * 2, h), CLEAR)
    out.paste(frames[0], (0, 0))
    out.paste(frames[1], (w, 0))
    return out


def casino_sign():
    w, h = 160, 32
    img = Image.new("RGBA", (w, h), CLEAR)
    rect(img, 2, 2, w - 3, h - 3, (70, 30, 90, 255))
    rect(img, 4, 4, w - 5, h - 5, (40, 16, 56, 255))
    for x in range(4, w - 4, 6):
        put(img, x, 3, (255, 246, 190, 255))
        put(img, x + 3, h - 4, (255, 246, 190, 255))
    text = "LUCKY STAR"
    x = 12
    for ch in text:
        rows = FONT[ch]
        for j, row in enumerate(rows):
            for i, bit in enumerate(row):
                if bit == "1":
                    rect(img, x + i * 3, 9 + j * 3, x + i * 3 + 1, 9 + j * 3 + 1, GOLD_LIGHT)
                    put(img, x + i * 3 + 2, 9 + j * 3 + 2, GOLD_DARK)
        x += 13
    outline(img)
    return img


def main():
    slot_machine((176, 40, 52, 255), (120, 24, 36, 255), (220, 90, 90, 255),
                 (255, 246, 190, 255)).save(ROOT + "assets/sprites/objects/slot_machine.png")
    slot_machine((206, 156, 50, 255), (150, 100, 28, 255), (250, 214, 110, 255),
                 (255, 120, 220, 255)).save(ROOT + "assets/sprites/objects/slot_machine_gold.png")
    card_table((40, 120, 70, 255), (26, 84, 50, 255), (226, 186, 84, 255)).save(
        ROOT + "assets/sprites/objects/blackjack_table.png")
    card_table((110, 50, 140, 255), (76, 30, 100, 255), (226, 186, 84, 255)).save(
        ROOT + "assets/sprites/objects/high_low_table.png")
    casino_sign().save(ROOT + "assets/sprites/objects/casino_sign.png")
    symbol_sheet().save(ROOT + "assets/ui/menus/slot_symbols.png")
    card_sheet().save(ROOT + "assets/ui/menus/playing_cards.png")


if __name__ == "__main__":
    main()
