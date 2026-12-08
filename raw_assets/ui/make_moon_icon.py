"""Draws the icon of the Moon Pendant, Vesper the stargazer's gift for the
three fallen star shards.

Run from the project folder:  python3 raw_assets/ui/make_moon_icon.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/ui/icons/icon_moon_pendant.png   10 x 10, a silver crescent moon
                                          hanging from a gold loop, with a
                                          small star in its curve

It is shown in the HUD next to the other items that work by themselves, in
the message when the pendant is given, and on the pause menu's pages.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (16, 14, 30, 255)
GOLD = (240, 196, 70, 255)
GOLD_SHADOW = (178, 124, 26, 255)
SILVER = (236, 240, 255, 255)
SILVER_SHADOW = (150, 162, 200, 255)
STAR = (170, 210, 255, 255)


# 8 x 8, drawn one pixel in from the edge so the outline fits round it:
# G gold loop, S silver moon, s silver in shadow, b the star.
PENDANT = [
    "..Gg....",
    ".SSSs...",
    "SSSs....",
    "SSs..b..",
    "SSs.....",
    "SSSs....",
    ".SSSs...",
    "..Ss....",
]
COLORS = {"G": GOLD, "g": GOLD_SHADOW, "S": SILVER, "s": SILVER_SHADOW, "b": STAR}


def draw_pendant():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    for y, row in enumerate(PENDANT):
        for x, ch in enumerate(row):
            if ch in COLORS:
                img.putpixel((2 + x, 1 + y), COLORS[ch])
    outline(img)
    return img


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


def main():
    draw_pendant().save(ROOT + "assets/ui/icons/icon_moon_pendant.png")
    print("Wrote icon_moon_pendant.png")


if __name__ == "__main__":
    main()
