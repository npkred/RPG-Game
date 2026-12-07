"""Draws the alien drone.

Run from the project folder:  python3 raw_assets/sprites/make_drone_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/enemies/alien_drone.png  3 frames of 36 x 28 side by side:
                                          two frames of hovering (its lights
                                          blink in turn), then locked on, about
                                          to dive (its eye and lights red)

A small flying saucer: a metal rim round a glass dome with one big eye in
it, a stubby antenna on top and lights along the rim.
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 36, 28
OUTLINE = (18, 14, 26, 255)
METAL_DARK = (60, 70, 92, 255)
METAL = (104, 120, 146, 255)
METAL_LIGHT = (160, 178, 200, 255)
GLASS_DARK = (64, 34, 96, 255)
GLASS = (110, 64, 150, 255)
GLASS_SHINE = (196, 160, 230, 255)
EYE_WHITE = (232, 240, 220, 255)
PUPIL = (20, 16, 30, 255)
CYAN = (90, 255, 220, 255)
CYAN_DARK = (40, 140, 130, 255)
RED = (255, 70, 60, 255)
RED_DARK = (150, 30, 40, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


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


def draw_drone(frame):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    locked = frame == 2
    cx = W // 2
    # The dome: a half circle of purple glass.
    dome_cy, dome_r = 15, 9
    for y in range(dome_cy - dome_r, dome_cy + 1):
        for x in range(cx - dome_r, cx + dome_r + 1):
            if math.hypot(x - cx, y - dome_cy) <= dome_r + 0.3:
                side = (x - cx) / dome_r
                color = GLASS_DARK if side > 0.45 else GLASS
                put(img, x, y, color)
    for x, y in [(cx - 6, 10), (cx - 5, 9), (cx - 4, 8), (cx - 6, 11)]:
        put(img, x, y, GLASS_SHINE)
    # The eye inside the dome.
    eye_cy = 11
    for y in range(eye_cy - 3, eye_cy + 4):
        for x in range(cx - 4, cx + 5):
            if math.hypot((x - cx) / 4.2, (y - eye_cy) / 3.2) <= 1.0:
                put(img, x, y, RED if locked else EYE_WHITE)
    for x, y in [(cx, eye_cy), (cx + 1, eye_cy), (cx, eye_cy + 1), (cx + 1, eye_cy + 1)]:
        put(img, x, y, RED_DARK if locked else PUPIL)
    # The antenna.
    for y in range(2, 6):
        put(img, cx, y, METAL_LIGHT)
    put(img, cx, 1, RED if locked else CYAN)
    # The rim: a wide flat disc, lit from above.
    for y in range(15, 21):
        half = 16 - abs(y - 17) * 2 if y >= 17 else 14 + (y - 15)
        for x in range(cx - half, cx + half + 1):
            if y == 15 or y == 16:
                color = METAL_LIGHT
            elif y >= 19:
                color = METAL_DARK
            else:
                color = METAL
            put(img, x, y, color)
    # Lights along the rim: every other one lit, in turn.
    for i, x in enumerate(range(cx - 12, cx + 13, 4)):
        on = (i + frame) % 2 == 0
        if locked:
            color = RED
        else:
            color = CYAN if on else CYAN_DARK
        put(img, x, 18, color)
        put(img, x + 1, 18, color)
    # A small jet under the middle.
    for x in range(cx - 3, cx + 4):
        put(img, x, 21, METAL_DARK)
    for x in range(cx - 2, cx + 3):
        put(img, x, 22, RED_DARK if locked else CYAN_DARK)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
    for i in range(3):
        sheet.paste(draw_drone(i), (i * W, 0))
    sheet.save(ROOT + "assets/sprites/enemies/alien_drone.png")
    print("Wrote alien_drone.png")


if __name__ == "__main__":
    main()
