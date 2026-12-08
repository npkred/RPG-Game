"""Draws the stamina icon of the CHARACTER page: assets/ui/icons/icon_stamina.png.

Run from the project folder:  python3 raw_assets/ui/make_stat_icons.py

A green lightning bolt, 10 x 10 like the other icons in assets/ui/icons/.
The page's other stats use icons that already exist: icon_heart_container
(HEALTH), icon_sword (ATTACK) and icon_shield (DEFENSE).
"""

from pathlib import Path

from PIL import Image

COLORS = {
    "O": (22, 16, 38, 255),  # outline
    "L": (200, 255, 185, 255),  # light edge
    "G": (102, 235, 115, 255),  # green, like the HUD's stamina bar
    "D": (38, 150, 72, 255),  # shade
}

BOLT = [
    "....OOOO..",
    "...OLGGO..",
    "...OLGO...",
    "..OLGO....",
    "..OLGOOOO.",
    ".OLGGGGDO.",
    ".OOOOGDO..",
    "....OGO...",
    "...ODO....",
    "...OO.....",
]


def main() -> None:
    image = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    for y, row in enumerate(BOLT):
        for x, mark in enumerate(row):
            if mark in COLORS:
                image.putpixel((x, y), COLORS[mark])
    out = Path("assets/ui/icons/icon_stamina.png")
    image.save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()
