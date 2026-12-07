"""Draws Old Nell's lucky shell, a quest item hidden in the Sea Grotto.

Run from the project folder:  python3 raw_assets/sprites/make_shell_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/items/lucky_shell.png   18 x 16, a pearly pink scallop shell
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 18, 16
OUTLINE = (70, 30, 48, 255)
DARK = (206, 112, 140, 255)
MID = (240, 160, 178, 255)
LIGHT = (255, 210, 218, 255)
PEARL = (255, 244, 236, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def main():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cx, cy = 8.5, 13.0
    # A fan: the top half of a circle, with ribs running out from the hinge.
    for y in range(H):
        for x in range(W):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            if dy > 0.5 or r > 8.6:
                continue
            if r > 7.6 or dy > -0.5:
                put(img, x, y, OUTLINE)
                continue
            angle = math.atan2(-dy, dx)
            rib = math.cos(angle * 7.0)
            color = LIGHT if rib > 0.55 else MID if rib > -0.3 else DARK
            if r < 2.5:
                color = MID
            put(img, x, y, color)
    # The hinge, a small block under the fan, and a hole for a string.
    for x in range(6, 12):
        put(img, x, 14, OUTLINE)
        put(img, x, 15, OUTLINE)
    for x in range(7, 11):
        put(img, x, 14, DARK)
    put(img, 8, 6, OUTLINE)
    put(img, 9, 6, OUTLINE)
    # A pearly shine.
    for x, y in [(5, 7), (6, 6), (4, 9)]:
        put(img, x, y, PEARL)
    img.save(ROOT + "assets/sprites/items/lucky_shell.png")
    print("Wrote lucky_shell.png")


if __name__ == "__main__":
    main()
