"""Draws the pictures for fishing on the Sunny Shore.

Run from the project folder:  python3 raw_assets/sprites/make_fishing_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/fishing_spot.png  2 frames of 48 x 64 side by side:
                                           a mooring post with a fish sign and
                                           a bucket, ripples in the water in
                                           front of it. The post's foot (the
                                           node's position) is at (24, 40).
  assets/ui/menus/fishing_fish.png         20 frames of 32 x 16: minnow,
                                           perch, silver eel, alien guppy, old
                                           boot, golden carp, brook trout, mud
                                           catfish, flounder, red crab, goo
                                           leech, star squid, then the fish of
                                           the deep sea: sea bass, lanternfish,
                                           giant tuna and the starfin, then the
                                           reef of Lighthouse Isle: coral
                                           snapper, pufferfish, parrotfish and
                                           the moonray (the order of
                                           data/items/fish.json)
  assets/ui/menus/fishing_float.png        2 frames of 8 x 12: the float
                                           bobbing, then pulled under
  assets/ui/icons/icon_fishing_rod.png     10 x 10, Maren's spare rod
  assets/ui/icons/icon_sturdy_line.png     10 x 10, a spool of thick line
                                           (Captain Corwin's reward)
  assets/ui/icons/icon_shiny_lure.png      10 x 10, a silver spoon lure with
                                           a red bead (sold by Tobin)
  assets/ui/icons/icon_golden_hook.png     10 x 10, a golden fish hook (from
                                           Tamsin, the lighthouse keeper)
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


def draw_trout():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    olive = (96, 112, 60, 255)
    olive_dark = (60, 72, 36, 255)
    pink = (226, 128, 132, 255)
    fish_body(img, 14, 8, 10, 4, olive_dark, olive, (150, 164, 96, 255), (196, 196, 150, 255))
    # The pink band along the side, and red and dark spots.
    for x in range(7, 22):
        put(img, x, 8, pink)
    for x, y in [(9, 6), (13, 5), (17, 6), (20, 7), (11, 9), (15, 10), (19, 9)]:
        put(img, x, y, (196, 50, 46, 255) if (x + y) % 2 else olive_dark)
    tail(img, 24, 8, 5, olive)
    rect(img, 12, 2, 16, 3, olive_dark)          # the back fin
    rect(img, 12, 12, 13, 13, pink)
    eye(img, 6, 7)
    outline(img)
    return img


def draw_catfish():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    mud = (112, 98, 80, 255)
    mud_dark = (66, 56, 46, 255)
    mud_light = (152, 138, 112, 255)
    belly = (200, 186, 154, 255)
    # A body that is wide and flat at the head and thin at the tail.
    for x in range(3, 25):
        half = 4.6 - 2.6 * (x - 3) / 21.0
        top = round(8 - half)
        bottom = round(8 + half * 0.8)
        rect(img, x, top, x, bottom, mud)
        put(img, x, top, mud_dark)
        put(img, x, top + 1, mud_light)
        put(img, x, bottom, belly)
        if bottom - 1 > top + 1:
            put(img, x, bottom - 1, belly)
    for x, y in [(11, 6), (15, 7), (19, 7), (13, 9), (9, 5)]:
        put(img, x, y, mud_dark)
    tail(img, 24, 8, 5, mud_dark)
    rect(img, 12, 3, 14, 4, mud_dark)            # the back fin
    rect(img, 9, 12, 11, 12, mud_dark)           # a belly fin
    eye(img, 6, 6, (230, 210, 120, 255))
    outline(img)
    # Long whiskers, drawn after the outline so they stay thin.
    whisker = (214, 196, 150, 255)
    for x, y in [(2, 9), (1, 10), (0, 11), (2, 11), (2, 12), (1, 13),
                 (2, 5), (1, 4), (0, 3)]:
        put(img, x, y, whisker)
    return img


def draw_flounder():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    sand = (182, 150, 104, 255)
    sand_dark = (130, 102, 66, 255)
    # A flat disc with a frilly fin all round, seen from above.
    ellipse(img, 14, 8, 11, 6, sand_dark)
    ellipse(img, 14, 8, 9, 4.5, sand)
    for x in range(5, 24, 2):
        put(img, x, 2 if x % 4 else 3, sand_dark)
        put(img, x, 14 if x % 4 else 13, sand_dark)
    for x, y in [(10, 6), (15, 9), (19, 6), (12, 10), (17, 5), (21, 9)]:
        put(img, x, y, sand_dark)
        put(img, x + 1, y, (214, 186, 140, 255))
    tail(img, 25, 8, 4, sand_dark)
    # Both eyes on one side.
    eye(img, 7, 5)
    eye(img, 9, 4)
    outline(img)
    return img


def draw_crab():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    red = (206, 58, 44, 255)
    red_dark = (138, 30, 28, 255)
    red_light = (244, 120, 90, 255)
    # Legs first, under the shell.
    for i, x in enumerate((9, 12, 19, 22)):
        rect(img, x, 11, x, 13, red_dark)
        put(img, x + (-1 if i < 2 else 1), 14, red_dark)
    ellipse(img, 16, 9, 7, 4, red_dark)
    ellipse(img, 16, 8.5, 6, 3, red)
    rect(img, 13, 7, 18, 7, red_light)
    # Two big claws held up.
    for cx in (6, 26):
        ellipse(img, cx, 5, 3, 2.5, red_dark)
        ellipse(img, cx, 4.5, 2, 1.5, red)
        put(img, cx, 2, (0, 0, 0, 0))
        put(img, cx, 3, red_dark)
        rect(img, min(cx, 16) + (2 if cx < 16 else -6), 7, min(cx, 16) + (5 if cx < 16 else -3),
             7, red_dark)
    # Eyes on stalks.
    for x in (14, 18):
        put(img, x, 4, red_dark)
        put(img, x, 3, WHITE)
    outline(img)
    return img


def draw_leech():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    goo = (120, 60, 150, 255)
    goo_dark = (70, 30, 96, 255)
    glow = (150, 255, 200, 255)
    # A fat ringed worm in a lazy curve.
    for x in range(4, 28):
        y = 8 + round(1.6 * math.sin((x - 4) / 3.6))
        thick = 3 if 8 < x < 22 else 2
        rect(img, x, y - thick, x, y + thick - 1, goo)
        put(img, x, y - thick, (170, 100, 200, 255))
        put(img, x, y + thick - 1, goo_dark)
        if x % 3 == 0:
            rect(img, x, y - thick + 1, x, y + thick - 2, goo_dark)
    # Glowing spots along the back.
    for x in range(7, 26, 4):
        y = 8 + round(1.6 * math.sin((x - 4) / 3.6))
        put(img, x, y - 1, glow)
    # A round sucker mouth.
    ellipse(img, 3, 8, 2, 2.5, goo_dark)
    put(img, 3, 8, glow)
    outline(img)
    # A drip of goo.
    put(img, 15, 14, glow)
    put(img, 15, 15, (90, 200, 150, 255))
    return img


def draw_squid():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    night = (40, 46, 110, 255)
    night_dark = (22, 24, 64, 255)
    night_light = (80, 90, 170, 255)
    star = (255, 246, 190, 255)
    # Tentacles trailing to the right, then the pointed body on the left.
    for i, base in enumerate((6, 8, 10)):
        for x in range(16, 29 - i):
            y = base + round(1.2 * math.sin((x + i * 2) / 2.2))
            put(img, x, y, night_light if x % 2 else night)
    ellipse(img, 10, 8, 8, 4, night_dark)
    ellipse(img, 10, 7.5, 7, 3, night)
    rect(img, 3, 6, 4, 9, night_dark)           # the pointed tip and fins
    put(img, 2, 7, night_dark)
    put(img, 2, 8, night_dark)
    rect(img, 6, 3, 8, 3, night_dark)
    rect(img, 6, 12, 8, 12, night_dark)
    # The night sky on its skin.
    for x, y in [(6, 6), (9, 9), (11, 5), (13, 8), (8, 7), (12, 10)]:
        put(img, x, y, star if (x + y) % 3 else (160, 220, 255, 255))
    eye(img, 15, 7, (190, 250, 255, 255))
    outline(img)
    for x, y in [(23, 2), (22, 3), (24, 3), (23, 4), (23, 3)]:
        put(img, x, y, star)
    return img


# --- the fish of the deep sea (off the docks of Meadow Harbor) ---------------


def draw_bass():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    back = (58, 74, 92, 255)
    # The spiny back fin, then a deep body with a big jaw.
    for x in range(10, 21):
        rect(img, x, 2 + (x % 2), x, 4, (88, 104, 120, 255))
    fish_body(img, 14, 8, 10, 4.5, back, (120, 138, 156, 255), (180, 196, 210, 255),
              (222, 228, 232, 255))
    for x in range(9, 22, 3):
        put(img, x, 8, back)
        put(img, x + 1, 8, back)
    tail(img, 24, 8, 6, (84, 100, 118, 255))
    rect(img, 4, 9, 7, 9, OUTLINE)             # the wide mouth
    rect(img, 12, 12, 14, 13, (96, 112, 130, 255))
    eye(img, 7, 6, (240, 200, 90, 255))
    outline(img)
    return img


def draw_lanternfish():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    dark = (26, 30, 52, 255)
    glow = (180, 255, 230, 255)
    # A dark round fish with a lure on a stalk over its head.
    fish_body(img, 15, 9, 8, 4.5, dark, (46, 54, 90, 255), (70, 82, 130, 255),
              (60, 66, 100, 255))
    tail(img, 22, 9, 5, (40, 46, 80, 255))
    for x, y in [(10, 4), (9, 3), (8, 2), (7, 2), (6, 2)]:
        put(img, x, y, (90, 96, 130, 255))
    rect(img, 7, 9, 10, 10, (230, 230, 236, 255))   # little sharp teeth
    put(img, 8, 10, OUTLINE)
    put(img, 10, 10, OUTLINE)
    eye(img, 11, 6, (255, 250, 210, 255))
    outline(img)
    # The glowing bulb and the lights along its side (after the outline).
    ellipse(img, 4.5, 3, 1.6, 1.6, glow)
    put(img, 4, 2, WHITE)
    for x, y in [(1, 3), (8, 3)]:
        put(img, x, y, (120, 220, 200, 255))
    for x in range(13, 21, 2):
        put(img, x, 11, glow)
    return img


def draw_tuna():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    back = (28, 44, 96, 255)
    finlet = (250, 210, 60, 255)
    # A long, heavy fish: a dark blue back, a silver belly, yellow finlets.
    rect(img, 14, 2, 16, 4, back)
    rect(img, 15, 1, 15, 1, back)
    fish_body(img, 13, 8, 11, 4.5, back, (60, 86, 150, 255), (110, 140, 200, 255),
              (214, 222, 232, 255))
    ellipse(img, 13, 9.5, 9, 1.4, (190, 200, 214, 255))
    for x in (19, 21, 23):
        put(img, x, 4, finlet)
        put(img, x, 12, finlet)
    # The tall sickle tail.
    for i in range(6):
        rect(img, 25 + i, 7 - i - (i > 2), 25 + i, 9 + i + (i > 2), back)
    for i in range(3, 6):
        rect(img, 25 + i, 8 - (i - 3), 25 + i, 8 + (i - 3), (0, 0, 0, 0))
    eye(img, 5, 7)
    outline(img)
    return img


def draw_starfin():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    deep = (20, 40, 110, 255)
    blue = (50, 90, 190, 255)
    pale = (140, 190, 255, 255)
    gold = (255, 220, 110, 255)
    # Tall pointed gold fins above and below, like the points of a star,
    # then a deep blue body.
    for y in range(0, 6):
        left = round(16 - (y / 5.0) * 7)
        rect(img, left, y, 16, y, gold if y > 0 else WHITE)
    for y in range(11, 16):
        right = round(11 + (15 - y) / 4.0 * 6)
        rect(img, 11, y, right, y, gold)
    fish_body(img, 14, 8, 10, 4, deep, blue, pale, (120, 160, 230, 255))
    tail(img, 24, 8, 6, gold)
    for x, y in [(9, 7), (13, 9), (17, 6), (20, 9), (11, 10)]:
        put(img, x, y, WHITE)
    eye(img, 6, 6, (255, 250, 220, 255))
    outline(img)
    for x, y in [(27, 1), (26, 2), (28, 2), (27, 3), (27, 2), (3, 13), (3, 12), (2, 13)]:
        put(img, x, y, gold if y > 10 else WHITE)
    return img


def draw_snapper():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    red = (176, 40, 52, 255)
    # A spiny red back fin, a deep red body with a pale belly, a yellow eye.
    for x in range(9, 20):
        rect(img, x, 2 + (x % 3 == 0), x, 4, (214, 70, 76, 255))
    fish_body(img, 14, 8, 10, 4.5, red, (222, 74, 80, 255), (250, 150, 140, 255),
              (252, 214, 200, 255))
    for x in range(9, 21, 4):
        put(img, x, 7, (250, 170, 160, 255))
    tail(img, 24, 8, 6, (200, 54, 64, 255))
    rect(img, 4, 9, 6, 9, OUTLINE)
    rect(img, 12, 12, 14, 13, (230, 96, 100, 255))
    eye(img, 7, 6, (255, 220, 80, 255))
    outline(img)
    return img


def draw_puffer():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    tan = (214, 176, 92, 255)
    # A round, puffed-up fish with spikes all round, dark spots and a pout.
    for a in range(0, 360, 30):
        r = math.radians(a)
        for d in (6.5, 7.5):
            put(img, round(15 + d * 1.15 * math.cos(r)), round(8 + d * math.sin(r)),
                (150, 120, 60, 255))
    fish_body(img, 15, 8, 7, 6, (168, 132, 62, 255), tan, (244, 222, 150, 255),
              (250, 244, 214, 255))
    for x, y in [(13, 4), (17, 5), (19, 8), (15, 7), (12, 9)]:
        put(img, x, y, (110, 82, 40, 255))
    tail(img, 22, 8, 4, (196, 156, 80, 255))
    rect(img, 7, 8, 8, 9, (220, 120, 110, 255))    # the little round mouth
    put(img, 7, 8, OUTLINE)
    eye(img, 10, 5)
    outline(img)
    return img


def draw_parrotfish():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    green = (36, 150, 120, 255)
    # A long blue-green body in bright patches, a pink fin and a parrot beak.
    rect(img, 11, 2, 19, 4, (232, 110, 170, 255))
    fish_body(img, 15, 8, 10, 4.5, (24, 104, 110, 255), green, (110, 220, 190, 255),
              (120, 200, 230, 255))
    for x, y in [(11, 6), (12, 6), (16, 9), (17, 9), (20, 6), (21, 7)]:
        put(img, x, y, (250, 200, 70, 255))
    for x, y in [(14, 6), (18, 7), (13, 9), (19, 10)]:
        put(img, x, y, (232, 110, 170, 255))
    tail(img, 25, 8, 6, (232, 110, 170, 255))
    # The beak: two pale teeth plates at the front.
    rect(img, 4, 7, 6, 8, (236, 236, 214, 255))
    put(img, 4, 8, OUTLINE)
    eye(img, 8, 6, (255, 240, 120, 255))
    outline(img)
    return img


def draw_moonray():
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    dark = (70, 92, 164, 255)
    pale = (190, 214, 250, 255)
    glow = (236, 250, 255, 255)
    # A ray seen from above: wide pointed wings, a pale glowing back with moon
    # marks, and a long thin tail to the right.
    for y in range(1, 15):
        half = 11 - abs(y - 7.5) * 1.35
        if half > 0:
            rect(img, round(13 - half), y, round(13 + half * 0.7), y, dark)
    ellipse(img, 12, 7.5, 6, 3.5, (122, 150, 214, 255))
    ellipse(img, 11, 7, 3.5, 2, pale)
    for x in range(21, 31):
        put(img, x, 8 + (x > 27), (110, 132, 196, 255))
    put(img, 4, 6, OUTLINE)
    put(img, 4, 9, OUTLINE)
    outline(img)
    # The moon marks and the glow on its wings (after the outline).
    for x, y in [(9, 7), (12, 6), (14, 9), (6, 4), (6, 11), (16, 5), (16, 10)]:
        put(img, x, y, glow)
    put(img, 30, 9, glow)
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


def draw_line_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    colors = {"O": OUTLINE, "W": WOOD_LIGHT, "w": WOOD_DARK, "L": WHITE, "l": FOAM_DIM,
              "M": METAL}
    picture = [
        ".OOOOOOO..",
        ".OwwwwwO..",
        "..OLLLO...",
        "..OlLlO...",
        "..OLLLO...",
        "..OlLlO...",
        "..OLLLOLL.",
        ".OwwwwwO.L",
        ".OOOOOOO.L",
        ".........M",
    ]
    from_rows(img, picture, colors)
    return img


def draw_lure_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    colors = {"O": OUTLINE, "M": METAL, "m": METAL_DARK, "L": WHITE, "R": RED}
    picture = [
        "....O.....",
        "...OMO....",
        "..OLMMO...",
        "..OLMmO...",
        "..OMMmO...",
        "...OmO....",
        "....R.....",
        "..M.M.....",
        "..MMM.....",
        "...M......",
    ]
    from_rows(img, picture, colors)
    return img


def draw_hook_icon():
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    gold = (250, 206, 70, 255)
    gold_dark = (190, 130, 30, 255)
    colors = {"O": OUTLINE, "G": gold, "g": gold_dark, "L": WHITE}
    picture = [
        "....OOO...",
        "....OLO...",
        "....OGO...",
        "....OGO...",
        "....OGO...",
        ".O..OGO...",
        "OLO.OGO...",
        "OGOOOgO...",
        ".OgGGgO...",
        "..OOOO....",
    ]
    from_rows(img, picture, colors)
    return img


def main():
    spot = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    for i in range(2):
        spot.paste(draw_spot(i), (i * 48, 0))
    spot.save(ROOT + "assets/sprites/objects/fishing_spot.png")
    makers = (draw_minnow, draw_perch, draw_eel, draw_guppy, draw_boot, draw_carp,
              draw_trout, draw_catfish, draw_flounder, draw_crab, draw_leech, draw_squid,
              draw_bass, draw_lanternfish, draw_tuna, draw_starfin,
              draw_snapper, draw_puffer, draw_parrotfish, draw_moonray)
    fish = Image.new("RGBA", (32 * len(makers), 16), (0, 0, 0, 0))
    for i, make in enumerate(makers):
        fish.paste(make(), (i * 32, 0))
    fish.save(ROOT + "assets/ui/menus/fishing_fish.png")
    floats = Image.new("RGBA", (16, 12), (0, 0, 0, 0))
    for i in range(2):
        floats.paste(draw_float(i == 1), (i * 8, 0))
    floats.save(ROOT + "assets/ui/menus/fishing_float.png")
    draw_rod_icon().save(ROOT + "assets/ui/icons/icon_fishing_rod.png")
    draw_line_icon().save(ROOT + "assets/ui/icons/icon_sturdy_line.png")
    draw_lure_icon().save(ROOT + "assets/ui/icons/icon_shiny_lure.png")
    draw_hook_icon().save(ROOT + "assets/ui/icons/icon_golden_hook.png")
    print("Wrote fishing_spot.png, fishing_fish.png, fishing_float.png and the icons")


if __name__ == "__main__":
    main()
