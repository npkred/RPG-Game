"""Draws the golden orb: an alien orb the hero's sword has batted back
(src/entities/projectiles/enemy_shot.gd). It is the alien orb,
assets/sprites/weapons/energy_orb.png, with each of its pink and purple
shades turned into a shade of gold, darkest to lightest.

Writes <project folder>/assets/sprites/weapons/energy_orb_batted.png
(14 x 14, the size of the alien orb), overwriting the old one. Run it again
after redrawing the alien orb.

Needs Python 3 with Pillow. From the project folder:
    python3 raw_assets/sprites/make_batted_orb_art.py .
"""

import sys

from PIL import Image

# The golds, darkest first.
GOLDS = [(150, 92, 28), (222, 150, 40), (255, 206, 84), (255, 244, 186)]


def brightness(color):
    r, g, b = color[:3]
    return r * 299 + g * 587 + b * 114


def main():
    root = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
    orb = Image.open(root + "assets/sprites/weapons/energy_orb.png").convert("RGBA")
    shades = sorted({p[:3] for p in orb.getdata() if p[3] > 0}, key=brightness)
    # Each shade of the orb, darkest to lightest, gets a gold in the same
    # place of the list of golds.
    gold_of = {}
    for i, shade in enumerate(shades):
        step = 0 if len(shades) == 1 else i * (len(GOLDS) - 1) / (len(shades) - 1)
        gold_of[shade] = GOLDS[round(step)]
    out = Image.new("RGBA", orb.size, (0, 0, 0, 0))
    for y in range(orb.height):
        for x in range(orb.width):
            p = orb.getpixel((x, y))
            if p[3] > 0:
                out.putpixel((x, y), gold_of[p[:3]] + (p[3],))
    out.save(root + "assets/sprites/weapons/energy_orb_batted.png")
    print("energy_orb_batted.png")


if __name__ == "__main__":
    main()
