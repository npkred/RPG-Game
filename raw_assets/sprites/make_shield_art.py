"""Draws the icon of the shield sold in the cottage.

Run from the project folder:  python3 raw_assets/sprites/make_shield_art.py
Needs Pillow. Writes assets/ui/icons/icon_shield.png (10 x 10), in the
colours of the other item icons: a dark outline, a silver rim, a blue field
and a gold cross.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
COLOURS = {
    "O": (6, 6, 8, 255),          # outline
    "S": (218, 224, 234, 255),    # silver rim
    "s": (109, 117, 141, 255),    # rim in shadow
    "B": (70, 120, 210, 255),     # blue field
    "b": (40, 70, 150, 255),      # blue in shadow
    "G": (236, 190, 60, 255),     # gold cross
    "g": (184, 130, 22, 255),     # gold in shadow
}
PICTURE = [
    ".OOOOOOOO.",
    "OSSSSSSSsO",
    "OSBBGgbbsO",
    "OSGGGGggsO",
    "OSBBGgbbsO",
    "OSBBGgbbsO",
    ".OSBGgbsO.",
    ".OSBbbbsO.",
    "..OSsssO..",
    "...OOOO...",
]


def main():
    icon = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    for y, row in enumerate(PICTURE):
        for x, ch in enumerate(row):
            if ch in COLOURS:
                icon.putpixel((x, y), COLOURS[ch])
    icon.save(ROOT + "assets/ui/icons/icon_shield.png")
    print("Wrote icon_shield.png")


if __name__ == "__main__":
    main()
