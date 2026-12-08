"""Draws the hero's arrow turned 32 ways: assets/sprites/weapons/arrow_turns.png.

Arrows fly at any angle (the bow aims exactly at the mouse pointer). A small
pixel-art picture turned by the game itself looks ragged, so this script
draws the arrow already turned, in 32 steps of 11.25 degrees, each in its own
20 x 20 cell, side by side in one row (640 x 20). The game shows the cell
nearest to the way the arrow flies (src/entities/projectiles/arrow.gd).

Cell 0 points right, and each next cell is turned a little further
clockwise: cell 8 points down, cell 16 left, cell 24 up.

- Cell 0 is the owner's straight arrow, assets/sprites/weapons/arrow.png
  (16 x 5): a steel head, a dark shaft, and red and yellow feathers.
- Cells 1 and 2 are drawn from it, column by column, along a sloping line.
- Cell 3 is drawn by hand below (F3), and cell 4 (the diagonal) pixel by
  pixel from a list of spots.
- Cells 5 to 7 are cells 3 to 1 mirrored across the diagonal, and every
  quarter turn after that is the first eight cells turned by 90 degrees, so
  the arrow looks the same whichever way it flies.

After redrawing arrow.png, run it again from the project folder:
    python3 raw_assets/sprites/make_arrow_art.py
"""

import math
from pathlib import Path

from PIL import Image

SOURCE = Path("assets/sprites/weapons/arrow.png")
OUT = Path("assets/sprites/weapons/arrow_turns.png")
CELL = 20
TURNS = 32

OUTLINE = (6, 6, 8, 255)
RED = (180, 32, 42, 255)
YELLOW = (255, 252, 64, 255)
STEEL = (74, 84, 98, 255)
SHAFT = (66, 36, 51, 255)
LETTERS = {"R": RED, "Y": YELLOW, "S": STEEL, "E": SHAFT}

# The straight arrow's columns from the feathers to the point: what is above
# the shaft, on it and below it (None: empty). The outline is added later.
COLUMNS = (
    [(RED, None, RED), (YELLOW, None, YELLOW), (RED, RED, RED), (YELLOW, RED, YELLOW)]
    + [(None, SHAFT, None)] * 8
    + [(STEEL, STEEL, STEEL), (None, STEEL, None)]
)

# Cell 3 (33.75 degrees), by hand: R red, Y yellow, S steel, E shaft.
F3 = [
    "",
    "",
    "",
    "",
    "",
    "...R",
    "....YR",
    "...R.RY",
    "....YRR",
    "......YEE",
    ".........E",
    "..........EE",
    "............ES",
    ".............SS",
    ".............S",
]

# Cell 4 (the diagonal, pointing down and to the right): (x, y) spots.
DIAGONAL_HEAD = [(15, 15), (15, 14), (15, 13), (14, 15), (14, 14), (13, 15)]
DIAGONAL_SHAFT = [(13, 13), (12, 12), (11, 11), (10, 10), (9, 9)]
DIAGONAL_TAIL = [(8, 8), (7, 7), (6, 6)]


def outlined(colours: dict[tuple[int, int], tuple[int, int, int, int]]) -> Image.Image:
    """A cell with these pixels and a dark outline on the four sides of each."""
    image = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    for spot, colour in colours.items():
        image.putpixel(spot, colour)
    for x, y in list(colours):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            spot = (x + dx, y + dy)
            if 0 <= spot[0] < CELL and 0 <= spot[1] < CELL and spot not in colours:
                image.putpixel(spot, OUTLINE)
    return image


def straight() -> Image.Image:
    """Cell 0: the owner's arrow, in the middle of a cell."""
    arrow = Image.open(SOURCE).convert("RGBA")
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    cell.paste(arrow, ((CELL - arrow.width) // 2, (CELL - arrow.height) // 2 + 1))
    return cell


def sloped(degrees: float) -> Image.Image:
    """The straight arrow's columns along a line sloping down by degrees."""
    slope = math.tan(math.radians(degrees))
    count = round(len(COLUMNS) * math.cos(math.radians(degrees)))
    middle = (count - 1) / 2
    colours: dict[tuple[int, int], tuple[int, int, int, int]] = {}
    for j in range(count):
        # The feathers and the head are kept whole; the shaft gets shorter.
        if j < 4:
            column = COLUMNS[j]
        elif j >= count - 2:
            column = COLUMNS[len(COLUMNS) - (count - j)]
        else:
            column = COLUMNS[4]
        x = j + (CELL - count) // 2 + 1
        y = CELL // 2 + math.floor(slope * (j - middle) + 0.5)
        above, centre, below = column
        if centre:
            colours[(x, y)] = centre
        if above:
            colours.setdefault((x, y - 1), above)
        if below:
            colours.setdefault((x, y + 1), below)
    return outlined(colours)


def by_hand(rows: list[str]) -> Image.Image:
    colours = {}
    for y, row in enumerate(rows):
        for x, letter in enumerate(row):
            if letter in LETTERS:
                colours[(x, y)] = LETTERS[letter]
    return outlined(colours)


def diagonal() -> Image.Image:
    colours: dict[tuple[int, int], tuple[int, int, int, int]] = {}
    for spot in DIAGONAL_SHAFT:
        colours[spot] = SHAFT
    for i, (x, y) in enumerate(DIAGONAL_TAIL):
        colours[(x, y)] = RED
        colours[(x + 1, y)] = YELLOW if i % 2 == 0 else RED
        colours[(x, y + 1)] = RED if i % 2 == 0 else YELLOW
    for spot in DIAGONAL_HEAD:
        colours[spot] = STEEL
    return outlined(colours)


def main() -> None:
    first = [straight(), sloped(11.25), sloped(22.5), by_hand(F3), diagonal()]
    # Mirrored across the diagonal: 33.75 degrees becomes 56.25, and so on.
    for cell in (first[3], first[2], first[1]):
        first.append(cell.transpose(Image.Transpose.TRANSPOSE))
    cells = list(first)
    for quarter in range(1, 4):
        for cell in first:
            turned = cell
            for _ in range(quarter):
                turned = turned.transpose(Image.Transpose.ROTATE_270)
            cells.append(turned)
    assert len(cells) == TURNS
    sheet = Image.new("RGBA", (CELL * TURNS, CELL), (0, 0, 0, 0))
    for i, cell in enumerate(cells):
        sheet.paste(cell, (i * CELL, 0))
    sheet.save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
