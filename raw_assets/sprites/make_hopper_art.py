"""Draws the alien hopper.

Run from the project folder:  python3 raw_assets/sprites/make_hopper_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/enemies/alien_hopper.png  3 frames of 40 x 32 side by side:
                                           sitting, crouched (about to leap),
                                           leaping (legs stretched out)
  assets/sprites/bosses/great_hopper.png   6 frames of 96 x 72: the same three
                                           poses, then the same three angry
                                           (red eyes, once it is badly hurt)
  assets/sprites/weapons/ground_wave.png   24 x 16, the shockwave the Great
                                           Hopper sends along the floor

A squat purple alien with big folded back legs, a pale belly, dark spots on
its back and two eyes on stalks that glow yellow. The Great Hopper is a huge
red one with a crest of orange spikes and fangs. Both face left; the game
mirrors them to face right. Their feet are at the bottom middle of each
frame.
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
EYE_RED = (255, 90, 60, 255)
WAVE_DARK = (150, 70, 190, 255)
WAVE = (210, 140, 240, 255)
WAVE_LIGHT = (250, 220, 255, 255)
GW, GH = 96, 72
G_SKIN_DARK = (110, 30, 52, 255)
G_SKIN = (170, 52, 72, 255)
G_SKIN_LIGHT = (222, 104, 110, 255)
G_SPOT = (84, 20, 44, 255)
G_BELLY = (244, 204, 168, 255)
G_BELLY_DARK = (208, 160, 128, 255)
G_CREST = (250, 170, 60, 255)
G_CREST_DARK = (196, 110, 30, 255)
MOUTH = (60, 16, 30, 255)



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


def line(img, x0, y0, x1, y1, color, width=1):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        x = round(x0 + (x1 - x0) * i / steps)
        y = round(y0 + (y1 - y0) * i / steps)
        rect(img, x - width // 2, y - width // 2, x + (width - 1) // 2, y + (width - 1) // 2, color)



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


def great_eye(img, base, top, angry):
    line(img, base[0], base[1], top[0], top[1], G_SKIN_DARK, 2)
    ellipse(img, top[0], top[1], 4, 4, EYE_RED if angry else EYE)
    ellipse(img, top[0] + 1, top[1] + 1, 2, 2, EYE_DARK)
    ellipse(img, top[0] + 1, top[1] + 1, 1, 1, EYE_RED if angry else EYE)
    rect(img, top[0] - 2, top[1] - 1, top[0] - 1, top[1] + 1, PUPIL)
    put(img, top[0] + 1, top[1] - 2, (255, 255, 255, 255))


def great_body(img, cx, cy, rx, ry):
    ellipse(img, cx, cy, rx, ry, G_SKIN_DARK)
    ellipse(img, cx - 1, cy - 1, rx - 1, ry - 1, G_SKIN)
    ellipse(img, cx - rx // 3, cy - ry // 2, rx // 3, ry // 4, G_SKIN_LIGHT)  # shine
    ellipse(img, cx - rx // 3, cy - ry // 2 - 1, rx // 4, ry // 6, G_SKIN)
    ellipse(img, cx - rx // 2, cy + ry // 3, rx // 2, ry // 2, G_BELLY)       # belly
    ellipse(img, cx - rx // 2 + 2, cy + ry // 3 + 2, rx // 2 - 3, ry // 2 - 3, G_BELLY)
    for i in range(rx // 2 - 2):
        put(img, cx - rx // 2 - i + 3, cy + ry // 3 + ry // 2 - 1, G_BELLY_DARK)
    for dx, dy, r in ((6, -ry + 6, 2), (14, -ry + 9, 3), (4, -4, 2), (18, -2, 2), (10, 3, 1)):
        ellipse(img, cx + dx, cy + dy, r, max(r - 1, 1), G_SPOT)
    # The crest: a row of orange spikes along the back.
    for i, (dx, h) in enumerate(((-6, 6), (2, 8), (10, 8), (17, 6), (22, 4))):
        bx = cx + dx
        by = cy - ry + 1 + abs(dx) // 6
        for k in range(h):
            half = (h - k) // 2
            rect(img, bx - half, by - k, bx + half, by - k, G_CREST if k < h - 1 else G_CREST)
        rect(img, bx - h // 2, by, bx - h // 2, by, G_CREST_DARK)
    # The wide mouth with two fangs.
    line(img, cx - rx + 1, cy + 3, cx - rx + 13, cy + 4, MOUTH, 2)
    put(img, cx - rx + 5, cy + 5, CLAW)
    put(img, cx - rx + 5, cy + 6, CLAW)
    put(img, cx - rx + 10, cy + 6, CLAW)
    put(img, cx - rx + 10, cy + 7, CLAW)


def great_folded_leg(img, hx, hy, foot_y):
    ellipse(img, hx, hy, 13, 11, G_SKIN_DARK)
    ellipse(img, hx - 1, hy - 1, 12, 10, G_SKIN)
    ellipse(img, hx - 4, hy - 5, 5, 3, G_SKIN_LIGHT)
    rect(img, hx - 15, foot_y - 3, hx + 8, foot_y, G_SKIN_DARK)
    rect(img, hx - 15, foot_y - 3, hx + 8, foot_y - 3, G_SKIN)
    for x in (hx - 17, hx - 12, hx - 7):
        rect(img, x, foot_y - 1, x + 1, foot_y, CLAW)


def great_front_leg(img, x, top, foot_y):
    rect(img, x, top, x + 3, foot_y, G_SKIN_DARK)
    rect(img, x, top, x, foot_y - 2, G_SKIN)
    for cx in (x - 2, x + 2, x + 5):
        rect(img, cx, foot_y, cx + 1, foot_y, CLAW)


def great_frame(pose, angry=False):
    img = Image.new("RGBA", (GW, GH), (0, 0, 0, 0))
    floor = GH - 2
    if pose == "sit":
        great_eye(img, (34, 30), (28, 12), angry)
        great_eye(img, (44, 28), (44, 9), angry)
        great_body(img, 48, 44, 26, 18)
        great_folded_leg(img, 62, 52, floor)
        great_front_leg(img, 28, 56, floor)
    elif pose == "crouch":
        great_eye(img, (34, 40), (30, 26), angry)
        great_eye(img, (44, 38), (46, 23), angry)
        great_body(img, 48, 52, 30, 13)
        great_folded_leg(img, 66, 58, floor)
        great_front_leg(img, 25, 62, floor)
    elif pose == "leap":
        great_eye(img, (28, 26), (20, 10), angry)
        great_eye(img, (38, 24), (36, 6), angry)
        great_body(img, 44, 38, 28, 15)
        ellipse(img, 64, 44, 11, 9, G_SKIN_DARK)  # the thigh
        ellipse(img, 63, 43, 10, 8, G_SKIN)
        for i in range(22):  # the back leg, kicked out behind
            x, y = 70 + i, 48 + i // 2
            rect(img, x, y, x, y + 5, G_SKIN)
            rect(img, x, y + 6, x, y + 6, G_SKIN_DARK)
        rect(img, 86, 60, 94, 62, G_SKIN_DARK)
        for x in (88, 92):
            put(img, x, 63, CLAW)
        for i in range(12):  # a front leg reaching forward
            rect(img, 22 - i, 48 + i // 2, 22 - i, 52 + i // 2, G_SKIN_DARK)
        for x in (8, 11):
            rect(img, x, 58, x + 1, 59, CLAW)
    outline(img)
    return img



def ground_wave():
    """A low burst of purple energy that slides along the floor."""
    img = Image.new("RGBA", (24, 16), (0, 0, 0, 0))
    for x in range(2, 22):
        height = round(9 * (1.0 - abs(x - 11.5) / 10.5) ** 0.6) + 2
        rect(img, x, 15 - height, x, 14, WAVE_DARK)
        rect(img, x, 15 - height + 1, x, 13, WAVE)
        if height > 5:
            rect(img, x, 15 - height + 2, x, 15 - height + 3, WAVE_LIGHT)
    for x, y in ((4, 6), (19, 5), (11, 1), (8, 3), (15, 2)):
        put(img, x, y, WAVE_LIGHT)  # sparks flying off
    rect(img, 1, 15, 22, 15, WAVE_DARK)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
    for i, drawing in enumerate((sitting(), crouched(), leaping())):
        sheet.paste(drawing, (i * W, 0))
    sheet.save(ROOT + "assets/sprites/enemies/alien_hopper.png")
    great = Image.new("RGBA", (GW * 6, GH), (0, 0, 0, 0))
    for i, angry in enumerate((False, True)):
        for j, pose in enumerate(("sit", "crouch", "leap")):
            great.paste(great_frame(pose, angry), ((i * 3 + j) * GW, 0))
    great.save(ROOT + "assets/sprites/bosses/great_hopper.png")
    ground_wave().save(ROOT + "assets/sprites/weapons/ground_wave.png")
    print("Wrote alien_hopper.png, great_hopper.png, ground_wave.png")


if __name__ == "__main__":
    main()
