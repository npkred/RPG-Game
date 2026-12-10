"""Draws the things in the hero's home, the Cozy Cottage.

Run from the project folder:  python3 raw_assets/sprites/make_home_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/storage_chest.png  96 x 38, two frames of 48 x 38:
      the big storage trunk closed, then open

Every picture stands on its feet: the bottom rows are the floor, with a soft
shadow under the trunk.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (34, 20, 22, 255)
SHADOW = (0, 0, 0, 70)

# The trunk: warm oak planks with dark iron bands and a brass lock.
WOOD_DARK = (112, 60, 38, 255)
WOOD = (156, 90, 52, 255)
WOOD_LIGHT = (196, 124, 70, 255)
WOOD_SHINE = (226, 160, 98, 255)
SEAM = (88, 46, 32, 255)
IRON_DARK = (52, 52, 66, 255)
IRON = (88, 90, 108, 255)
IRON_LIGHT = (138, 142, 160, 255)
BRASS_DARK = (150, 98, 30, 255)
BRASS = (222, 170, 58, 255)
BRASS_LIGHT = (255, 230, 130, 255)
INSIDE = (40, 22, 22, 255)
INSIDE_LIGHT = (70, 40, 32, 255)

CHEST_W, CHEST_H = 48, 38
# Rows of the trunk (0 is the top of the picture).
LID_TOP = 6  # the curved lid's top edge in the middle
LID_SEAM = 16  # where the lid meets the box
BODY_BOTTOM = 34  # the last row of the box above its feet
LEFT, RIGHT = 3, 44  # the trunk's outer columns
BANDS = ((9, 11), (36, 38))  # the iron bands, column ranges


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def lid_top_row(x):
    """The top edge of the closed lid at column x: a gentle arch."""
    middle = (LEFT + RIGHT) / 2
    t = (x - middle) / ((RIGHT - LEFT) / 2)
    return round(LID_TOP + 4 * t * t)


def draw_shadow(img, ox):
    for y in range(BODY_BOTTOM - 1, CHEST_H):
        for x in range(LEFT - 2, RIGHT + 3):
            dx = (x - (LEFT + RIGHT) / 2) / ((RIGHT - LEFT) / 2 + 2)
            dy = (y - (CHEST_H - 2.5)) / 3.0
            if dx * dx + dy * dy <= 1.0:
                put(img, ox + x, y, SHADOW)


def draw_body(img, ox):
    """The box: planks across, iron bands down, feet at the corners."""
    for y in range(LID_SEAM, BODY_BOTTOM + 1):
        for x in range(LEFT, RIGHT + 1):
            plank = (y - LID_SEAM) % 6
            color = WOOD
            if plank == 0:
                color = SEAM
            elif plank == 1:
                color = WOOD_LIGHT
            elif plank == 5:
                color = WOOD_DARK
            if x <= LEFT + 1:
                color = WOOD_DARK
            elif x >= RIGHT - 1:
                color = SEAM
            put(img, ox + x, y, color)
        # Knots in the wood.
    for kx, ky in ((17, 22), (30, 28), (24, 31)):
        put(img, ox + kx, ky, WOOD_DARK)
        put(img, ox + kx + 1, ky, SEAM)
    for x0, x1 in BANDS:
        for y in range(LID_SEAM, BODY_BOTTOM + 1):
            for x in range(x0, x1 + 1):
                color = IRON
                if x == x0:
                    color = IRON_LIGHT
                elif x == x1:
                    color = IRON_DARK
                put(img, ox + x, y, color)
        for y in (LID_SEAM + 4, BODY_BOTTOM - 3):
            put(img, ox + x0 + 1, y, IRON_LIGHT)
    # The rim along the bottom and the feet.
    for x in range(LEFT, RIGHT + 1):
        put(img, ox + x, BODY_BOTTOM, IRON_DARK)
    for fx in (LEFT + 1, RIGHT - 4):
        for y in range(BODY_BOTTOM + 1, BODY_BOTTOM + 3):
            for x in range(fx, fx + 4):
                put(img, ox + x, y, IRON if x < fx + 3 else IRON_DARK)
    # The outline round the box.
    for y in range(LID_SEAM, BODY_BOTTOM + 1):
        put(img, ox + LEFT - 1, y, OUTLINE)
        put(img, ox + RIGHT + 1, y, OUTLINE)
    for x in range(LEFT - 1, RIGHT + 2):
        put(img, ox + x, BODY_BOTTOM + 1, OUTLINE)
    for fx in (LEFT + 1, RIGHT - 4):
        for x in range(fx - 1, fx + 5):
            put(img, ox + x, BODY_BOTTOM + 3, OUTLINE)
        for y in range(BODY_BOTTOM + 1, BODY_BOTTOM + 3):
            put(img, ox + fx - 1, y, OUTLINE)
            put(img, ox + fx + 4, y, OUTLINE)


def draw_closed_lid(img, ox):
    """The curved lid, lit from above, with the bands running over it."""
    for x in range(LEFT, RIGHT + 1):
        top = lid_top_row(x)
        for y in range(top, LID_SEAM):
            t = (y - top) / max(1, LID_SEAM - top)
            if t < 0.2:
                color = WOOD_SHINE
            elif t < 0.5:
                color = WOOD_LIGHT
            elif t < 0.85:
                color = WOOD
            else:
                color = WOOD_DARK
            if x <= LEFT + 1:
                color = WOOD_DARK if t > 0.2 else WOOD
            elif x >= RIGHT - 1:
                color = SEAM
            put(img, ox + x, y, color)
        put(img, ox + x, top - 1, OUTLINE)
    for x0, x1 in BANDS:
        for x in range(x0, x1 + 1):
            for y in range(lid_top_row(x), LID_SEAM):
                color = IRON
                if y == lid_top_row(x):
                    color = IRON_LIGHT
                elif x == x1:
                    color = IRON_DARK
                put(img, ox + x, y, color)
    # The lid's lip over the box.
    for x in range(LEFT - 1, RIGHT + 2):
        put(img, ox + x, LID_SEAM - 1, OUTLINE if x in (LEFT - 1, RIGHT + 1) else IRON_DARK)
        put(img, ox + x, LID_SEAM, IRON if LEFT <= x <= RIGHT else OUTLINE)
    for x in range(LEFT, RIGHT + 1):
        put(img, ox + x, LID_SEAM + 1, IRON_DARK)
    for y in range(lid_top_row(LEFT), LID_SEAM):
        put(img, ox + LEFT - 1, y, OUTLINE)
        put(img, ox + RIGHT + 1, y, OUTLINE)
    draw_lock(img, ox, LID_SEAM - 4)


def draw_lock(img, ox, top):
    """The brass lock plate with a little star on it."""
    cx = (LEFT + RIGHT) // 2
    for y in range(top, top + 9):
        for x in range(cx - 4, cx + 5):
            edge = y in (top, top + 8) or x in (cx - 4, cx + 4)
            if edge:
                put(img, ox + x, y, OUTLINE)
            else:
                color = BRASS
                if y == top + 1 or x == cx - 3:
                    color = BRASS_LIGHT
                elif y == top + 7 or x == cx + 3:
                    color = BRASS_DARK
                put(img, ox + x, y, color)
    # The keyhole.
    put(img, ox + cx, top + 3, OUTLINE)
    put(img, ox + cx, top + 4, OUTLINE)
    put(img, ox + cx, top + 5, OUTLINE)
    put(img, ox + cx - 1, top + 3, BRASS_DARK)


def draw_open_lid(img, ox):
    """The lid thrown back: its dark underside stands up behind the box,
    and the inside of the box shows, with a glint of what is stored."""
    back_top = 1
    for x in range(LEFT, RIGHT + 1):
        for y in range(back_top, LID_SEAM - 5):
            color = INSIDE_LIGHT if y < back_top + 2 else WOOD_DARK
            if (y - back_top) % 4 == 3:
                color = SEAM
            if x in (LEFT, RIGHT):
                color = SEAM
            put(img, ox + x, y, color)
        put(img, ox + x, back_top - 1, OUTLINE)
    for x0, x1 in BANDS:
        for x in range(x0, x1 + 1):
            for y in range(back_top, LID_SEAM - 5):
                put(img, ox + x, y, IRON_DARK if x == x1 else IRON)
    for y in range(back_top, LID_SEAM - 5):
        put(img, ox + LEFT - 1, y, OUTLINE)
        put(img, ox + RIGHT + 1, y, OUTLINE)
    # The open top of the box: its back rim, the dark inside and its front rim.
    for x in range(LEFT - 1, RIGHT + 2):
        put(img, ox + x, LID_SEAM - 5, OUTLINE)
    for y in range(LID_SEAM - 4, LID_SEAM):
        for x in range(LEFT, RIGHT + 1):
            color = INSIDE if y > LID_SEAM - 4 else INSIDE_LIGHT
            if x in (LEFT, RIGHT):
                color = WOOD_DARK
            put(img, ox + x, y, color)
        put(img, ox + LEFT - 1, y, OUTLINE)
        put(img, ox + RIGHT + 1, y, OUTLINE)
    # What lies inside: a potion's red, a fish's blue, coins' gold.
    for x, y, color in (
        (14, LID_SEAM - 3, (200, 50, 60, 255)),
        (15, LID_SEAM - 3, (240, 110, 110, 255)),
        (14, LID_SEAM - 2, (150, 30, 44, 255)),
        (22, LID_SEAM - 2, BRASS),
        (23, LID_SEAM - 2, BRASS_LIGHT),
        (24, LID_SEAM - 3, BRASS),
        (29, LID_SEAM - 3, (110, 170, 220, 255)),
        (30, LID_SEAM - 3, (170, 220, 250, 255)),
        (31, LID_SEAM - 3, (110, 170, 220, 255)),
        (32, LID_SEAM - 2, (70, 120, 180, 255)),
    ):
        put(img, ox + x, y, color)
    for x in range(LEFT - 1, RIGHT + 2):
        put(img, ox + x, LID_SEAM, IRON if LEFT <= x <= RIGHT else OUTLINE)
    for x in range(LEFT, RIGHT + 1):
        put(img, ox + x, LID_SEAM + 1, IRON_DARK)
    draw_lock(img, ox, LID_SEAM + 1)


def draw_storage_chest():
    img = Image.new("RGBA", (CHEST_W * 2, CHEST_H), (0, 0, 0, 0))
    for frame in range(2):
        ox = frame * CHEST_W
        draw_shadow(img, ox)
        draw_body(img, ox)
        if frame == 0:
            draw_closed_lid(img, ox)
        else:
            draw_open_lid(img, ox)
    img.save(ROOT + "assets/sprites/objects/storage_chest.png")


def main():
    draw_storage_chest()


if __name__ == "__main__":
    main()
