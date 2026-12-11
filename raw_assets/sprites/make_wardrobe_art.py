"""Draws the clothes rack at Hearth & Home, where Hydra buys outfits.

Run from the project folder:  python3 raw_assets/sprites/make_wardrobe_art.py
Needs Pillow. Uses the drawing helpers and colours of make_furniture_art.py
(in this folder). Writes into assets/ (overwriting the old picture):

  assets/sprites/objects/clothes_rack.png  96 x 48, two frames of 48 x 48:
      a brass rail on two wooden stands with four tunics on hangers (blue,
      pink, orange and green) and a little mirror; in the second frame the
      tunics sway

Then run raw_assets/palette/apply_palette.py assets/sprites/objects to keep
the picture on the game's palette. The picture stands on its feet: the
bottom rows are the floor, with a soft shadow under the rack.
"""

from PIL import Image

from make_furniture_art import (
    BLUE,
    BRASS,
    CLEAR,
    GOLD,
    GREEN,
    RED,
    ROOT,
    WOOD,
    ellipse,
    line,
    outline,
    put,
    rect,
    shadow,
)

PINK = [(120, 30, 80, 255), (180, 50, 120, 255), (236, 100, 170, 255), (255, 170, 210, 255)]
ORANGE = [(130, 60, 20, 255), (200, 100, 30, 255), (245, 150, 50, 255), (255, 200, 120, 255)]
GLASS = [(70, 120, 160, 255), (150, 210, 240, 255), (230, 250, 255, 255)]

# The middle column of each tunic, its colours, and how far it swings in the
# second frame.
TUNICS = ((13, BLUE, 1), (21, PINK, 0), (29, ORANGE, 1), (37, GREEN, 0))


def tunic(img, cx, colours, top):
    """A tunic on a hanger: the hook on the rail, the hanger, short sleeves,
    a belt and a lighter left side."""
    dark, mid, light, shine = colours
    put(img, cx, top - 3, BRASS[2])
    put(img, cx + 1, top - 2, BRASS[2])
    put(img, cx, top - 1, BRASS[1])
    line(img, cx - 4, top + 1, cx, top - 1, WOOD[3])
    line(img, cx + 4, top + 1, cx, top - 1, WOOD[3])
    # The body: shoulders, sleeves, then the straight body down to the hem.
    rect(img, cx - 3, top + 1, cx + 3, top + 20, mid)
    rect(img, cx - 5, top + 2, cx - 4, top + 7, mid)
    rect(img, cx + 4, top + 2, cx + 5, top + 7, dark)
    rect(img, cx - 3, top + 1, cx - 2, top + 20, light)
    put(img, cx - 2, top + 2, shine)
    put(img, cx - 2, top + 3, shine)
    rect(img, cx + 2, top + 1, cx + 3, top + 20, dark)
    # The collar, the belt with its buckle, and the hem.
    rect(img, cx - 1, top + 1, cx + 1, top + 2, dark)
    rect(img, cx - 3, top + 12, cx + 3, top + 13, WOOD[1])
    put(img, cx, top + 12, GOLD[2])
    put(img, cx, top + 13, GOLD[1])
    rect(img, cx - 3, top + 20, cx + 3, top + 20, dark)


def rack(frame):
    img = Image.new("RGBA", (48, 48), CLEAR)
    shadow(img, 24, 45, 22, 3)
    # Two wooden stands with feet, and the brass rail with round knobs.
    for x in (5, 42):
        rect(img, x - 1, 8, x + 1, 44, WOOD[2])
        rect(img, x - 1, 8, x - 1, 44, WOOD[3])
        rect(img, x + 1, 8, x + 1, 44, WOOD[1])
        rect(img, x - 4, 43, x + 4, 45, WOOD[1])
        rect(img, x - 4, 43, x + 4, 43, WOOD[2])
    rect(img, 5, 7, 42, 8, BRASS[2])
    rect(img, 5, 7, 42, 7, BRASS[3])
    for x in (4, 43):
        ellipse(img, x, 7, 1, 1, BRASS[2])
        put(img, x, 6, BRASS[3])
    for cx, colours, sway in TUNICS:
        tunic(img, cx + (sway if frame == 1 else 0), colours, 11)
    # A little round mirror leaning on the right stand, catching the light.
    ellipse(img, 39, 36, 4, 5, WOOD[1])
    ellipse(img, 39, 36, 3, 4, GLASS[0])
    ellipse(img, 38, 35, 2, 3, GLASS[1])
    put(img, 37, 33 + frame, GLASS[2])
    put(img, 38, 34 + frame, GLASS[2])
    # A shoe box under the rail.
    rect(img, 13, 38, 24, 44, RED[1])
    rect(img, 13, 38, 24, 39, RED[2])
    rect(img, 18, 38, 19, 44, GOLD[2])
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (96, 48), CLEAR)
    sheet.alpha_composite(rack(0), (0, 0))
    sheet.alpha_composite(rack(1), (48, 0))
    sheet.save(ROOT / "assets/sprites/objects/clothes_rack.png")
    print("clothes_rack.png 96 x 48")


if __name__ == "__main__":
    main()
