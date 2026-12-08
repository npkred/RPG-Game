"""Draws the icon of the Champion's Crest, the prize of the Champion's Trial.

Run from the project folder:  python3 raw_assets/ui/make_crest_icon.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/ui/icons/icon_champion_crest.png   10 x 10, a small red shield with
                                            a gold rim and a silver cross

It is shown in the HUD next to the other items that work by themselves, in
the message when the crest is won, and on the pause menu's pages.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (20, 14, 12, 255)
COLORS = {
    "G": (240, 196, 70, 255),  # gold rim
    "g": (178, 124, 26, 255),  # gold rim in shadow
    "R": (200, 46, 52, 255),  # red field
    "r": (138, 26, 38, 255),  # red field in shadow
    "S": (236, 240, 248, 255),  # silver cross
    "s": (160, 170, 190, 255),  # silver cross in shadow
}
# 8 x 8, drawn one pixel in from the edge so the outline fits round it.
CREST = [
    "GGGGGGGg",
    "GRRSsrrg",
    "GRRSsrrg",
    "GSSSssss",
    "GRRSsrrg",
    ".GRSsrg.",
    "..GSsg..",
    "...Gg...",
]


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


def draw_crest():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    for y, row in enumerate(CREST):
        for x, ch in enumerate(row):
            if ch in COLORS:
                img.putpixel((1 + x, 1 + y), COLORS[ch])
    outline(img)
    return img


def main():
    draw_crest().save(ROOT + "assets/ui/icons/icon_champion_crest.png")
    print("Wrote icon_champion_crest.png")


if __name__ == "__main__":
    main()
