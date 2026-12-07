"""Draws the springboard and the big bomb bag.

Run from the project folder:  python3 raw_assets/sprites/make_well_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/springboard.png  3 frames of 32 x 32 side by side:
                                          at rest, pressed down, sprung up
  assets/ui/icons/icon_bomb_bag.png       10 x 10, the big bomb bag

The springboard is a wooden board on a thick iron spring, on a wooden foot.
Its foot is at the bottom middle of each frame.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 32, 32
OUTLINE = (24, 16, 20, 255)
WOOD_DARK = (92, 54, 32, 255)
WOOD = (140, 88, 50, 255)
WOOD_LIGHT = (186, 128, 74, 255)
PAINT_DARK = (140, 34, 40, 255)
PAINT = (200, 56, 52, 255)
PAINT_LIGHT = (240, 112, 88, 255)
STRIPE = (250, 210, 90, 255)
IRON_DARK = (70, 74, 90, 255)
IRON = (126, 132, 150, 255)
IRON_LIGHT = (196, 202, 218, 255)
CLOTH_DARK = (84, 60, 46, 255)
CLOTH = (128, 94, 66, 255)
CLOTH_LIGHT = (168, 128, 90, 255)
BOMB = (70, 72, 104, 255)
BOMB_SHINE = (170, 180, 220, 255)
FUSE = (230, 190, 90, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


def outline(img):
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


def spring(img, top, bottom):
    """An iron coil from top to bottom: a zigzag of thick bars."""
    height = bottom - top
    turns = 4
    for i in range(turns):
        y = top + round((i + 0.5) * height / turns)
        rect(img, 10, y - 1, 21, y, IRON)
        put(img, 10, y - 1, IRON_LIGHT)
        put(img, 11, y - 1, IRON_LIGHT)
        rect(img, 10, y, 21, y, IRON_DARK)
    # The upright sides of the coil.
    for y in range(top, bottom):
        put(img, 9, y, IRON_DARK)
        put(img, 22, y, IRON_DARK)


def board(img, y):
    """The painted board on top, 4 pixels thick, its top at y."""
    rect(img, 3, y, 28, y + 3, PAINT)
    rect(img, 3, y, 28, y, PAINT_LIGHT)
    rect(img, 3, y + 3, 28, y + 3, PAINT_DARK)
    for x in range(5, 27, 6):  # yellow warning stripes
        rect(img, x, y + 1, x + 2, y + 2, STRIPE)


def frame(top):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # The wooden foot.
    rect(img, 5, 27, 26, 30, WOOD)
    rect(img, 5, 27, 26, 27, WOOD_LIGHT)
    rect(img, 5, 30, 26, 30, WOOD_DARK)
    for x in (9, 16, 23):
        put(img, x, 28, WOOD_DARK)  # nails
    spring(img, top + 4, 27)
    board(img, top)
    outline(img)
    return img


def bomb_bag_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    # A fat cloth sack tied at the neck, with bombs peeking out.
    rect(img, 2, 4, 7, 8, CLOTH)
    rect(img, 1, 5, 8, 7, CLOTH)
    rect(img, 2, 8, 7, 8, CLOTH_DARK)
    rect(img, 6, 5, 7, 7, CLOTH_DARK)
    put(img, 2, 5, CLOTH_LIGHT)
    put(img, 3, 4, CLOTH_LIGHT)
    rect(img, 2, 3, 7, 3, WOOD_DARK)  # the cord
    for x in (2, 5):  # two bombs peeking out of the top
        rect(img, x, 1, x + 2, 2, BOMB)
        put(img, x, 1, BOMB_SHINE)
    put(img, 3, 0, FUSE)
    put(img, 6, 0, FUSE)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
    for i, top in enumerate((13, 19, 5)):
        sheet.paste(frame(top), (i * W, 0))
    sheet.save(ROOT + "assets/sprites/objects/springboard.png")
    bomb_bag_icon().save(ROOT + "assets/ui/icons/icon_bomb_bag.png")
    print("Wrote springboard.png, icon_bomb_bag.png")


if __name__ == "__main__":
    main()
