"""Draws the cave spider: a dark spider with a glowing alien mark.

Run from the project folder:  python3 raw_assets/sprites/make_spider_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/enemies/cave_spider.png   2 frames of 32 x 28 side by side,
                                           the legs in two poses

The spider hangs head down from its thread, which the game draws; the top
middle of each frame is where the thread is tied on.
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 32, 28
OUTLINE = (16, 10, 22, 255)
BODY_DARK = (48, 30, 62, 255)
BODY = (76, 48, 96, 255)
BODY_LIGHT = (118, 82, 140, 255)
LEG = (128, 92, 150, 255)
MARK = (120, 255, 150, 255)
MARK_DARK = (50, 170, 90, 255)
EYE = (255, 70, 80, 255)
EYE_GLINT = (255, 210, 210, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def line(img, x0, y0, x1, y1, color):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        put(img, round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps), color)


def blob(img, cx, cy, rx, ry):
    """A shaded oval, lit from the top left, with an outline."""
    for y in range(H):
        for x in range(W):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d > 1.0:
                continue
            if d > 0.72:
                put(img, x, y, OUTLINE)
                continue
            shade = (x - cx) / rx + (y - cy) / ry
            put(img, x, y, BODY_LIGHT if shade < -0.6 else BODY if shade < 0.5 else BODY_DARK)


def draw(frame):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Four legs on each side, bent at the knee; frame 1 shifts them a little.
    lift = 1 if frame else 0
    for side in (-1, 1):
        for i, (ky, fy) in enumerate([(9, 4), (12, 10), (15, 17), (17, 24)]):
            wiggle = lift if i % 2 == 0 else -lift
            hip_x, hip_y = 16 + side * 4, 12 + i * 2
            knee_x, knee_y = 16 + side * 11, ky + wiggle
            foot_x, foot_y = 16 + side * 14, fy + wiggle
            line(img, hip_x, hip_y, knee_x, knee_y, LEG)
            line(img, knee_x, knee_y, foot_x, foot_y, LEG)
            put(img, knee_x, knee_y - 1, BODY_LIGHT)
    # The abdomen at the top (where the thread is tied), the head below it.
    blob(img, 15.5, 8.5, 7.5, 7.5)
    blob(img, 15.5, 19.0, 5.0, 4.5)
    # A glowing alien mark on the abdomen.
    for x, y in [(15, 5), (16, 5), (14, 6), (17, 6), (15, 7), (16, 7), (15, 8), (16, 8),
                 (14, 10), (17, 10), (15, 11), (16, 11)]:
        put(img, x, y, MARK if y < 9 else MARK_DARK)
    # Four red eyes looking down.
    for x, y in [(13, 20), (18, 20), (14, 22), (17, 22)]:
        put(img, x, y, EYE)
    put(img, 13, 19, EYE_GLINT)
    put(img, 18, 19, EYE_GLINT)
    # Fangs.
    put(img, 14, 24, (230, 220, 210, 255))
    put(img, 17, 24, (230, 220, 210, 255))
    return img


def main():
    sheet = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    for frame in range(2):
        sheet.paste(draw(frame), (frame * W, 0))
    sheet.save(ROOT + "assets/sprites/enemies/cave_spider.png")
    print("Wrote cave_spider.png")


if __name__ == "__main__":
    main()
