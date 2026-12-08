"""Draws the alien prowler, the creature that hunts only at night.

Run from the project folder:  python3 raw_assets/sprites/make_prowler_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/enemies/alien_prowler.png  4 frames of 56 x 36 side by side:
                                            walking (two steps), crouched
                                            (about to pounce), pouncing

A long, low alien on four legs, as dark as the night, with glowing teal
stripes along its back and tail and pale eyes. It faces left; the game
mirrors it to face right. Its feet are at the bottom middle of each frame.
The game draws its eyes once more over the dark of the night
(src/entities/enemies/alien_prowler.gd, EYE_SPOTS): keep them in step if the
head moves.
"""

import sys

from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 56, 36
OUTLINE = (10, 8, 20, 255)
BODY_DARK = (22, 20, 44, 255)
BODY = (38, 36, 74, 255)
BODY_LIGHT = (62, 60, 112, 255)
STRIPE = (60, 220, 200, 255)
STRIPE_DARK = (30, 130, 130, 255)
EYE = (200, 255, 245, 255)
MOUTH = (150, 36, 70, 255)
FANG = (235, 235, 225, 255)
CLAW = (205, 215, 230, 255)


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


def leg(img, hip_x, hip_y, foot_x, foot_y, far):
    """A thin jointed leg from the hip down to a clawed foot. The far legs
    (on the other side of the body) are darker."""
    skin = BODY_DARK if far else BODY
    knee_x = (hip_x + foot_x) // 2 + 1
    knee_y = (hip_y + foot_y) // 2
    line(img, hip_x, hip_y, knee_x, knee_y, skin, 2)
    line(img, knee_x, knee_y, foot_x, foot_y, skin, 2)
    put(img, foot_x - 1, foot_y, CLAW)
    put(img, foot_x - 2, foot_y, CLAW)


def tail(img, points):
    """A long tail through the points, glowing at its tip."""
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        line(img, x0, y0, x1, y1, BODY, 2)
    for (x0, y0), (x1, y1) in zip(points[1:], points[2:]):
        line(img, x0, y0 - 1, x1, y1 - 1, STRIPE_DARK)
    tip_x, tip_y = points[-1]
    ellipse(img, tip_x, tip_y, 1, 1, STRIPE)
    put(img, tip_x, tip_y, EYE)


def body(img, cx, cy, rx, ry):
    """The long body, lit from above, with glowing stripes along the back."""
    ellipse(img, cx, cy, rx, ry, BODY)
    for x in range(cx - rx + 2, cx + rx - 1):  # the belly in shadow
        put(img, x, cy + ry, BODY_DARK)
        put(img, x, cy + ry - 1, BODY_DARK)
    for x in range(cx - rx + 3, cx + rx - 2):  # light along the top of the back
        put(img, x, cy - ry + 1, BODY_LIGHT)
    for i in range(4):  # the stripes, each a short slanted bar
        sx = cx - rx + 5 + i * (2 * rx - 8) // 4
        line(img, sx, cy - ry + 1, sx + 2, cy - 1, STRIPE_DARK)
        line(img, sx, cy - ry + 1, sx + 1, cy - ry + 3, STRIPE)


def head(img, cx, cy, open_mouth):
    """A narrow head with a long snout to the left, two swept-back horns and
    two pale eyes. Returns where the front eye is."""
    ellipse(img, cx, cy, 5, 4, BODY)
    ellipse(img, cx - 5, cy + 1, 4, 2, BODY)  # the snout
    put(img, cx - 2, cy - 3, BODY_LIGHT)
    put(img, cx - 1, cy - 4, BODY_LIGHT)
    line(img, cx + 1, cy - 3, cx + 8, cy - 7, BODY_LIGHT)  # the horns
    line(img, cx + 3, cy - 3, cx + 9, cy - 5, BODY_LIGHT)
    put(img, cx + 8, cy - 7, STRIPE)
    put(img, cx + 9, cy - 5, STRIPE)
    eye = (cx - 3, cy - 1)
    put(img, eye[0], eye[1], EYE)
    put(img, eye[0] + 3, eye[1] - 1, EYE)
    if open_mouth:
        rect(img, cx - 9, cy + 2, cx - 3, cy + 3, MOUTH)
        put(img, cx - 8, cy + 2, FANG)
        put(img, cx - 6, cy + 3, FANG)
        put(img, cx - 4, cy + 2, FANG)
    else:
        line(img, cx - 8, cy + 2, cx - 3, cy + 2, MOUTH)
        put(img, cx - 7, cy + 3, FANG)
    return eye


def walking(step):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    lift = 1 if step else 0
    tail(img, [(41, 21), (46, 18), (50, 14), (53, 10 + lift)])
    # The far legs first, then the body, then the near legs.
    leg(img, 19, 24, 16 + 3 * step, 34, True)
    leg(img, 37, 24, 40 - 3 * step, 34, True)
    body(img, 29, 21 - lift, 13, 5)
    line(img, 13, 18 - lift, 18, 20 - lift, BODY, 3)  # the neck
    leg(img, 21, 25 - lift, 22 - 3 * step, 35, False)
    leg(img, 35, 25 - lift, 32 + 3 * step, 35, False)
    head(img, 10, 15 - lift, False)
    outline(img)
    return img


def crouched():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Low to the ground, head down, tail up and twitching: about to pounce.
    tail(img, [(41, 25), (45, 20), (47, 14), (50, 9)])
    leg(img, 19, 28, 14, 34, True)
    leg(img, 37, 28, 42, 34, True)
    body(img, 29, 26, 13, 4)
    line(img, 13, 26, 18, 26, BODY, 3)  # the neck
    leg(img, 21, 29, 18, 35, False)
    leg(img, 35, 29, 38, 35, False)
    head(img, 10, 27, False)
    outline(img)
    return img


def pouncing():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Stretched long through the air, front legs reaching ahead, back legs
    # kicked out behind, mouth wide open.
    tail(img, [(43, 18), (48, 19), (52, 18), (55, 16)])
    leg(img, 37, 20, 47, 28, True)
    body(img, 29, 17, 15, 4)
    line(img, 11, 15, 16, 17, BODY, 3)  # the neck
    leg(img, 34, 20, 44, 30, False)
    leg(img, 18, 19, 8, 25, True)
    leg(img, 20, 20, 10, 28, False)
    head(img, 8, 13, True)
    outline(img)
    return img


def main():
    frames = [walking(0), walking(1), crouched(), pouncing()]
    sheet = Image.new("RGBA", (W * len(frames), H), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i * W, 0))
    sheet.save(ROOT + "assets/sprites/enemies/alien_prowler.png")


if __name__ == "__main__":
    main()
