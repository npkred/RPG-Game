"""Draws the pictures for fishing on the Sunny Shore.

Run from the project folder:  python3 raw_assets/sprites/make_fishing_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/fishing_spot.png  2 frames of 48 x 64 side by side:
                                           a mooring post with a fish sign and
                                           a bucket, ripples in the water in
                                           front of it. The post's foot (the
                                           node's position) is at (24, 40).
  assets/ui/menus/fishing_fish.png         6 frames of 32 x 16: minnow, perch,
                                           silver eel, alien guppy, old boot,
                                           golden carp (the order of
                                           data/items/fish.json)
  assets/ui/menus/fishing_float.png        2 frames of 8 x 12: the float
                                           bobbing, then pulled under
  assets/ui/icons/icon_fishing_rod.png     10 x 10, Maren's spare rod
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (24, 16, 22, 255)
WOOD_DARK = (88, 56, 34, 255)
WOOD = (132, 88, 52, 255)
WOOD_LIGHT = (176, 124, 72, 255)
ROPE = (214, 190, 130, 255)
ROPE_DARK = (160, 134, 84, 255)
SIGN = (196, 150, 92, 255)
WHITE = (240, 240, 232, 255)
FOAM = (220, 244, 250, 255)
FOAM_DIM = (160, 214, 232, 255)
RED = (214, 52, 48, 255)
METAL = (150, 156, 170, 255)
METAL_DARK = (96, 100, 116, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


def ellipse(img, cx, cy, rx, ry, color):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0:
                put(img, x, y, color)


def ring(img, cx, cy, rx, ry, color, gap=0.0):
    """The edge of an ellipse, one pixel thick. gap: leave the top and bottom
    this open (0 to 1), so the ring reads as two arcs."""
    for step in range(360):
        a = math.radians(step)
        if abs(math.cos(a)) < gap:
            continue
        put(img, round(cx + rx * math.cos(a)), round(cy + ry * math.sin(a)), color)


def outline(img, skip_below=None):
    """A dark ring round everything drawn so far (not below skip_below)."""
    src = img.copy()
    for y in range(img.height):
        if skip_below is not None and y >= skip_below:
            break
        for x in range(img.width):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src.getpixel((nx, ny))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break


def from_rows(img, rows, colors, left=0, top=0):
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colors:
                put(img, left + x, top + y, colors[ch])


# --- the fishing spot ----------------------------------------------------------


def draw_spot(frame):
    img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    # The mooring post, its top worn round, with rope wound round it.
    rect(img, 20, 12, 27, 40, WOOD)
    rect(img, 20, 12, 21, 40, WOOD_LIGHT)
    rect(img, 26, 12, 27, 40, WOOD_DARK)
    rect(img, 21, 10, 26, 11, WOOD_LIGHT)
    for y in (18, 31, 36):
        rect(img, 22, y, 25, y, WOOD_DARK)
    for y in range(24, 29):
        rect(img, 19, y, 28, y, ROPE if y % 2 else ROPE_DARK)
    # A rope loop hanging down on one side.
    for x, y in [(28, 29), (29, 30), (29, 31), (29, 32), (28, 33)]:
        put(img, x, y, ROPE)
    # A little sign with a fish painted on it, nailed to the post.
    rect(img, 10, 14, 37, 22, SIGN)
    rect(img, 10, 22, 37, 22, WOOD)
    fish = [
        "..WWWW...W",
        ".WWWWWW.WW",
        "WWROWWWWW.",
        ".WWWWWW.WW",
        "..WWWW...W",
    ]
    from_rows(img, fish, {"W": WHITE, "R": WHITE, "O": OUTLINE}, 18, 16)
    put(img, 12, 16, METAL)
    put(img, 35, 16, METAL)
    # A wooden bucket with a fish tail sticking out.
    rect(img, 33, 31, 41, 40, WOOD)
    rect(img, 33, 31, 34, 40, WOOD_LIGHT)
    rect(img, 33, 33, 41, 33, METAL_DARK)
    rect(img, 33, 38, 41, 38, METAL_DARK)
    for x, y in [(36, 29), (37, 30), (38, 29), (35, 28), (39, 28)]:
        put(img, x, y, (200, 210, 220, 255))
    outline(img, skip_below=44)
    # Ripples on the water in front, growing and fading in turn.
    if frame == 0:
        ring(img, 24, 54, 6, 2, FOAM, 0.3)
        ring(img, 24, 54, 12, 4, FOAM_DIM, 0.5)
        put(img, 19, 50, FOAM)
        put(img, 29, 49, FOAM)
    else:
        ring(img, 24, 54, 9, 3, FOAM, 0.3)
        ring(img, 24, 54, 15, 5, FOAM_DIM, 0.5)
        # A little fin breaks the surface.
        for x, y in [(23, 52), (24, 51), (24, 52), (25, 52)]:
            put(img, x, y, METAL)
        put(img, 30, 50, FOAM)
    return img


# --- the fish ------------------------------------------------------------------


def fish_body(img, cx, cy, rx, ry, dark, mid, light, belly):
    ellipse(img, cx, cy, rx, ry, dark)
    ellipse(img, cx, cy - 0.5, rx - 1, ry - 1, mid)
    ellipse(img, cx - rx * 0.2, cy - ry * 0.45, rx * 0.5, max(ry * 0.25, 0.6), light)
    ellipse(img, cx - rx * 0.1, cy + ry * 0.5, rx * 0.6, max(ry * 0.25, 0.6), belly)


def tail(img, x, cy, h, color):
    """A forked tail on the right of the body, joined at x."""
    for i in range(h):
        half = 1 + int(i * 0.7)
        rect(img, x + i, cy - half, x + i, cy + half, color)
    # The notch of the fork.
    for i in range(h // 2, h):
        half = (i - h // 2 + 1) // 2
        rect(img, x + i, cy - half, x + i, cy + half, (0, 0, 0, 0))


def eye(img, x, y, white=WHITE):
    put(img, x, y, white)
    put(img, x, y + 1, OUTLINE)
    put(img, x + 1, y, OUTLINE)


def draw_minnow():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    fish_body(img, 14, 8, 6, 2.5, (90, 110, 140, 255), (150, 170, 196, 255),
              (210, 224, 240, 255), (226, 232, 240, 255))
    tail(img, 20, 8, 4, (110, 130, 160, 255))
    eye(img, 10, 7)
    outline(img)
    return img


def draw_perch():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    green_dark = (60, 92, 40, 255)
    # The spiny back fin first, so the body covers its foot.
    for x in range(11, 20):
        put(img, x, 3 if x % 2 else 2, (196, 70, 40, 255))
        rect(img, x, 4, x, 5, (196, 70, 40, 255))
    fish_body(img, 14, 8, 9, 4, green_dark, (112, 150, 64, 255), (168, 196, 96, 255),
              (230, 210, 140, 255))
    for x in (11, 14, 17, 20):
        rect(img, x, 5, x, 9, green_dark)
    tail(img, 23, 8, 5, (214, 92, 52, 255))
    rect(img, 12, 12, 14, 13, (214, 92, 52, 255))
    eye(img, 7, 7, (250, 220, 90, 255))
    put(img, 5, 9, OUTLINE)
    outline(img)
    return img


def draw_eel():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    dark = (90, 100, 120, 255)
    mid = (170, 180, 200, 255)
    light = (226, 232, 244, 255)
    for x in range(3, 29):
        y = 8 + round(2.2 * math.sin((x - 3) / 4.0))
        thick = 2 if x < 24 else 1
        rect(img, x, y - thick, x, y + thick - 1, mid)
        put(img, x, y - thick, light)
        put(img, x, y + thick - 1, dark)
    # A thin fin along the back that runs into the tail.
    for x in range(10, 29, 2):
        y = 8 + round(2.2 * math.sin((x - 3) / 4.0))
        put(img, x, y - 3, (130, 140, 160, 255))
    rect(img, 2, 7, 4, 9, mid)
    eye(img, 4, 7)
    outline(img)
    return img


def draw_guppy():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    glow = (120, 250, 220, 255)
    fan = (200, 90, 220, 255)
    fan_light = (240, 150, 250, 255)
    # A big fan tail.
    for i in range(8):
        rect(img, 19 + i, 8 - 1 - i // 2 - i // 3, 19 + i, 8 + 1 + i // 2 + i // 3,
             fan_light if i % 2 else fan)
    fish_body(img, 13, 8, 7, 3.5, (30, 130, 130, 255), (60, 200, 180, 255), glow,
              (180, 250, 230, 255))
    for x, y in [(12, 6), (16, 9), (10, 10), (15, 6)]:
        put(img, x, y, fan)
    # An eye on a stalk, glowing at the tip.
    rect(img, 9, 2, 9, 4, (30, 130, 130, 255))
    rect(img, 8, 1, 10, 1, glow)
    put(img, 9, 0, glow)
    eye(img, 8, 7, (250, 250, 140, 255))
    outline(img)
    return img


def draw_boot():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    leather = (120, 78, 48, 255)
    leather_dark = (80, 50, 32, 255)
    leather_light = (160, 110, 70, 255)
    rect(img, 15, 1, 22, 11, leather)           # the leg of the boot
    rect(img, 15, 1, 16, 11, leather_light)
    rect(img, 8, 8, 22, 12, leather)           # the foot
    ellipse(img, 10, 10, 3, 2, leather)
    rect(img, 7, 13, 23, 14, leather_dark)     # the sole
    for y in (3, 5, 7):
        rect(img, 17, y, 20, y, ROPE)          # laces
    rect(img, 14, 0, 23, 1, leather_dark)
    # Weed hanging off it, and a drip.
    for x, y in [(22, 2), (23, 3), (24, 4), (24, 5), (23, 6)]:
        put(img, x, y, (70, 150, 70, 255))
    put(img, 9, 15, (150, 210, 240, 255))
    outline(img)
    return img


def draw_carp():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    gold_dark = (176, 112, 20, 255)
    gold = (244, 188, 48, 255)
    gold_light = (255, 236, 140, 255)
    fin = (240, 110, 40, 255)
    for x in range(10, 20):
        rect(img, x, 1 + (x % 3 == 0), x, 3, fin)
    fish_body(img, 14, 8, 11, 5, gold_dark, gold, gold_light, (255, 224, 130, 255))
    # Scales: little curves in rows.
    for y in (6, 9):
        for x in range(9 + (y % 2) * 2, 22, 4):
            put(img, x, y, gold_dark)
            put(img, x + 1, y + 1, gold_dark)
    tail(img, 25, 8, 6, fin)
    rect(img, 12, 13, 15, 14, fin)
    eye(img, 6, 6)
    # Whiskers.
    for x, y in [(3, 10), (2, 11), (1, 12), (4, 11), (4, 12)]:
        put(img, x, y, gold_dark)
    outline(img)
    # A sparkle.
    for x, y in [(27, 1), (26, 2), (28, 2), (27, 3), (27, 2)]:
        put(img, x, y, WHITE)
    return img


# --- the float and the rod -----------------------------------------------------


def draw_float(under):
    img = Image.new("RGBA", (8, 12), (0, 0, 0, 0))
    if not under:
        rect(img, 3, 0, 4, 2, OUTLINE)
        ellipse(img, 3.5, 5, 2, 2, RED)
        rect(img, 2, 6, 5, 7, WHITE)
        put(img, 2, 4, (255, 140, 130, 255))
        rect(img, 3, 8, 4, 9, WHITE)
    else:
        # Only the tip shows, and a splash round it.
        rect(img, 3, 8, 4, 10, RED)
        outline(img)
        for x, y in [(0, 9), (1, 8), (6, 8), (7, 9), (1, 5), (6, 5), (3, 4), (4, 3)]:
            put(img, x, y, FOAM)
        return img
    outline(img)
    return img


def draw_rod_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    colors = {"O": OUTLINE, "W": WOOD_LIGHT, "w": WOOD_DARK, "M": METAL, "L": WHITE, "R": RED}
    picture = [
        "........WL",
        ".......W.L",
        "......W..L",
        ".....W...L",
        "....W....L",
        "..MW.....L",
        "..Mw.....R",
        ".ww.......",
        "ww........",
        "w.........",
    ]
    from_rows(img, picture, colors)
    return img


def main():
    spot = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    for i in range(2):
        spot.paste(draw_spot(i), (i * 48, 0))
    spot.save(ROOT + "assets/sprites/objects/fishing_spot.png")
    fish = Image.new("RGBA", (32 * 6, 16), (0, 0, 0, 0))
    for i, make in enumerate((draw_minnow, draw_perch, draw_eel, draw_guppy, draw_boot,
                              draw_carp)):
        fish.paste(make(), (i * 32, 0))
    fish.save(ROOT + "assets/ui/menus/fishing_fish.png")
    floats = Image.new("RGBA", (16, 12), (0, 0, 0, 0))
    for i in range(2):
        floats.paste(draw_float(i == 1), (i * 8, 0))
    floats.save(ROOT + "assets/ui/menus/fishing_float.png")
    draw_rod_icon().save(ROOT + "assets/ui/icons/icon_fishing_rod.png")
    print("Wrote fishing_spot.png, fishing_fish.png, fishing_float.png, icon_fishing_rod.png")


if __name__ == "__main__":
    main()
