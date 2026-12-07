"""Draws the piece of heart: four of them give the hero one more heart.

Run from the project folder:  python3 raw_assets/sprites/make_heart_piece_art.py
Needs Pillow. Cuts the top-left quarter out of the heart container pictures
and draws the rest of the heart as a faint outline, so the piece shows how
much of a heart it is. Writes:

- assets/sprites/items/heart_piece.png (26 x 22), from heart_container.png
- assets/ui/icons/icon_heart_piece.png (10 x 10), from icon_heart_container.png

Run it again after redrawing a heart container.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

OUTLINE = (6, 6, 8, 255)
GOLD = (255, 252, 64, 255)
RED = (223, 62, 35, 255)
GHOST_LINE = (255, 214, 226, 150)
GHOST_FILL = (223, 62, 35, 45)


def piece(source, cut_x, cut_y):
    """The quarter left of cut_x and above cut_y stays; the rest turns faint."""
    heart = Image.open(ROOT + source).convert("RGBA")
    src = heart.load()
    out = Image.new("RGBA", heart.size, (0, 0, 0, 0))
    px = out.load()
    for y in range(heart.height):
        for x in range(heart.width):
            colour = src[x, y]
            if colour[3] == 0:
                continue
            if x <= cut_x and y <= cut_y:
                if x == cut_x or y == cut_y:
                    px[x, y] = OUTLINE        # the edge where the piece was cut
                elif (x == cut_x - 1 or y == cut_y - 1) and colour == RED:
                    px[x, y] = GOLD           # its rim runs along the cut too
                else:
                    px[x, y] = colour
            elif colour == OUTLINE:
                px[x, y] = GHOST_LINE
            else:
                px[x, y] = GHOST_FILL
    return out


def main():
    piece("assets/sprites/items/heart_container.png", 13, 11).save(
        ROOT + "assets/sprites/items/heart_piece.png")
    piece("assets/ui/icons/icon_heart_container.png", 4, 4).save(
        ROOT + "assets/ui/icons/icon_heart_piece.png")
    print("Heart piece pictures written.")


if __name__ == "__main__":
    main()
