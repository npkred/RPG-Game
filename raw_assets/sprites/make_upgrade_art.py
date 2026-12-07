"""Draws the icons of the two upgrades: the Golden Edge (the sword upgrade
sold in the cottage) and Rowan's steel arrowheads (the bow upgrade the
hunter in the Whispering Woods hands over).

Run from the project folder:  python3 raw_assets/sprites/make_upgrade_art.py
Needs Pillow. Recolours the crystal blade of assets/ui/icons/icon_sword.png
in gold and writes assets/ui/icons/icon_sword_upgrade.png (10 x 10), and
recolours the wood of assets/ui/icons/icon_bow.png in gold and writes
assets/ui/icons/icon_bow_upgrade.png (10 x 10). Run it again after redrawing
the sword or bow icon.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

# Crystal blade colours -> gold.
GOLD = {
    (32, 214, 199, 255): (226, 160, 36, 255),
    (166, 252, 219, 255): (255, 238, 150, 255),
}
# Bow wood -> gold.
GOLD_BOW = {
    (187, 117, 71, 255): (226, 160, 36, 255),
}


def recolour(source, target, colours):
    icon = Image.open(ROOT + source).convert("RGBA")
    px = icon.load()
    for y in range(icon.height):
        for x in range(icon.width):
            px[x, y] = colours.get(px[x, y], px[x, y])
    icon.save(ROOT + target)


def main():
    recolour("assets/ui/icons/icon_sword.png", "assets/ui/icons/icon_sword_upgrade.png", GOLD)
    recolour("assets/ui/icons/icon_bow.png", "assets/ui/icons/icon_bow_upgrade.png", GOLD_BOW)
    print("Upgrade icons written.")


if __name__ == "__main__":
    main()
