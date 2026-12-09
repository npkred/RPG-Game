"""Draws the pictures for Lighthouse Isle, the island off Meadow Harbor.

Run from the project folder:  python3 raw_assets/sprites/make_isle_art.py
Needs Pillow. Writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/lighthouse.png       2 frames of 112 x 240 side by
                                              side: the lighthouse with its
                                              lamp dark, then lit. A stone
                                              footing, a red and white
                                              striped tower, a door at the
                                              bottom in the middle, a gallery
                                              with a railing, the glass lamp
                                              room and a red dome. The tower
                                              stands on the bottom rows: the
                                              node's position is the middle of
                                              the bottom edge.
  assets/sprites/objects/palm_tree.png        80 x 112: a palm tree, its
                                              trunk leaning a little, with
                                              coconuts under the leaves. Its
                                              foot is the middle of the bottom
                                              edge.
  assets/sprites/objects/lighthouse_lamp.png  4 frames of 48 x 56: the great
                                              lamp at the top of the tower,
                                              cold, then burning (three frames
                                              of a flickering flame behind the
                                              lens). Its foot is the middle of
                                              the bottom edge.
  assets/tilesets/overworld/overworld_top.png row 11 is added below the
      first eleven rows (which stay as they are), for the shores of an
      island:
        0-3  shallow water with a round bit of beach in one corner (top left,
             top right, bottom left, bottom right): the corners where the
             sea goes round the end of a beach.
        4-7  deep water with a round bit of shallow water in one corner (top
             left, top right, bottom left, bottom right).
        8    shallow water over a reef: pink and orange coral and a rock.
        9    beach sand with a shell, a starfish and pebbles.
"""

import math
import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (22, 20, 30, 255)
CLEAR = (0, 0, 0, 0)

STONE = (138, 136, 130, 255)
STONE_LIGHT = (176, 172, 162, 255)
STONE_DARK = (92, 90, 90, 255)
RED = (196, 48, 46, 255)
WHITE = (236, 232, 222, 255)
METAL = (64, 70, 82, 255)
METAL_LIGHT = (112, 120, 134, 255)
BRASS = (200, 156, 60, 255)
BRASS_LIGHT = (246, 210, 110, 255)
BRASS_DARK = (132, 94, 34, 255)
GLASS = (54, 78, 106, 255)
GLASS_LIGHT = (110, 150, 180, 255)
LAMP_HOT = (255, 250, 214, 255)
LAMP_WARM = (255, 214, 96, 255)
LAMP_GLOW = (255, 170, 60, 255)
WOOD = (110, 70, 42, 255)
WOOD_DARK = (74, 46, 28, 255)
WOOD_LIGHT = (150, 100, 60, 255)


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


def shade(color, amount):
    """Lighter (amount > 1) or darker (amount < 1)."""
    return tuple(max(0, min(255, round(c * amount))) for c in color[:3]) + (color[3],)


def outline(img):
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src.getpixel((nx, ny))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break


def round_shade(x, left, right):
    """How lit a column of a round tower is: bright on the left, dark on the
    right, like light from the top left."""
    t = (x - left) / max(right - left, 1)
    return 1.18 - 0.5 * t - 0.25 * max(0.0, t - 0.75) * 4


# --- the lighthouse ---------------------------------------------------------------


def draw_lighthouse(lit):
    w, h = 112, 240
    img = Image.new("RGBA", (w, h), CLEAR)
    cx = 56
    # The stone footing, block by block, with two steps up to the door.
    for y in range(206, 236):
        for x in range(6, 106):
            row = (y - 206) // 7
            joint = (y - 206) % 7 == 6 or (x + row * 7) % 16 == 0
            color = STONE_DARK if joint else STONE
            if not joint and (y - 206) % 7 == 0:
                color = STONE_LIGHT
            put(img, x, y, shade(color, round_shade(x, 6, 105) * 0.95 + 0.05))
    rect(img, 40, 230, 71, 236, STONE_LIGHT)
    rect(img, 40, 236, 71, 236, STONE_DARK)
    rect(img, 44, 224, 67, 229, STONE_LIGHT)
    rect(img, 44, 229, 67, 229, STONE_DARK)
    # The tower: red and white bands, narrower at the top, round shading.
    top, bottom = 60, 206
    for y in range(top, bottom):
        t = (y - top) / (bottom - top)
        half = round(30 + 13 * t)
        left, right = cx - half, cx + half - 1
        band = ((bottom - 1 - y) // 24) % 2
        base = RED if band == 0 else WHITE
        for x in range(left, right + 1):
            put(img, x, y, shade(base, round_shade(x, left, right)))
        # A thin dark line where two bands meet.
        if (bottom - 1 - y) % 24 == 0 and y > top:
            for x in range(left, right + 1):
                put(img, x, y, shade(base, 0.72))
    # Two small windows up the tower.
    for wy in (104, 150):
        rect(img, cx - 4, wy, cx + 3, wy + 11, OUTLINE)
        rect(img, cx - 3, wy + 1, cx + 2, wy + 10, GLASS)
        rect(img, cx - 3, wy + 1, cx - 2, wy + 4, GLASS_LIGHT)
        rect(img, cx - 5, wy + 12, cx + 4, wy + 13, STONE_LIGHT)
    # The door: an arched wooden door in a stone frame.
    for y in range(184, 224):
        for x in range(cx - 12, cx + 12):
            arch = y < 192 and ((x - cx + 0.5) ** 2 + (y - 192) ** 2) > 12 ** 2
            if not arch:
                put(img, x, y, STONE_LIGHT if x < cx else STONE)
    for y in range(188, 224):
        for x in range(cx - 9, cx + 9):
            arch = y < 196 and ((x - cx + 0.5) ** 2 + (y - 196) ** 2) > 9 ** 2
            if not arch:
                plank = (x - (cx - 9)) % 6
                put(img, x, y, WOOD_DARK if plank == 0 else (WOOD_LIGHT if plank == 1 else WOOD))
    rect(img, cx - 9, 205, cx + 8, 206, WOOD_DARK)
    put(img, cx + 5, 207, BRASS_LIGHT)
    put(img, cx + 5, 208, BRASS)
    # The gallery round the top: a ledge and a railing with posts.
    rect(img, 16, 56, 95, 61, METAL)
    rect(img, 16, 56, 95, 56, METAL_LIGHT)
    rect(img, 18, 46, 93, 47, METAL)
    for x in range(18, 94, 6):
        rect(img, x, 46, x, 55, METAL if x > cx else METAL_LIGHT)
    # The lamp room: glass panes between iron frames.
    rect(img, 32, 24, 79, 55, METAL)
    for x in range(34, 78):
        for y in range(26, 54):
            if (x - 34) % 11 == 10:
                put(img, x, y, METAL)
                continue
            if lit:
                d = math.hypot((x - cx) / 1.3, y - 40)
                if d < 6:
                    color = LAMP_HOT
                elif d < 12:
                    color = LAMP_WARM
                else:
                    color = LAMP_GLOW
            else:
                color = GLASS
                if (x - 34) % 11 < 3 and y < 40:
                    color = GLASS_LIGHT
            put(img, x, y, color)
    if not lit:
        # The cold lamp, a dark shape behind the glass.
        rect(img, cx - 5, 34, cx + 4, 46, METAL)
        rect(img, cx - 3, 36, cx + 2, 44, (80, 90, 104, 255))
    # The red dome, a ball and a weather vane.
    for y in range(8, 25):
        half = round(math.sqrt(max(0.0, 1 - ((24 - y) / 17.0) ** 2)) * 26)
        for x in range(cx - half, cx + half):
            put(img, x, y, shade(RED, round_shade(x, cx - half, cx + half) * 0.95))
    rect(img, 30, 23, 81, 25, shade(RED, 0.7))
    ellipse(img, cx, 6, 2.5, 2.5, BRASS)
    put(img, cx - 1, 5, BRASS_LIGHT)
    rect(img, cx, 0, cx, 3, METAL)
    rect(img, cx, 1, cx + 6, 1, METAL)
    outline(img)
    if lit:
        # Light spilling out round the lamp room (after the outline).
        for x, y in [(28, 30), (27, 38), (28, 46), (84, 30), (85, 38), (84, 46)]:
            put(img, x, y, LAMP_WARM)
    return img


# --- the palm tree ----------------------------------------------------------------


def draw_palm():
    img = Image.new("RGBA", (80, 112), CLEAR)
    trunk = (150, 108, 64, 255)
    trunk_dark = (104, 72, 40, 255)
    trunk_light = (188, 146, 92, 255)
    # The trunk leans to the right as it rises, ring after ring.
    for y in range(34, 112):
        t = (111 - y) / 77.0
        cx = 38 + round(8 * t * t)
        half = 4 if y > 64 else 3
        for x in range(cx - half, cx + half + 1):
            color = trunk_light if x < cx - 1 else (trunk_dark if x > cx + 1 else trunk)
            if y % 5 == 0:
                color = trunk_dark
            put(img, x, y, color)
    # The leaves: long drooping fronds from the top of the trunk, each a thick
    # rib with leaflets hanging from both sides.
    leaf = (54, 146, 70, 255)
    leaf_dark = (30, 98, 52, 255)
    leaf_light = (112, 196, 96, 255)
    top = (46, 32)
    fronds = [(-178, 36, 0.8), (-150, 30, 0.55), (-115, 22, 0.25), (-65, 22, 0.25),
              (-30, 30, 0.55), (-2, 34, 0.8), (150, 24, 1.0), (30, 24, 1.0)]
    for angle, length, droop in fronds:
        a = math.radians(angle)
        for i in range(length):
            f = i / length
            x = top[0] + math.cos(a) * i
            y = top[1] + math.sin(a) * i + droop * (i * i) / length
            hang = round(7 * (1 - f) + 2)
            for k in range(hang):
                color = leaf_light if k < 2 else (leaf if k < hang - 2 else leaf_dark)
                put(img, round(x), round(y) - 1 + k, color)
                if k < hang - 2:
                    put(img, round(x), round(y) - 2 - k // 3, leaf_light)
    # Coconuts under the leaves.
    for x, y in [(43, 37), (49, 37), (46, 40)]:
        ellipse(img, x, y, 2.5, 2.5, (96, 64, 36, 255))
        put(img, x - 1, y - 1, (140, 100, 60, 255))
    outline(img)
    return img


# --- the great lamp ---------------------------------------------------------------


def draw_lamp(frame):
    img = Image.new("RGBA", (48, 56), CLEAR)
    cx = 24
    # A brass stand and a round iron foot.
    rect(img, 12, 50, 35, 55, METAL)
    rect(img, 12, 50, 35, 50, METAL_LIGHT)
    rect(img, 19, 42, 28, 49, BRASS)
    rect(img, 19, 42, 21, 49, BRASS_LIGHT)
    rect(img, 26, 42, 28, 49, BRASS_DARK)
    # The lens: a tall barrel of glass rings.
    lit = frame > 0
    for y in range(12, 42):
        half = round(13 - abs(y - 27) * 0.18)
        for x in range(cx - half, cx + half):
            ring_line = (y - 12) % 5 == 0
            if lit:
                d = math.hypot((x - cx + 0.5) / 1.2, y - 27)
                flick = (frame - 1) * 1.5
                if d < 5 + flick:
                    color = LAMP_HOT
                elif d < 10 + flick:
                    color = LAMP_WARM
                else:
                    color = LAMP_GLOW
                if ring_line:
                    color = shade(color, 0.82)
            else:
                color = GLASS_LIGHT if x < cx - half + 4 else GLASS
                if ring_line:
                    color = METAL_LIGHT
            put(img, x, y, color)
    # The brass cap with a vent on top.
    rect(img, 10, 8, 37, 11, BRASS)
    rect(img, 10, 8, 37, 8, BRASS_LIGHT)
    rect(img, 18, 3, 29, 7, BRASS_DARK)
    rect(img, 20, 1, 27, 2, BRASS)
    if not lit:
        # The cold wick inside.
        rect(img, cx - 1, 24, cx, 32, METAL)
        put(img, cx - 1, 23, OUTLINE)
    outline(img)
    if lit:
        # Rays round the lens (after the outline), turning a little each frame.
        for i in range(8):
            a = math.radians(i * 45 + frame * 15)
            for r in (17, 19):
                put(img, round(cx + math.cos(a) * r), round(27 + math.sin(a) * r * 0.9),
                    LAMP_WARM if r == 17 else LAMP_GLOW)
    return img


# --- Island shore tiles ------------------------------------------------------

T = 32
FOAM = (166, 252, 219, 255)
FOAM_WHITE = (236, 252, 248, 255)
SAND_EDGE = (186, 146, 92, 255)
SAND_MID = (210, 174, 112, 255)
LIGHT_WATER = (40, 186, 216, 255)
DEEP_RIM = (124, 214, 232, 255)
DEEP_EDGE = (18, 84, 152, 255)
CORAL_PINK = (234, 98, 132, 255)
CORAL_PINK_LIGHT = (255, 160, 184, 255)
CORAL_ORANGE = (246, 150, 70, 255)
CORAL_ORANGE_LIGHT = (255, 206, 120, 255)
CORAL_DARK = (128, 40, 70, 255)
ROCK = (92, 108, 118, 255)
ROCK_LIGHT = (140, 156, 162, 255)
SHELL = (250, 226, 214, 255)
SHELL_DARK = (214, 150, 140, 255)
STAR = (244, 128, 60, 255)
STAR_LIGHT = (255, 188, 110, 255)
STAR_DARK = (170, 70, 36, 255)
PEBBLE = (176, 160, 140, 255)


def cell(sheet, col, row):
    return sheet.crop((col * T, row * T, col * T + T, row * T + T))


def corner_tile(outside, inside, corner, rings, wavy):
    """A tile of the outside picture with a round bit of the inside picture in
    one corner ((0, 0) top left ... (1, 1) bottom right). rings: colours from
    the inside out, one pixel each, round the inside bit. wavy: the bit bulges
    this much more in the middle than at the tile's edges."""
    img = outside.copy()
    cx, cy = corner[0] * T, corner[1] * T
    base = rings[0]
    for y in range(T):
        for x in range(T):
            dx = abs(x + 0.5 - cx)
            dy = abs(y + 0.5 - cy)
            d = math.hypot(dx, dy)
            reach = base + wavy * math.sin(2.0 * math.atan2(dy, dx))
            if d <= reach:
                img.putpixel((x, y), inside.getpixel((x, y)))
                continue
            ring = int(d - reach)
            if ring < len(rings[1]):
                img.putpixel((x, y), rings[1][ring])
    return img


def line(img, x0, y0, x1, y1, color):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        put(img, round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps), color)


def branch(img, x, y, angle, length, depth, color, light):
    """A branch of coral that splits in two near its end."""
    x1 = x + math.cos(angle) * length
    y1 = y + math.sin(angle) * length
    line(img, round(x), round(y), round(x1), round(y1), color)
    if depth > 1:
        line(img, round(x) + 1, round(y), round(x1) + 1, round(y1), color)
    if depth == 0:
        put(img, round(x1), round(y1), light)
        return
    for turn in (-0.55, 0.5):
        branch(img, x1, y1, angle + turn, length * 0.68, depth - 1, color, light)


def coral_tile(water):
    img = water.copy()
    # A rock, a round brain coral and two branching corals on the sea floor.
    ellipse(img, 23, 25, 6, 3, ROCK)
    ellipse(img, 22, 24, 4, 1, ROCK_LIGHT)
    ellipse(img, 25, 11, 4, 3, CORAL_ORANGE)
    for x, y in ((23, 10), (24, 11), (26, 11), (27, 10), (25, 12), (23, 12)):
        put(img, x, y, CORAL_ORANGE_LIGHT)
    branch(img, 9, 28, -math.pi / 2, 8, 3, CORAL_PINK, CORAL_PINK_LIGHT)
    branch(img, 17, 22, -math.pi / 2 + 0.2, 5, 2, CORAL_ORANGE, CORAL_ORANGE_LIGHT)
    # Dark outlines round the coral, only where it meets water.
    src = img.copy()
    coral = (CORAL_PINK, CORAL_ORANGE, CORAL_PINK_LIGHT, CORAL_ORANGE_LIGHT)
    for y in range(T):
        for x in range(T):
            if src.getpixel((x, y)) in coral:
                continue
            near = [(x + 1, y), (x, y + 1), (x - 1, y + 1)]
            if any(0 <= nx < T and 0 <= ny < T and src.getpixel((nx, ny)) in coral
                   for nx, ny in near):
                img.putpixel((x, y), CORAL_DARK)
    for x, y in ((4, 5), (29, 20), (14, 3)):
        put(img, x, y, FOAM_WHITE)
    return img


def shell_tile(sand):
    img = sand.copy()
    # A spiral shell.
    ellipse(img, 9, 10, 4, 3, SHELL)
    for x, y in ((7, 10), (8, 9), (9, 9), (10, 10), (9, 11), (11, 11)):
        put(img, x, y, SHELL_DARK)
    put(img, 13, 10, SHELL_DARK)
    # A starfish: five arms round a middle.
    sx, sy = 21, 20
    for i in range(5):
        a = math.radians(-90 + i * 72)
        for r in range(1, 6):
            put(img, round(sx + math.cos(a) * r), round(sy + math.sin(a) * r), STAR)
        put(img, round(sx + math.cos(a) * 5), round(sy + math.sin(a) * 5), STAR_DARK)
    put(img, sx, sy, STAR_LIGHT)
    put(img, sx - 1, sy - 1, STAR_LIGHT)
    for x, y in ((5, 25), (6, 26), (27, 6), (15, 28)):
        put(img, x, y, PEBBLE)
    return img


def add_isle_tiles():
    path = ROOT + "assets/tilesets/overworld/overworld_top.png"
    sheet = Image.open(path).convert("RGBA")
    keep = 11
    kept = sheet.crop((0, 0, sheet.width, keep * T))
    water, sand, deep = cell(kept, 4, 7), cell(kept, 6, 6), cell(kept, 4, 9)
    corners = ((0, 0), (1, 0), (0, 1), (1, 1))
    beach = [SAND_MID, SAND_EDGE, FOAM_WHITE, FOAM, LIGHT_WATER]
    shallow = [DEEP_RIM, DEEP_EDGE, DEEP_EDGE]
    row = [corner_tile(water, sand, c, (5.0, beach), 2.5) for c in corners]
    row += [corner_tile(deep, water, c, (10.0, shallow), 1.0) for c in corners]
    row += [coral_tile(water), shell_tile(sand)]
    out = Image.new("RGBA", (sheet.width, (keep + 1) * T), CLEAR)
    out.paste(kept, (0, 0))
    for i, tile in enumerate(row):
        out.paste(tile, (i * T, keep * T))
    out.save(path)


def main():
    tower = Image.new("RGBA", (224, 240), CLEAR)
    tower.paste(draw_lighthouse(False), (0, 0))
    tower.paste(draw_lighthouse(True), (112, 0))
    tower.save(ROOT + "assets/sprites/objects/lighthouse.png")
    draw_palm().save(ROOT + "assets/sprites/objects/palm_tree.png")
    lamp = Image.new("RGBA", (192, 56), CLEAR)
    for i in range(4):
        lamp.paste(draw_lamp(i), (i * 48, 0))
    lamp.save(ROOT + "assets/sprites/objects/lighthouse_lamp.png")
    add_isle_tiles()
    print("Wrote lighthouse.png, palm_tree.png, lighthouse_lamp.png and row 11 of "
          "overworld_top.png")


if __name__ == "__main__":
    main()
