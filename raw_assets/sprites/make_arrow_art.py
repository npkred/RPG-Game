"""Draws the hero's diagonal arrow, assets/sprites/weapons/arrow_diagonal.png.

The straight arrow (arrow.png, 16 x 5, pointing right) comes from the
owner's sheet. A picture turned by 45 degrees in the game looks ragged with
pixel art, so this script draws the same arrow pointing up and to the right,
pixel by pixel, in the same colours: a steel head, a dark shaft, and red and
yellow feathers. The game turns it by quarter turns for the other three
diagonals (src/entities/projectiles/arrow.gd).

Run it from the project folder:  python3 raw_assets/sprites/make_arrow_art.py
"""

from pathlib import Path

from PIL import Image

OUT = Path("assets/sprites/weapons/arrow_diagonal.png")
SIZE = 13

OUTLINE = (6, 6, 8, 255)
RED = (180, 32, 42, 255)
YELLOW = (255, 252, 64, 255)
STEEL = (74, 84, 98, 255)
SHAFT = (66, 36, 51, 255)

# (x, y): x to the right, y down. The point is at the top right.
HEAD = [(9, 2), (10, 2), (11, 2), (10, 3), (11, 3), (11, 4)]
SHAFT_LINE = [(9, 4), (8, 5), (7, 6), (6, 7), (5, 8)]
# The last pixels of the shaft, with a feather on each side.
TAIL = [(4, 9), (3, 10), (2, 11)]


def main() -> None:
    colours: dict[tuple[int, int], tuple[int, int, int, int]] = {}
    for spot in SHAFT_LINE:
        colours[spot] = SHAFT
    for i, (x, y) in enumerate(TAIL):
        colours[(x, y)] = RED
        colours[(x, y - 1)] = YELLOW if i % 2 == 0 else RED
        colours[(x + 1, y)] = RED if i % 2 == 0 else YELLOW
    for spot in HEAD:
        colours[spot] = STEEL
    image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    for spot, colour in colours.items():
        image.putpixel(spot, colour)
    # A dark outline on the four sides of every pixel, like the straight
    # arrow's.
    for x, y in list(colours):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            spot = (x + dx, y + dy)
            if 0 <= spot[0] < SIZE and 0 <= spot[1] < SIZE and spot not in colours:
                image.putpixel(spot, OUTLINE)
    image.save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
