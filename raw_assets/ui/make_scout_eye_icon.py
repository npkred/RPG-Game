"""Draws the icon of the scout eye, the alien eye found in the wreck of the
mothership east of the Sunny Shore after the end.

Run from the project folder:  python3 raw_assets/ui/make_scout_eye_icon.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/ui/icons/icon_scout_eye.png   10 x 10, a round alien lens in a
                                       metal ring, glowing green, with a
                                       dark pupil and a white glint

It is shown in the message when the eye is found, and on the pause menu's
pages.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (16, 12, 24, 255)
COLORS = {
    "M": (156, 166, 198, 255),  # metal ring
    "m": (82, 88, 116, 255),  # metal ring in shadow
    "G": (124, 255, 150, 255),  # glowing lens
    "g": (40, 168, 96, 255),  # lens in shadow
    "P": (18, 40, 30, 255),  # pupil
    "W": (240, 255, 240, 255),  # glint
}
# 8 x 8, drawn one pixel in from the edge so the outline fits round it.
EYE = [
    "..MMMm..",
    ".MGGGGm.",
    "MGGPPgGm",
    "MGPWPPgm",
    "MGPPPPgm",
    "MGgPPggm",
    ".mGggGm.",
    "..mmmm..",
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


def draw_eye():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    for y, row in enumerate(EYE):
        for x, ch in enumerate(row):
            if ch in COLORS:
                img.putpixel((1 + x, 1 + y), COLORS[ch])
    outline(img)
    return img


def main():
    draw_eye().save(ROOT + "assets/ui/icons/icon_scout_eye.png")
    print("Wrote icon_scout_eye.png")


if __name__ == "__main__":
    main()
