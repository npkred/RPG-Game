"""Draws the three Sun Shards: the pieces of the Sunstone of the story.

Run from the project folder:  python3 raw_assets/sprites/make_sun_shard_art.py
Needs Pillow. Each shard is a tall cut crystal with its sign in the middle
(a leaf for the Jungle Shard, a wave for the Tide Shard, a flame for the
Ember Shard), a golden band of sunlight round its waist and a twinkle. Writes:

- assets/sprites/items/sun_shards.png (66 x 22): the shards lying in the
  world (src/entities/pickups/sun_shard.tscn), Jungle, Tide, Ember from left
  to right, 22 x 22 each.
- assets/ui/icons/icon_shard_jungle.png, icon_shard_tide.png,
  icon_shard_ember.png (10 x 10): the HUD and the message boxes.

Pass a folder to write somewhere else:  python3 ... make_sun_shard_art.py out/
"""

import sys

from PIL import Image, ImageDraw

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

OUTLINE = (34, 24, 40, 255)
GOLD_LIGHT = (255, 238, 140, 255)
GOLD = (250, 192, 64, 255)
GOLD_DARK = (196, 120, 40, 255)
SPARK = (255, 255, 255, 255)

# light, mid, base, dark, darkest, sign
SHARDS = {
    "jungle": [(176, 248, 140), (112, 216, 96), (70, 180, 84), (42, 128, 72),
               (28, 86, 60), (236, 255, 196)],
    "tide": [(160, 236, 255), (92, 196, 246), (52, 150, 230), (34, 98, 186),
             (24, 60, 132), (232, 250, 255)],
    "ember": [(255, 226, 132), (255, 160, 70), (240, 104, 52), (190, 56, 44),
              (124, 30, 36), (255, 248, 196)],
}

SIGNS = {
    "jungle": ["..##", ".###", "###.", "#..."],
    "tide": ["....", ".#..", "#.#.", "...#"],
    "ember": [".#..", ".##.", "####", ".##."],
}


def rgba(colour):
    return colour + (255,) if len(colour) == 3 else colour


def crystal(left, top, right, bottom):
    """A tall shard: a point at the top, a long body, a blunt foot."""
    middle = (left + right) / 2
    shoulder = top + (bottom - top) * 0.3
    return [(middle, top), (right, shoulder), (right - 1, bottom - 1),
            (middle, bottom), (left + 1, bottom - 1), (left, shoulder)]


def shard(name):
    """One 22 x 22 shard."""
    light, mid, base, dark, darkest, sign = [rgba(c) for c in SHARDS[name]]
    image = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.polygon(crystal(5, 0, 16, 21), fill=OUTLINE)
    body = Image.new("L", (22, 22), 0)
    ImageDraw.Draw(body).polygon(crystal(6, 1, 15, 20), fill=255)
    mask = body.load()
    px = image.load()
    for y in range(22):
        for x in range(22):
            if not mask[x, y]:
                continue
            # Facets: a bright left face, a dark right face, a light tip and
            # a darker foot; the middle face holds the sign.
            if y <= 5:
                colour = light
            elif y >= 18:
                colour = darkest
            elif x <= 8:
                colour = mid
            elif x >= 13:
                colour = dark
            else:
                colour = base
            px[x, y] = colour
    # The facet lines down the body.
    for y in range(7, 18):
        px[7, y] = light if y % 3 else mid
        px[14, y] = darkest if y % 4 == 0 else dark
    rows = SIGNS[name]
    for row, line in enumerate(rows):
        for column, mark in enumerate(line):
            if mark == "#":
                px[9 + column, 10 + row] = sign
    # A golden band of sunlight round the waist and a twinkle by the tip.
    for x in range(6, 16):
        if mask[x, 16]:
            px[x, 16] = GOLD_LIGHT if x < 9 else GOLD if x < 13 else GOLD_DARK
    for spot in [(18, 2), (17, 3), (18, 3), (19, 3), (18, 4)]:
        px[spot] = GOLD_LIGHT
    px[18, 3] = SPARK
    px[9, 3] = SPARK
    px[9, 4] = SPARK
    px[10, 3] = SPARK
    return image


ICON = [
    "....WO....",
    "...OLLO...",
    "..OLWLLO..",
    "..OMLLDO..",
    "..OMSSDO..",
    "..OMSSDO..",
    "..OMBBDO..",
    "..OMBBDO..",
    "...OKKO...",
    "....OO....",
]


def icon(name):
    """The same shard, 10 x 10."""
    light, mid, base, dark, darkest, sign = [rgba(c) for c in SHARDS[name]]
    colours = {"O": OUTLINE, "L": light, "M": mid, "B": base, "D": dark,
               "K": darkest, "S": sign, "W": SPARK}
    image = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    px = image.load()
    for y, line in enumerate(ICON):
        for x, mark in enumerate(line):
            if mark in colours:
                px[x, y] = colours[mark]
    px[4, 0] = GOLD_LIGHT
    return image


def main():
    strip = Image.new("RGBA", (66, 22), (0, 0, 0, 0))
    for index, name in enumerate(["jungle", "tide", "ember"]):
        strip.paste(shard(name), (index * 22, 0))
        icon(name).save(ROOT + "assets/ui/icons/icon_shard_%s.png" % name)
    strip.save(ROOT + "assets/sprites/items/sun_shards.png")
    print("Sun Shard pictures written.")


if __name__ == "__main__":
    main()
