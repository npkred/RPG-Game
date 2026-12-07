"""Draws the icon of the Golden Edge, the sword upgrade sold in the cottage.

Run from the project folder:  python3 raw_assets/sprites/make_upgrade_art.py
Needs Pillow. Recolours the crystal blade of assets/ui/icons/icon_sword.png
in gold and writes assets/ui/icons/icon_sword_upgrade.png (10 x 10). Run it
again after redrawing the sword icon.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

# Crystal blade colours -> gold.
GOLD = {
    (32, 214, 199, 255): (226, 160, 36, 255),
    (166, 252, 219, 255): (255, 238, 150, 255),
}


def main():
    icon = Image.open(ROOT + "assets/ui/icons/icon_sword.png").convert("RGBA")
    px = icon.load()
    for y in range(icon.height):
        for x in range(icon.width):
            px[x, y] = GOLD.get(px[x, y], px[x, y])
    icon.save(ROOT + "assets/ui/icons/icon_sword_upgrade.png")
    print("Golden Edge icon written.")


if __name__ == "__main__":
    main()
