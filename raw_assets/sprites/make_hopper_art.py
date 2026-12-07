"""Draws the alien hopper.

Run from the project folder:  python3 raw_assets/sprites/make_hopper_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/enemies/alien_hopper.png  3 frames of 40 x 32 side by side:
                                           sitting, crouched (about to leap),
                                           leaping (legs stretched out)

A squat purple alien with big folded back legs, a pale belly, dark spots on
its back and two eyes on stalks that glow yellow. It faces left; the game
mirrors it to face right. Its feet are at the bottom middle of each frame.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 40, 32
OUTLINE = (20, 12, 28, 255)
SKIN_DARK = (92, 40, 120, 255)
SKIN = (146, 70, 176, 255)
SKIN_LIGHT = (196, 120, 220, 255)
SPOT = (70, 28, 96, 255)
BELLY = (232, 196, 220, 255)
BELLY_DARK = (196, 150, 186, 255)
EYE = (250, 240, 110, 255)
EYE_DARK = (200, 160, 40, 255)
PUPIL = (24, 14, 30, 255)
MOUTH = (60, 20, 50, 255)
CLAW = (240, 230, 210, 255)


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, color)


def ellipse(img, cx, cy, rx, ry, color):
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0:
                put(img, x, y, color)


def outline(img):
    """A dark ring round everything drawn so far."""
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


def eye_stalk(img, base_x, base_y, top_x, top_y):
    """A thin stalk from the head up to a round glowing eye."""
    steps = max(abs(top_x - base_x), abs(top_y - base_y))
    for i in range(steps + 1):
        x = round(base_x + (top_x - base_x) * i / steps)
        y = round(base_y + (top_y - base_y) * i / steps)
        put(img, x, y, SKIN_DARK)
    ellipse(img, top_x, top_y, 2, 2, EYE)
    put(img, top_x + 1, top_y + 1, EYE_DARK)
    put(img, top_x + 2, top_y, EYE_DARK)
    put(img, top_x - 1, top_y, PUPIL)  # looking left, the way it faces
    put(img, top_x - 1, top_y - 1, PUPIL)


def body(img, cx, cy, rx, ry):
    """The round body, lit from the top left, with spots and a pale belly."""
    ellipse(img, cx, cy, rx, ry, SKIN)
    ellipse(img, cx + 1, cy + 1, rx - 1, ry - 1, SKIN)
    for x in range(cx - rx, cx + rx + 1):  # shade along the bottom
        put(img, x, cy + ry, SKIN_DARK)
    ellipse(img, cx - rx // 2, cy + ry // 2, rx // 2, ry // 2, BELLY)  # belly at the front
    put(img, cx - rx // 2 + 1, cy + ry, BELLY_DARK)
    put(img, cx - rx // 2 + 2, cy + ry - 1, BELLY_DARK)
    put(img, cx - rx + 2, cy - ry + 2, SKIN_LIGHT)
    put(img, cx - rx + 3, cy - ry + 1, SKIN_LIGHT)
    put(img, cx - rx + 4, cy - ry + 1, SKIN_LIGHT)
    for dx, dy in ((2, -ry + 2), (5, -ry + 4), (3, -1), (7, 0)):  # spots on the back
        put(img, cx + dx, cy + dy, SPOT)
        put(img, cx + dx + 1, cy + dy, SPOT)
    # A wide mouth at the front.
    for x in range(cx - rx, cx - rx + 5):
        put(img, x, cy + 1, MOUTH)


def folded_leg(img, hip_x, hip_y, foot_y):
    """A big back leg folded under the body: a thick thigh and a long foot."""
    ellipse(img, hip_x, hip_y, 6, 5, SKIN_DARK)  # a dark rim sets it off the body
    ellipse(img, hip_x - 1, hip_y - 1, 5, 4, SKIN)
    put(img, hip_x - 3, hip_y - 3, SKIN_LIGHT)
    put(img, hip_x - 2, hip_y - 4, SKIN_LIGHT)
    put(img, hip_x - 1, hip_y - 4, SKIN_LIGHT)
    rect(img, hip_x - 6, foot_y - 1, hip_x + 4, foot_y, SKIN_DARK)  # the foot
    put(img, hip_x - 7, foot_y, CLAW)
    put(img, hip_x - 5, foot_y + 1 if foot_y + 1 < H - 1 else foot_y, CLAW)


def front_leg(img, x, top, foot_y):
    rect(img, x, top, x + 1, foot_y, SKIN_DARK)
    put(img, x - 1, foot_y, CLAW)
    put(img, x + 2, foot_y, CLAW)


def sitting():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    eye_stalk(img, 14, 14, 11, 6)
    eye_stalk(img, 18, 13, 18, 5)
    body(img, 19, 20, 10, 7)
    folded_leg(img, 25, 23, 30)
    front_leg(img, 12, 25, 30)
    outline(img)
    return img


def crouched():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Squashed low and wide, eyes pulled back: it is about to leap.
    eye_stalk(img, 14, 18, 12, 12)
    eye_stalk(img, 18, 17, 19, 11)
    body(img, 19, 23, 12, 5)
    folded_leg(img, 27, 26, 30)
    front_leg(img, 11, 27, 30)
    outline(img)
    return img


def leaping():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Stretched long, front legs reaching ahead, back legs kicked out behind.
    eye_stalk(img, 12, 12, 8, 5)
    eye_stalk(img, 16, 11, 15, 3)
    body(img, 18, 17, 11, 6)
    ellipse(img, 26, 19, 5, 4, SKIN_DARK)  # the thigh
    ellipse(img, 25, 18, 4, 3, SKIN)
    for i in range(9):  # the back leg, kicked out behind and down
        x, y = 28 + i, 21 + i // 2
        rect(img, x, y, x, y + 2, SKIN)
        put(img, x, y + 3, SKIN_DARK)
    rect(img, 35, 26, 38, 27, SKIN_DARK)  # the long foot
    put(img, 38, 28, CLAW)
    put(img, 36, 28, CLAW)
    for i in range(6):  # a front leg reaching forward
        rect(img, 10 - i, 21 + i // 2, 10 - i, 23 + i // 2, SKIN_DARK)
    put(img, 4, 26, CLAW)
    put(img, 6, 27, CLAW)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
    for i, drawing in enumerate((sitting(), crouched(), leaping())):
        sheet.paste(drawing, (i * W, 0))
    sheet.save(ROOT + "assets/sprites/enemies/alien_hopper.png")
    print("Wrote alien_hopper.png")


if __name__ == "__main__":
    main()
