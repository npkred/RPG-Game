"""Draws the three Kingstones: the Earth, Sea and Sun stones of the story.

Run from the project folder:  python3 raw_assets/sprites/make_kingstone_art.py
Needs Pillow. Each stone is a cut gem in an old gold setting, with its sign
carved in the middle (a mountain, a wave, a sun). Writes:

- assets/sprites/items/kingstones.png (66 x 22): the stones lying in the
  world (src/entities/pickups/kingstone.tscn), Earth, Sea, Sun from left to
  right, 22 x 22 each.
- assets/ui/icons/icon_earth_stone.png, icon_sea_stone.png, icon_sun_stone.png
  (10 x 10): the HUD and the message boxes.

Pass a folder to write somewhere else:  python3 ... make_kingstone_art.py out/
"""

import sys

from PIL import Image, ImageDraw

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

OUTLINE = (6, 6, 8, 255)
GOLD_LIGHT = (255, 226, 112, 255)
GOLD = (222, 168, 52, 255)
GOLD_DARK = (146, 94, 30, 255)
SPARK = (255, 255, 255, 255)

# light, mid, base, dark, darkest, sign
STONES = {
    "earth": [(150, 228, 118), (98, 194, 88), (66, 160, 70), (40, 112, 52),
              (24, 70, 36), (214, 255, 182)],
    "sea": [(132, 212, 255), (82, 168, 242), (50, 128, 222), (30, 82, 170),
            (18, 48, 118), (220, 244, 255)],
    "sun": [(255, 222, 112), (252, 156, 52), (236, 108, 34), (186, 60, 24),
            (120, 30, 16), (255, 246, 170)],
}

SIGNS = {
    "earth": ["..#..", ".###.", "#####"],
    "sea": [".#...", "#.#.#", "...#."],
    "sun": ["#.#.#", ".###.", "#####", ".###.", "#.#.#"],
}


def rgba(colour):
    return colour + (255,) if len(colour) == 3 else colour


def hexagon(left, top, right, bottom):
    """A gem standing on its point: six corners inside the box."""
    middle = (left + right) / 2
    shoulder = top + (bottom - top) * 0.27
    hip = bottom - (bottom - top) * 0.27
    return [(middle, top), (right, shoulder), (right, hip), (middle, bottom),
            (left, hip), (left, shoulder)]


def stone(name):
    """One 22 x 22 stone in its setting."""
    light, mid, base, dark, darkest, sign = [rgba(c) for c in STONES[name]]
    image = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.polygon(hexagon(1, 0, 20, 21), fill=OUTLINE)
    draw.polygon(hexagon(2, 1, 19, 20), fill=GOLD)
    # The setting: lit from the top left.
    px = image.load()
    for y in range(22):
        for x in range(22):
            if px[x, y] == GOLD:
                if x + y < 15:
                    px[x, y] = GOLD_LIGHT
                elif x + y > 27:
                    px[x, y] = GOLD_DARK
    draw.polygon(hexagon(4, 3, 17, 18), fill=OUTLINE)
    gem = Image.new("L", (22, 22), 0)
    ImageDraw.Draw(gem).polygon(hexagon(5, 4, 16, 17), fill=255)
    mask = gem.load()
    for y in range(22):
        for x in range(22):
            if not mask[x, y]:
                continue
            # Facets: a bright crown, a lit left side, a dark right side and
            # a darker point at the bottom; the flat table in the middle.
            if y <= 6:
                colour = light
            elif y >= 15:
                colour = darkest
            elif x <= 7:
                colour = mid
            elif x >= 14:
                colour = dark
            else:
                colour = base
            px[x, y] = colour
    # Facet lines from the table to the corners.
    for spot in [(8, 7), (13, 7), (8, 14), (13, 14)]:
        px[spot] = dark if spot[1] > 10 else mid
    rows = SIGNS[name]
    top = 11 - len(rows) // 2
    for row, line in enumerate(rows):
        for column, mark in enumerate(line):
            if mark == "#":
                px[8 + column, top + row] = sign
    px[7, 5] = SPARK
    px[8, 5] = SPARK
    px[7, 6] = SPARK
    return image


ICON = [
    "....OO....",
    "...OLLO...",
    "..OLWLLO..",
    ".OMLLLLDO.",
    ".OMMSSBDO.",
    ".OMMSSBDO.",
    ".OMBBBDDO.",
    "..OKKKKO..",
    "...OKKO...",
    "....OO....",
]


def icon(name):
    """The same stone, 10 x 10, without the setting."""
    light, mid, base, dark, darkest, sign = [rgba(c) for c in STONES[name]]
    colours = {"O": OUTLINE, "L": light, "M": mid, "B": base, "D": dark,
               "K": darkest, "S": sign, "W": SPARK}
    image = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    px = image.load()
    for y, line in enumerate(ICON):
        for x, mark in enumerate(line):
            if mark in colours:
                px[x, y] = colours[mark]
    return image


def main():
    strip = Image.new("RGBA", (66, 22), (0, 0, 0, 0))
    for index, name in enumerate(["earth", "sea", "sun"]):
        strip.paste(stone(name), (index * 22, 0))
        icon(name).save(ROOT + "assets/ui/icons/icon_%s_stone.png" % name)
    strip.save(ROOT + "assets/sprites/items/kingstones.png")
    print("Kingstone pictures written.")


if __name__ == "__main__":
    main()
