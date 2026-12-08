"""Draws the medal shown for each feat on the FEATS page of the pause menu.

Run from the project folder:  python3 raw_assets/ui/make_feat_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/ui/menus/feat_medal.png  32 x 20: two frames of 16 x 20 side by
                                  side, a gold medal on a red and blue
                                  ribbon (a feat done) and the same medal
                                  in dark grey (a feat not done yet)
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 16, 20
OUTLINE = (24, 16, 28, 255)
DONE = {
    "ribbon_a": (196, 44, 52, 255),
    "ribbon_b": (60, 92, 200, 255),
    "dark": (176, 116, 28, 255),
    "mid": (236, 186, 64, 255),
    "light": (255, 236, 150, 255),
    "star": (255, 250, 220, 255),
}
LOCKED = {
    "ribbon_a": (70, 62, 80, 255),
    "ribbon_b": (60, 58, 76, 255),
    "dark": (52, 48, 62, 255),
    "mid": (74, 70, 86, 255),
    "light": (92, 88, 106, 255),
    "star": (104, 100, 118, 255),
}
STAR = [
    "...#...",
    "..###..",
    "#######",
    ".#####.",
    ".##.##.",
]


def put(img, x, y, colour):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), colour)


def medal(img, left, colours):
    # The ribbon: two straps meeting behind the top of the medal.
    for y in range(0, 8):
        for x in range(2, 7):
            put(img, left + x + y // 3, y, colours["ribbon_a"])
        for x in range(9, 14):
            put(img, left + x - y // 3, y, colours["ribbon_b"])
    # The disc, shaded from the top left.
    cx, cy, r = 7.5, 12.5, 6.0
    for y in range(6, H):
        for x in range(W):
            dx, dy = x - cx, y - cy
            d = (dx * dx + dy * dy) ** 0.5
            if d > r:
                continue
            colour = colours["mid"]
            if d > r - 1.2:
                colour = colours["dark"]
            elif dx + dy < -4.0:
                colour = colours["light"]
            put(img, left + x, y, colour)
    for row, line in enumerate(STAR):
        for col, ch in enumerate(line):
            if ch == "#":
                put(img, left + 5 + col, 10 + row, colours["star"])


def outline(img):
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
    img = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    medal(img, 0, DONE)
    medal(img, W, LOCKED)
    outline(img)
    img.save(ROOT + "assets/ui/menus/feat_medal.png")
    print("Wrote feat_medal.png")


if __name__ == "__main__":
    main()
