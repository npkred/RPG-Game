"""Draws the Burrower Queen, the mini-boss of the hollow north of the woods.

Run from the project folder:  python3 raw_assets/sprites/make_queen_art.py
Needs Pillow. Uses the colours and helpers of make_woods_art.py (next to this
file). Writes into assets/ (overwriting the old picture):

  assets/sprites/bosses/burrower_queen.png   4 frames of 96 x 104 side by side:
                                             a big dirt mound (buried), the
                                             head breaking out, up, and up with
                                             the mouth open (spitting, calling)

The bottom middle of every frame is where she stands on the ground.
"""

import random

from PIL import Image

from make_woods_art import (
    BELLY, DIRT, DIRT_DARK, DIRT_LIGHT, FANG, GLOW, GLOW_DARK, ROOT, WORM, WORM_DARK,
    WORM_LIGHT, outline, put,
)

W, H = 96, 104
CREST = (120, 236, 255, 255)
CREST_DARK = (50, 140, 190, 255)
CREST_LIGHT = (220, 255, 255, 255)
CLAW = (60, 30, 80, 255)


def line(img, x0, y0, x1, y1, color, width=1):
    """A straight line, width pixels thick."""
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        x = round(x0 + (x1 - x0) * i / steps)
        y = round(y0 + (y1 - y0) * i / steps)
        for k in range(width):
            put(img, x, y + k, color)


def mound(img, cx, base, rx, ry, rng):
    """A heap of dirt, lit from above, with clods scattered over it."""
    for y in range(base - ry - 1, base + 2):
        for x in range(cx - rx - 1, cx + rx + 2):
            dx, dy = (x - cx) / rx, (y - base) / ry
            if dx * dx + dy * dy > 1.0:
                continue
            color = DIRT_LIGHT if dy < -0.55 else DIRT if dy < 0.2 else DIRT_DARK
            if rng.random() < 0.1:
                color = DIRT_DARK if rng.random() < 0.6 else DIRT_LIGHT
            put(img, x, y, color)


def crest(img, cx, top, rise):
    """Five crystal spikes along the top of the head: the queen's crown."""
    for offset, height in [(-16, rise - 8), (-8, rise - 2), (0, rise + 4), (8, rise - 2),
                           (16, rise - 8)]:
        x0 = cx + offset
        for i in range(height):
            half = max(0, 3 - (i * 4) // max(1, height))
            for x in range(x0 - half, x0 + half + 1):
                color = CREST_LIGHT if x < x0 else CREST if x == x0 else CREST_DARK
                put(img, x, top - i, color)


def queen(img, cx, base, height, mouth_open, rng):
    """Her body standing out of the ground, with the head at the top."""
    head_cy = base - height + 18
    # Body segments: thick at the ground, a ring of darker hide every 9 px.
    for i in range(height - 16):
        y = base - i
        half = 18 - (i * 6) // max(1, height)
        for x in range(cx - half, cx + half + 1):
            rel = (x - (cx - half)) / max(1, 2 * half)
            color = WORM_LIGHT if rel < 0.22 else WORM if rel < 0.7 else WORM_DARK
            if i % 9 in (0, 1):
                color = WORM_DARK
            put(img, x, y, color)
        if i % 9 not in (0, 1):
            for x in range(cx - 4, cx + 4):
                put(img, x, y, BELLY)
        # Glowing spots down her sides.
        if i % 9 == 5:
            put(img, cx - half + 3, y, GLOW_DARK)
            put(img, cx + half - 3, y, GLOW_DARK)
    # Two pairs of clawed legs on the body.
    for y in (base - 22, base - 40):
        if y < head_cy + 14:
            continue
        half = 18 - ((base - y) * 5) // max(1, height)
        for side in (-1, 1):
            line(img, cx + side * (half - 2), y, cx + side * (half + 9), y - 5, CLAW, 2)
            line(img, cx + side * (half + 9), y - 5, cx + side * (half + 12), y + 3, CLAW, 2)
            put(img, cx + side * (half + 12), y + 4, FANG)
            put(img, cx + side * (half + 12), y + 5, FANG)
    # The head: a broad, rounded shell.
    rx, ry = 24.0, 17.0
    for y in range(int(head_cy - ry), int(head_cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            dx, dy = (x - cx) / rx, (y - head_cy) / ry
            if dx * dx + dy * dy <= 1.0:
                lit = -dx * 0.6 - dy * 0.8
                put(img, x, y, WORM_LIGHT if lit > 0.45 else WORM if lit > -0.35 else WORM_DARK)
    for y in range(int(head_cy - ry) + 1, int(head_cy - ry) + 7):
        put(img, cx, y, WORM_DARK)
        put(img, cx - 1, y, WORM_DARK)
    crest(img, cx, int(head_cy - ry) + 2, 12)
    # Five glowing eyes in an arc.
    for x, y in [(cx - 15, head_cy - 3), (cx - 8, head_cy - 7), (cx - 1, head_cy - 9),
                 (cx + 6, head_cy - 7), (cx + 13, head_cy - 3)]:
        for dx in range(3):
            for dy in range(3):
                put(img, x + dx, y + dy, GLOW if dy < 2 else GLOW_DARK)
        put(img, x, y, (230, 255, 230, 255))
    # The mouth with its big curved mandibles.
    mouth_y = head_cy + 4
    if mouth_open:
        for y in range(mouth_y, mouth_y + 12):
            half = 9 - abs(y - mouth_y - 5)
            for x in range(cx - half, cx + half):
                inner = abs(x - cx + 0.5) < half - 3 and y < mouth_y + 9
                put(img, x, y, GLOW if inner else GLOW_DARK)
    else:
        for x in range(cx - 7, cx + 7):
            put(img, x, mouth_y + 3, WORM_DARK)
    spread = 6 if mouth_open else 0
    for side in (-1, 1):
        x0 = cx + side * 15 - (1 if side > 0 else 0)
        tip = cx + side * (6 + spread) - (1 if side > 0 else 0)
        for j in range(15):
            t = j / 14.0
            x = round(x0 + (tip - x0) * t * t)
            y = mouth_y - 3 + j
            put(img, x, y, FANG)
            put(img, x + side, y, FANG if j < 11 else (190, 180, 160, 255))
            if j < 8:
                put(img, x + 2 * side, y, (190, 180, 160, 255))
    # Scratches on the shell.
    for _ in range(14):
        x = rng.randint(cx - 18, cx + 18)
        y = rng.randint(int(head_cy - 12), int(head_cy + 12))
        if img.getpixel((x, y)) == WORM:
            put(img, x, y, WORM_DARK)


def draw_queen(frame):
    rng = random.Random(70 + frame)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cx, base = W // 2, H - 4
    if frame == 0:
        # Buried: a big heap of dirt with cracks and two crystal tips showing.
        mound(img, cx, base, 30, 14, rng)
        for x, y in [(cx - 2, base - 13), (cx - 1, base - 14), (cx, base - 15),
                     (cx + 6, base - 12), (cx + 7, base - 13)]:
            put(img, x, y, CREST)
            put(img, x, y + 1, CREST_DARK)
        for x, y in [(cx - 14, base - 6), (cx - 13, base - 7), (cx - 12, base - 7),
                     (cx + 12, base - 8), (cx + 13, base - 8), (cx + 14, base - 7)]:
            put(img, x, y, DIRT_DARK)
    elif frame == 1:
        queen(img, cx, base - 3, 46, False, rng)
        mound(img, cx, base, 34, 9, rng)
    else:
        queen(img, cx, base - 3, 88, frame == 3, rng)
        mound(img, cx, base, 32, 7, rng)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 4, H), (0, 0, 0, 0))
    for frame in range(4):
        sheet.paste(draw_queen(frame), (frame * W, 0))
    sheet.save(ROOT + "assets/sprites/bosses/burrower_queen.png")
    print("Wrote burrower_queen.png")


if __name__ == "__main__":
    main()
