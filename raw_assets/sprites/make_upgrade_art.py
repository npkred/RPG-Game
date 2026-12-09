"""Draws the icons of the upgrades: the Golden Edge (the sword upgrade sold
in the cottage), the Starmetal Edge (the Golden Edge tempered by Hedda the
smith) and Rowan's steel arrowheads (the bow upgrade the hunter in the
Whispering Woods hands over).

Run from the project folder:  python3 raw_assets/sprites/make_upgrade_art.py
Needs Pillow. First it turns the old crystal sword of
assets/ui/icons/icon_sword.png into Hydra's sword from the owner's sketch (a
steel blade with a dark line down its middle, a dark crossguard with a blue
gem), the same colours as the sword in the hero's swinging frames; once
done, running it again leaves that icon as it is. Then it recolours that
blade in gold and writes assets/ui/icons/icon_sword_upgrade.png (10 x 10),
the same blade in pale violet starmetal for assets/ui/icons/icon_star_edge.png
(10 x 10), and recolours the wood of assets/ui/icons/icon_bow.png in gold and writes
assets/ui/icons/icon_bow_upgrade.png (10 x 10). Run it again after redrawing
the sword or bow icon.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

# The old crystal sword's colours -> Hydra's steel sword (as in
# raw_assets/sprites/hero_gear.py).
STEEL = {
    (166, 252, 219, 255): (242, 246, 253, 255),  # the lit edge
    (218, 224, 234, 255): (204, 212, 230, 255),
    (32, 214, 199, 255): (92, 100, 134, 255),  # the fuller (and the pommel)
    (109, 117, 141, 255): (140, 148, 176, 255),
    (255, 252, 64, 255): (116, 120, 152, 255),  # the crossguard
    (184, 130, 22, 255): (56, 58, 84, 255),
}
GEM = (110, 222, 255, 255)
# Steel blade colours -> gold.
GOLD = {
    (92, 100, 134, 255): (226, 160, 36, 255),
    (242, 246, 253, 255): (255, 238, 150, 255),
}
# Steel blade colours -> starmetal, for the Starmetal Edge (the Golden
# Edge once Hedda the smith tempers it with alien scrap).
STARMETAL = {
    (92, 100, 134, 255): (150, 118, 224, 255),
    (242, 246, 253, 255): (224, 216, 255, 255),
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


def steel_sword(path):
    """Turns the old crystal sword icon into the steel sword, with the gem
    where the crossguard meets the blade. Does nothing once done."""
    icon = Image.open(ROOT + path).convert("RGBA")
    px = icon.load()
    spots = [(x, y) for y in range(icon.height) for x in range(icon.width)]
    if not any(px[spot] in STEEL for spot in spots):
        return
    guard = [spot for spot in spots if px[spot] in ((255, 252, 64, 255), (184, 130, 22, 255))]
    for spot in spots:
        px[spot] = STEEL.get(px[spot], px[spot])
    if guard:
        gx = sum(x for x, _ in guard) / len(guard)
        gy = sum(y for _, y in guard) / len(guard)
        px[min(guard, key=lambda p: (p[0] - gx) ** 2 + (p[1] - gy) ** 2)] = GEM
    icon.save(ROOT + path)


def main():
    steel_sword("assets/ui/icons/icon_sword.png")
    recolour("assets/ui/icons/icon_sword.png", "assets/ui/icons/icon_sword_upgrade.png", GOLD)
    recolour("assets/ui/icons/icon_bow.png", "assets/ui/icons/icon_bow_upgrade.png", GOLD_BOW)
    recolour("assets/ui/icons/icon_sword.png", "assets/ui/icons/icon_star_edge.png", STARMETAL)
    print("Upgrade icons written.")


if __name__ == "__main__":
    main()
