"""Draws the furniture of Hearth & Home, the furniture shop on Market Row.

Run from the project folder:  python3 raw_assets/sprites/make_furniture_art.py
Needs Pillow. Reads data/world/furniture.json (which says where each piece
goes on the sheet) and writes into assets/ (overwriting the old pictures):

  assets/sprites/objects/furniture.png   every piece of furniture, each in the
                                         region the JSON gives it (a second
                                         frame, for pieces that move, just
                                         right of the first)
  assets/ui/menus/furniture_icons.png    a 24 x 24 picture of each piece, in
                                         the order of the JSON, 16 to a row
  assets/sprites/objects/plan_desk.png   2 frames of 48 x 48: the desk in the
                                         cottage where the hero plans the home
                                         (the candle flickers)

Most pieces are cut out of the interior tiles
(assets/tilesets/interiors/interior_top.png): the planks or the wall behind
them are taken away and their shadow kept, see-through. The others are drawn
here. Every piece stands on the bottom of its picture.
"""

import json
import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
CLEAR = (0, 0, 0, 0)
OUTLINE = (50, 43, 40, 255)
SHADOW = (20, 10, 8, 110)
WOOD = [(88, 52, 48, 255), (113, 65, 59, 255), (154, 93, 63, 255), (187, 117, 71, 255),
        (222, 162, 104, 255)]
CREAM = (254, 243, 192, 255)
RED = [(100, 26, 34, 255), (150, 34, 40, 255), (223, 62, 35, 255), (240, 120, 80, 255)]
GOLD = [(150, 100, 30, 255), (214, 150, 30, 255), (255, 206, 58, 255), (255, 240, 150, 255)]
GREEN = [(36, 82, 59, 255), (26, 122, 62, 255), (20, 160, 46, 255), (110, 210, 90, 255)]
BLUE = [(26, 40, 90, 255), (40, 80, 150, 255), (70, 130, 200, 255), (150, 200, 240, 255)]
PURPLE = [(50, 24, 70, 255), (84, 40, 110, 255), (124, 66, 150, 255), (170, 120, 200, 255)]
BRASS = [(110, 80, 30, 255), (170, 130, 50, 255), (220, 180, 80, 255), (250, 230, 160, 255)]
GREY = [(60, 60, 70, 255), (100, 100, 112, 255), (150, 150, 160, 255), (210, 210, 220, 255)]

# Pieces cut from the interior tiles: id -> (column, row, wide, high) in tiles.
FROM_TILES = {
    "oak_chair": (5, 2, 1, 1), "stool": (7, 3, 1, 1), "red_stool": (3, 6, 1, 1),
    "candle_table": (4, 2, 1, 1), "nightstand": (2, 8, 1, 1), "writing_desk": (0, 10, 1, 1),
    "flower_desk": (1, 10, 1, 1), "feast_table": (2, 10, 1, 1), "dresser": (4, 3, 1, 1),
    "bookcase": (2, 4, 1, 1), "jar_shelf": (3, 7, 1, 1), "mug_cabinet": (4, 6, 1, 1),
    "bottle_rack": (5, 6, 1, 1), "barrel": (6, 2, 1, 1), "crate": (6, 3, 1, 1),
    "apple_crate": (4, 7, 1, 1), "tool_crate": (7, 10, 1, 1), "sacks": (1, 5, 1, 1),
    "pantry_table": (0, 5, 1, 1), "stove": (0, 4, 1, 1), "cauldron": (1, 4, 1, 1),
    "candelabra": (3, 5, 1, 1), "armor_stand": (3, 4, 1, 1), "weapon_rack": (6, 7, 1, 1),
    "fish_case": (7, 7, 1, 1), "fern": (7, 2, 1, 1), "aloe": (6, 10, 1, 1),
    "bench": (2, 9, 2, 1), "doormat": (3, 1, 1, 1), "round_rug": (2, 5, 1, 1),
    "red_rug": (0, 1, 3, 3), "hill_painting": (4, 1, 1, 1), "pot_shelf": (5, 1, 1, 1),
    "wall_clock": (6, 1, 1, 1), "red_banner": (5, 4, 1, 1), "sconce": (6, 4, 1, 1),
    "round_shield": (7, 4, 1, 1), "axe_rack": (4, 4, 1, 1), "fish_plaque": (6, 8, 1, 1),
    "dartboard": (4, 9, 1, 1), "lute": (6, 9, 1, 1), "chalkboard": (4, 10, 1, 1),
    "notice_board": (5, 10, 1, 1), "ship_wheel": (7, 6, 1, 1),
}
# The tiles behind the pieces: the planks, the plain wall and the dark planks.
BACKGROUNDS = [(0, 0), (1, 0), (4, 0), (0, 9), (1, 9)]


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            put(img, x, y, color)


def ellipse(img, cx, cy, rx, ry, color):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                put(img, x, y, color)


def line(img, x0, y0, x1, y1, color):
    steps = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(steps + 1):
        t = i / steps
        put(img, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), color)


def outline(img):
    """A dark line round everything drawn (shadows left out)."""
    src = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if src.getpixel((x, y))[3] == 255:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height:
                    if src.getpixel((nx, ny))[3] == 255:
                        img.putpixel((x, y), OUTLINE)
                        break


def shadow(img, cx, cy, rx, ry):
    """A soft shadow on the floor, under whatever is drawn after it."""
    ellipse(img, cx, cy, rx, ry, SHADOW)


def cut_tile(atlas, col, row, wide, high):
    """A piece of the interior tiles with the planks or wall behind it taken
    away. Pixels that are only the background made darker become shadow."""
    box = (col * 32, row * 32, (col + wide) * 32, (row + high) * 32)
    tile = atlas.crop(box)
    best = None
    for bx, by in BACKGROUNDS:
        back = atlas.crop((bx * 32, by * 32, bx * 32 + 32, by * 32 + 32))
        same = sum(1 for y in range(tile.height) for x in range(tile.width)
                   if tile.getpixel((x, y)) == back.getpixel((x % 32, y % 32)))
        if best is None or same > best[0]:
            best = (same, back)
    back = best[1]
    # What each pixel is: 0 the piece, 1 the background, 2 its shadow.
    kind = {}
    for y in range(tile.height):
        for x in range(tile.width):
            p = tile.getpixel((x, y))
            q = back.getpixel((x % 32, y % 32))
            darker = any(all(abs(p[i] - q[i] * f) < 12 for i in range(3)) for f in (0.62, 0.75))
            kind[(x, y)] = 1 if p == q else (2 if darker else 0)
    # Only background reached from the edge goes: the same colours inside the
    # piece (its own planks) stay.
    seen = set()
    todo = [(x, y) for (x, y), k in kind.items() if k and
            (x in (0, tile.width - 1) or y in (0, tile.height - 1))]
    while todo:
        spot = todo.pop()
        if spot in seen or not kind.get(spot):
            continue
        seen.add(spot)
        x, y = spot
        todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    out = tile.copy()
    for spot in seen:
        out.putpixel(spot, SHADOW if kind[spot] == 2 else CLEAR)
    return out


# The pieces drawn here. Each gets an empty picture of its size and the frame.

def round_table(img, frame):
    shadow(img, 16, 27, 12, 4)
    rect(img, 15, 18, 17, 27, WOOD[1])
    rect(img, 11, 27, 21, 28, WOOD[1])
    ellipse(img, 16, 13, 13, 7, RED[1])
    ellipse(img, 16, 12, 13, 6, CREAM)
    for x in range(4, 29, 3):
        put(img, x, 16 + (1 if (x // 3) % 2 else 0), RED[2])
    ellipse(img, 13, 11, 4, 2, (236, 236, 240, 255))
    ellipse(img, 13, 11, 2, 1, (200, 120, 70, 255))
    rect(img, 20, 8, 22, 11, BLUE[2])
    put(img, 23, 9, BLUE[2])
    put(img, 20, 8, BLUE[3])
    outline(img)


def sunflower(img, frame):
    shadow(img, 16, 37, 8, 3)
    rect(img, 10, 28, 21, 37, (196, 96, 58, 255))
    rect(img, 9, 27, 22, 29, (222, 120, 72, 255))
    rect(img, 11, 33, 20, 33, (160, 76, 46, 255))
    rect(img, 15, 12, 16, 27, GREEN[1])
    ellipse(img, 11, 22, 4, 2, GREEN[2])
    ellipse(img, 21, 19, 4, 2, GREEN[2])
    put(img, 9, 22, GREEN[3])
    put(img, 23, 19, GREEN[3])
    for a in range(12):
        ang = a * math.pi / 6
        ellipse(img, 16 + math.cos(ang) * 6, 9 + math.sin(ang) * 6, 2.4, 2.4, GOLD[2])
    ellipse(img, 16, 9, 4, 4, (110, 64, 30, 255))
    for x, y in ((15, 8), (17, 10), (14, 10), (17, 7)):
        put(img, x, y, (70, 40, 20, 255))
    put(img, 12, 4, GOLD[3])
    outline(img)


def armchair(img, frame):
    shadow(img, 16, 37, 13, 3)
    rect(img, 6, 2, 25, 24, RED[1])
    rect(img, 8, 4, 23, 22, RED[2])
    for y in range(6, 22, 5):
        put(img, 12, y, RED[1])
        put(img, 19, y, RED[1])
    rect(img, 3, 16, 7, 34, RED[1])
    rect(img, 24, 16, 28, 34, RED[1])
    rect(img, 3, 15, 7, 17, RED[3])
    rect(img, 24, 15, 28, 17, RED[3])
    rect(img, 8, 22, 23, 32, RED[2])
    rect(img, 8, 22, 23, 23, RED[3])
    rect(img, 4, 35, 6, 37, WOOD[1])
    rect(img, 25, 35, 27, 37, WOOD[1])
    # A knitted blanket over the right arm.
    rect(img, 20, 14, 29, 27, BLUE[2])
    for y in range(14, 28, 2):
        for x in range(20 + (y // 2) % 2, 30, 2):
            put(img, x, y, BLUE[3])
    for x in range(20, 30, 2):
        put(img, x, 28, CREAM)
    outline(img)


def sofa(img, frame):
    shadow(img, 32, 41, 29, 3)
    rect(img, 6, 4, 57, 26, GREEN[0])
    rect(img, 8, 6, 55, 24, GREEN[1])
    for x in (20, 32, 44):
        rect(img, x, 7, x, 23, GREEN[0])
    rect(img, 2, 16, 9, 37, GREEN[0])
    rect(img, 54, 16, 61, 37, GREEN[0])
    rect(img, 2, 15, 9, 18, GREEN[2])
    rect(img, 54, 15, 61, 18, GREEN[2])
    rect(img, 10, 24, 31, 36, GREEN[1])
    rect(img, 32, 24, 53, 36, GREEN[1])
    rect(img, 10, 24, 53, 25, GREEN[2])
    rect(img, 31, 25, 32, 36, GREEN[0])
    # Two cushions.
    rect(img, 12, 14, 21, 23, GOLD[2])
    rect(img, 13, 15, 20, 16, GOLD[3])
    put(img, 16, 19, GOLD[1])
    rect(img, 42, 14, 51, 23, (200, 90, 150, 255))
    rect(img, 43, 15, 50, 16, (240, 150, 200, 255))
    put(img, 46, 19, (150, 60, 110, 255))
    rect(img, 4, 38, 6, 41, WOOD[1])
    rect(img, 57, 38, 59, 41, WOOD[1])
    outline(img)


def floor_lamp(img, frame):
    glow = (255, 220, 120, 60 if frame == 0 else 90)
    ellipse(img, 16, 10, 15, 11, glow)
    ellipse(img, 16, 10, 11, 8, (255, 230, 150, 70 if frame == 0 else 110))
    shadow(img, 16, 53, 8, 3)
    rect(img, 15, 16, 16, 50, BRASS[1])
    rect(img, 15, 16, 15, 50, BRASS[2])
    ellipse(img, 16, 52, 7, 2, BRASS[1])
    rect(img, 10, 50, 22, 51, BRASS[0])
    # The shade: wider at the bottom, warm when lit.
    for y in range(3, 17):
        half = 5 + (y - 3) * 5 // 13
        rect(img, 16 - half, y, 15 + half, y, (250, 200, 110, 255) if frame else (240, 186, 96, 255))
    rect(img, 6, 16, 25, 17, (196, 120, 60, 255))
    rect(img, 11, 4, 12, 15, (255, 236, 170, 255))
    outline(img)


def star_globe(img, frame):
    shadow(img, 16, 41, 9, 3)
    rect(img, 15, 27, 16, 38, WOOD[2])
    rect(img, 9, 38, 22, 40, WOOD[1])
    rect(img, 10, 38, 21, 38, WOOD[3])
    ellipse(img, 16, 15, 11, 11, BLUE[0])
    ellipse(img, 14, 13, 8, 8, (34, 54, 120, 255))
    ellipse(img, 13, 11, 3, 3, (60, 90, 170, 255))
    stars = [(10, 12), (19, 9), (21, 18), (13, 20), (17, 14), (8, 17), (23, 13), (16, 6)]
    for i, (x, y) in enumerate(stars):
        bright = (i + frame) % 3 == 0
        put(img, x, y, GOLD[3] if bright else (200, 210, 255, 255))
        if bright:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                put(img, x + dx, y + dy, GOLD[2])
    # The brass ring round the globe.
    for a in range(0, 360, 4):
        ang = math.radians(a)
        put(img, 16 + math.cos(ang) * 13, 15 + math.sin(ang) * 3.5 - math.cos(ang) * 6, BRASS[2])
    rect(img, 15, 2, 16, 3, BRASS[2])
    outline(img)


def grandfather_clock(img, frame):
    shadow(img, 16, 62, 11, 3)
    rect(img, 7, 6, 24, 61, WOOD[1])
    rect(img, 9, 8, 22, 59, WOOD[2])
    rect(img, 5, 3, 26, 7, WOOD[0])
    rect(img, 8, 0, 23, 3, WOOD[1])
    rect(img, 13, -1, 18, 1, GOLD[2])
    rect(img, 5, 55, 26, 61, WOOD[0])
    rect(img, 6, 56, 25, 56, WOOD[3])
    # The face.
    ellipse(img, 16, 15, 6, 6, BRASS[1])
    ellipse(img, 16, 15, 5, 5, CREAM)
    for a in range(0, 360, 30):
        ang = math.radians(a)
        put(img, 16 + math.cos(ang) * 4, 15 + math.sin(ang) * 4, OUTLINE)
    line(img, 16, 15, 16, 11, OUTLINE)
    line(img, 16, 15, 19, 15, OUTLINE)
    # The glass door and the pendulum.
    rect(img, 11, 24, 20, 51, (60, 40, 40, 255))
    rect(img, 12, 25, 19, 50, (96, 70, 66, 255))
    swing = -3 if frame == 0 else 3
    line(img, 16, 25, 16 + swing, 44, BRASS[2])
    ellipse(img, 16 + swing, 46, 3, 3, GOLD[2])
    put(img, 15 + swing, 45, GOLD[3])
    rect(img, 12, 25, 12, 34, (140, 120, 120, 255))
    outline(img)


def fish_tank(img, frame):
    shadow(img, 32, 46, 30, 3)
    # The stand.
    rect(img, 3, 32, 60, 45, WOOD[1])
    rect(img, 5, 34, 58, 43, WOOD[2])
    rect(img, 30, 34, 33, 43, WOOD[1])
    rect(img, 14, 38, 18, 39, BRASS[2])
    rect(img, 45, 38, 49, 39, BRASS[2])
    # The glass and the water.
    rect(img, 4, 6, 59, 31, (160, 210, 230, 255))
    for y in range(9, 31):
        t = (y - 9) / 22
        color = (int(70 - 30 * t), int(150 - 50 * t), int(210 - 60 * t), 255)
        rect(img, 6, y, 57, y, color)
    rect(img, 6, 8, 57, 8, (200, 240, 250, 255))
    rect(img, 6, 27, 57, 30, (220, 190, 130, 255))
    for x in range(7, 57, 4):
        put(img, x, 27, (240, 220, 170, 255))
    for x, h in ((10, 9), (14, 6), (47, 10), (51, 7), (24, 5)):
        for i in range(h):
            put(img, x + (1 if (i + frame) % 4 < 2 else 0), 26 - i, GREEN[2])
    ellipse(img, 38, 26, 4, 2, GREY[2])
    fish = [(20, 15, GOLD[2]), (40, 19, RED[2]), (30, 12, (250, 150, 60, 255))]
    for i, (x, y, color) in enumerate(fish):
        step = 5 if frame else 0
        face = 1 if i % 2 == 0 else -1
        fx = x + step * face
        ellipse(img, fx, y, 3, 2, color)
        put(img, fx - 4 * face, y - 1, color)
        put(img, fx - 4 * face, y + 1, color)
        put(img, fx + 2 * face, y - 1, OUTLINE)
    for i, y in enumerate((23, 17, 11)):
        put(img, 44 + (i + frame) % 2, y - frame * 2, (220, 245, 255, 255))
    rect(img, 4, 5, 59, 6, WOOD[2])
    rect(img, 4, 31, 59, 31, WOOD[1])
    rect(img, 7, 10, 8, 20, (220, 250, 255, 255))
    outline(img)


def star_rug(img, frame):
    rect(img, 2, 2, 61, 61, PURPLE[1])
    rect(img, 4, 4, 59, 59, GOLD[1])
    rect(img, 6, 6, 57, 57, PURPLE[1])
    rect(img, 8, 8, 55, 55, PURPLE[2])
    for i in range(10, 54, 6):
        for x, y in ((i, 7), (i, 56), (7, i), (56, i)):
            put(img, x, y, GOLD[2])
    points = []
    for k in range(10):
        ang = -math.pi / 2 + k * math.pi / 5
        r = 20 if k % 2 == 0 else 8
        points.append((32 + math.cos(ang) * r, 32 + math.sin(ang) * r))
    for y in range(8, 56):
        for x in range(8, 56):
            if inside(points, x + 0.5, y + 0.5):
                put(img, x, y, GOLD[2])
    for y in range(8, 56):
        for x in range(8, 56):
            if inside(points, x + 0.5, y + 0.5) and not inside(points, x - 0.5, y - 0.5):
                put(img, x, y, GOLD[3])
    for x in range(3, 61, 2):
        put(img, x, 0, CREAM)
        put(img, x, 1, CREAM)
        put(img, x, 62, CREAM)
        put(img, x, 63, CREAM)


def inside(points, x, y):
    """True if (x, y) is inside the polygon."""
    hit = False
    j = len(points) - 1
    for i, (xi, yi) in enumerate(points):
        xj, yj = points[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def blue_rug(img, frame):
    rect(img, 2, 2, 93, 61, BLUE[0])
    rect(img, 4, 4, 91, 59, BLUE[1])
    rect(img, 9, 9, 86, 54, BLUE[2])
    rect(img, 11, 11, 84, 52, BLUE[1])
    for x in range(4, 92):
        wave = int(round(math.sin(x * 0.55) * 1.5))
        put(img, x, 6 + wave, BLUE[3])
        put(img, x, 57 + wave, BLUE[3])
    for y in range(8, 56):
        wave = int(round(math.sin(y * 0.55) * 1.5))
        put(img, 6 + wave, y, BLUE[3])
        put(img, 89 + wave, y, BLUE[3])
    # Little fish swimming round the middle.
    for i, (x, y) in enumerate(((26, 22), (48, 32), (70, 22), (36, 42), (60, 42))):
        face = 1 if i % 2 == 0 else -1
        ellipse(img, x, y, 4, 2, CREAM)
        put(img, x - 5 * face, y - 1, CREAM)
        put(img, x - 5 * face, y + 1, CREAM)
        put(img, x + 2 * face, y, BLUE[0])
    for y in range(3, 61, 2):
        put(img, 0, y, CREAM)
        put(img, 1, y, CREAM)
        put(img, 94, y, CREAM)
        put(img, 95, y, CREAM)


def frame_picture(img, wood, inner):
    rect(img, 4, 5, 27, 26, wood[0])
    rect(img, 5, 6, 26, 25, wood[1])
    rect(img, 5, 6, 26, 6, wood[2])
    rect(img, 7, 8, 24, 23, inner)
    rect(img, 9, 27, 22, 28, (60, 30, 24, 90))


def sea_painting(img, frame):
    frame_picture(img, GOLD, BLUE[2])
    rect(img, 7, 8, 24, 14, (150, 200, 240, 255))
    rect(img, 7, 15, 24, 23, BLUE[1])
    for x in range(7, 25, 3):
        put(img, x, 18, BLUE[3])
        put(img, x + 1, 21, BLUE[3])
    ellipse(img, 19, 16, 4, 2, (120, 110, 90, 255))
    rect(img, 18, 9, 20, 15, CREAM)
    rect(img, 18, 11, 20, 11, RED[2])
    rect(img, 18, 8, 20, 8, GOLD[2])
    put(img, 9, 10, (255, 255, 255, 255))
    put(img, 10, 10, (255, 255, 255, 255))
    outline(img)


def star_painting(img, frame):
    frame_picture(img, WOOD, PURPLE[0])
    rect(img, 7, 18, 24, 23, PURPLE[1])
    for x in range(7, 25):
        put(img, x, 19 + (x // 4) % 2, (40, 60, 50, 255))
    rect(img, 7, 21, 24, 23, (30, 50, 40, 255))
    for x, y in ((9, 10), (14, 9), (22, 12), (12, 14), (19, 16), (23, 9)):
        put(img, x, y, (230, 230, 255, 255))
    line(img, 10, 13, 18, 9, GOLD[1])
    put(img, 19, 9, GOLD[3])
    put(img, 18, 8, GOLD[2])
    put(img, 20, 9, GOLD[2])
    put(img, 19, 10, GOLD[2])
    outline(img)


DRAWN = {
    "round_table": round_table, "sunflower": sunflower, "armchair": armchair, "sofa": sofa,
    "floor_lamp": floor_lamp, "star_globe": star_globe, "grandfather_clock": grandfather_clock,
    "fish_tank": fish_tank, "star_rug": star_rug, "blue_rug": blue_rug,
    "sea_painting": sea_painting, "star_painting": star_painting,
}


def plan_desk(frame):
    """The planning desk in the cottage: a slanted drawing board with the plan
    of the house pinned on it, a pencil pot and a candle."""
    img = Image.new("RGBA", (48, 48), CLEAR)
    shadow(img, 24, 45, 20, 3)
    rect(img, 6, 30, 9, 45, WOOD[1])
    rect(img, 38, 30, 41, 45, WOOD[1])
    rect(img, 4, 26, 43, 31, WOOD[2])
    rect(img, 4, 26, 43, 26, WOOD[3])
    # The drawing board, leaning back.
    rect(img, 6, 6, 41, 26, WOOD[1])
    rect(img, 8, 8, 39, 24, (60, 110, 180, 255))
    for x in range(9, 39, 5):
        rect(img, x, 9, x, 23, (80, 130, 200, 255))
    for y in range(10, 24, 5):
        rect(img, 9, y, 38, y, (80, 130, 200, 255))
    # The plan of a little house, in white chalk.
    white = (236, 244, 255, 255)
    line(img, 14, 16, 22, 10, white)
    line(img, 22, 10, 30, 16, white)
    rect(img, 15, 16, 29, 16, white)
    rect(img, 15, 16, 15, 22, white)
    rect(img, 29, 16, 29, 22, white)
    rect(img, 15, 22, 29, 22, white)
    rect(img, 20, 18, 22, 22, white)
    rect(img, 25, 18, 27, 19, white)
    for x, y in ((9, 8), (38, 8), (9, 24), (38, 24)):
        put(img, x, y, RED[2])
    # A pot of pencils and a candle.
    rect(img, 33, 20, 37, 26, (196, 96, 58, 255))
    line(img, 34, 19, 33, 15, GOLD[2])
    line(img, 36, 19, 37, 14, RED[2])
    rect(img, 9, 20, 11, 25, CREAM)
    flame = [(10, 18), (10, 17), (10, 16)] if frame == 0 else [(10, 18), (11, 17), (11, 16)]
    for x, y in flame:
        put(img, x, y, GOLD[2])
    put(img, flame[0][0], flame[0][1], (255, 250, 200, 255))
    ellipse(img, 10, 17, 5, 4, (255, 220, 120, 40 if frame == 0 else 70))
    outline(img)
    return img


def icon_of(piece, picture):
    """A 24 x 24 picture of a piece: the piece without the empty space round
    it, made smaller to fit if it is bigger, in the middle of the square."""
    solid = picture.getchannel("A").point(lambda a: 255 if a == 255 else 0)
    picture = picture.crop(solid.getbbox() or (0, 0, picture.width, picture.height))
    w, h = picture.size
    small = picture
    if max(w, h) > 24:
        f = 24 / max(w, h)
        small = picture.resize((max(1, round(w * f)), max(1, round(h * f))), Image.BOX)
    out = Image.new("RGBA", (24, 24), CLEAR)
    out.alpha_composite(small, ((24 - small.width) // 2, (24 - small.height) // 2))
    return out


def main():
    data = json.loads((ROOT / "data/world/furniture.json").read_text())
    atlas = Image.open(ROOT / "assets/tilesets/interiors/interior_top.png").convert("RGBA")
    width, height = data["sheet_size"]
    sheet = Image.new("RGBA", (width, height), CLEAR)
    pieces = data["pieces"]
    icons = Image.new("RGBA", (16 * 24, math.ceil(len(pieces) / 16) * 24), CLEAR)
    for index, piece in enumerate(pieces):
        x, y, w, h = piece["region"]
        frames = []
        for frame in range(piece.get("frames", 1)):
            if piece["id"] in FROM_TILES:
                picture = cut_tile(atlas, *FROM_TILES[piece["id"]])
            elif piece["id"] in DRAWN:
                picture = Image.new("RGBA", (w, h), CLEAR)
                DRAWN[piece["id"]](picture, frame)
            else:
                raise SystemExit(f"no picture for {piece['id']}")
            if picture.size != (w, h):
                raise SystemExit(f"{piece['id']}: picture {picture.size}, region {w} x {h}")
            sheet.alpha_composite(picture, (x + frame * w, y))
            frames.append(picture)
        icons.alpha_composite(icon_of(piece, frames[0]), ((index % 16) * 24, (index // 16) * 24))
    sheet.save(ROOT / "assets/sprites/objects/furniture.png")
    icons.save(ROOT / "assets/ui/menus/furniture_icons.png")
    desk = Image.new("RGBA", (96, 48), CLEAR)
    desk.alpha_composite(plan_desk(0), (0, 0))
    desk.alpha_composite(plan_desk(1), (48, 0))
    desk.save(ROOT / "assets/sprites/objects/plan_desk.png")
    print(f"{len(pieces)} pieces, sheet {width} x {height}")


if __name__ == "__main__":
    main()
