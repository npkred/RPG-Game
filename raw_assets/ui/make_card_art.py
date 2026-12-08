"""Draws the playing cards of the High or Low card game in the Salty Gull.

Run from the project folder:  python3 raw_assets/ui/make_card_art.py

Writes assets/ui/menus/cards.png: 10 frames of 28 x 40 side by side. Frame 0
is the back of a card (dark blue with a gold lattice); frames 1 to 9 are the
cards 1 to 9: cream, the number in two corners and as many red suns as the
number (one big sun on the 1). src/ui/cards/card_game.gd shows frame N for
card N.
"""

from pathlib import Path

from PIL import Image

W, H = 28, 40
OUT = Path("assets/ui/menus/cards.png")

EDGE = (40, 36, 52, 255)
CREAM = (244, 236, 214, 255)
CREAM_SHADE = (222, 210, 182, 255)
RED = (186, 40, 48, 255)
RED_LIGHT = (236, 96, 84, 255)
INK = (40, 36, 52, 255)
NAVY = (34, 48, 96, 255)
NAVY_DARK = (22, 30, 64, 255)
GOLD = (226, 186, 84, 255)

DIGITS = {
    1: ["010", "110", "010", "010", "111"],
    2: ["110", "001", "010", "100", "111"],
    3: ["110", "001", "010", "001", "110"],
    4: ["101", "101", "111", "001", "001"],
    5: ["111", "100", "110", "001", "110"],
    6: ["011", "100", "110", "101", "010"],
    7: ["111", "001", "010", "010", "010"],
    8: ["010", "101", "010", "101", "010"],
    9: ["010", "101", "011", "001", "110"],
}

SUN = ["..X..", ".XXX.", "XXXXX", ".XXX.", "..X.."]
BIG_SUN = [
    "....X....",
    "..X.X.X..",
    "...XXX...",
    ".XXXXXXX.",
    "XXXXXXXXX",
    ".XXXXXXX.",
    "...XXX...",
    "..X.X.X..",
    "....X....",
]

# Where the suns go on each card (their middles), inside the card.
LEFT, MID, RIGHT = 9, 14, 19
PIPS = {
    2: [(MID, 11), (MID, 29)],
    3: [(MID, 11), (MID, 20), (MID, 29)],
    4: [(LEFT, 11), (RIGHT, 11), (LEFT, 29), (RIGHT, 29)],
    5: [(LEFT, 11), (RIGHT, 11), (MID, 20), (LEFT, 29), (RIGHT, 29)],
    6: [(x, y) for y in (11, 20, 29) for x in (LEFT, RIGHT)],
    7: [(x, y) for y in (11, 20, 29) for x in (LEFT, RIGHT)] + [(MID, 15)],
    8: [(x, y) for y in (11, 20, 29) for x in (LEFT, RIGHT)] + [(MID, 15), (MID, 25)],
    9: [(x, y) for y in (10, 16, 24, 30) for x in (LEFT, RIGHT)] + [(MID, 20)],
}


def blank(fill):
    """A card shape: a dark edge with the corners cut, filled with fill."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    for y in range(H):
        for x in range(W):
            corner = (x in (0, W - 1)) and (y in (0, H - 1))
            if corner:
                continue
            edge = x in (0, W - 1) or y in (0, H - 1)
            edge = edge or (x in (1, W - 2) and y in (1, H - 2))
            px[x, y] = EDGE if edge else fill
    return img, px


def stamp(px, rows, x0, y0, color, light=None):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in "X1":
                px[x0 + i, y0 + j] = color
    if light is not None:
        px[x0 + len(rows[0]) // 2, y0 + 1] = light


def face(number):
    img, px = blank(CREAM)
    # A soft shade along the right and bottom inside the edge.
    for y in range(2, H - 2):
        px[W - 3, y] = CREAM_SHADE
    for x in range(2, W - 2):
        px[x, H - 3] = CREAM_SHADE
    digit = DIGITS[number]
    stamp(px, digit, 3, 3, INK)
    flipped = [row[::-1] for row in digit[::-1]]
    stamp(px, flipped, W - 6, H - 8, INK)
    if number == 1:
        stamp(px, BIG_SUN, MID - 4, 16, RED, RED_LIGHT)
    else:
        for cx, cy in PIPS[number]:
            stamp(px, SUN, cx - 2, cy - 2, RED, RED_LIGHT)
    return img


def back():
    img, px = blank(NAVY)
    for y in range(3, H - 3):
        for x in range(3, W - 3):
            if (x + y) % 6 == 0 or (x - y) % 6 == 0:
                px[x, y] = NAVY_DARK
    for x in range(3, W - 3):
        px[x, 3] = GOLD
        px[x, H - 4] = GOLD
    for y in range(3, H - 3):
        px[3, y] = GOLD
        px[W - 4, y] = GOLD
    stamp(px, BIG_SUN, MID - 4, 16, GOLD)
    return img


def main():
    sheet = Image.new("RGBA", (W * 10, H), (0, 0, 0, 0))
    sheet.paste(back(), (0, 0))
    for number in range(1, 10):
        sheet.paste(face(number), (W * number, 0))
    sheet.save(OUT)
    print("wrote", OUT, sheet.size)


if __name__ == "__main__":
    main()
