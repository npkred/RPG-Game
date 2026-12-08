"""Draws the stray dog of the Whispering Woods, in the villagers' style (dark
outline, each part shaded from the top left, see make_villagers.py). A
scruffy ginger dog with a white chest, white socks and floppy brown ears. It
faces right; the game turns it.

Writes into <folder> (normally assets/sprites/npcs):

  dog.png            96 x 80: the stray, sitting, in the villagers' two
                     48 x 80 idle frames (in the second one it shivers one
                     pixel lower). The portrait in the dialogue box is
                     assets/ui/portraits/dog.png (raw_assets/ui/make_portraits.py).
  dog_companion.png  480 x 40: ten 48 x 40 frames of the dog once it follows
                     the hero, with a blue neckerchief: four steps of a trot,
                     standing, sitting, sitting and barking, two of digging,
                     and pointing (one front paw up, nose and tail straight)
                     at something hidden. Its feet are 3 pixels above the
                     bottom of each frame (src/entities/npcs/dog.gd).

Needs Python 3 with numpy and Pillow, and make_villagers.py next to this
file. From the project folder:
    python3 raw_assets/sprites/make_dog_art.py assets/sprites/npcs
Add a second path to also save an enlarged preview.
"""

import sys

import numpy as np
from PIL import Image

from make_villagers import WHITE, Canvas, shade

FUR = (204, 138, 74)
FUR_DARK = (160, 102, 56)
CHEST = (240, 230, 210)
EAR = (112, 70, 44)
NOSE = (34, 26, 28)
EYE = (24, 18, 20)
TONGUE = (228, 112, 124)
MOUTH = (90, 34, 40)
SCARF = (64, 112, 206)
DIRT = (120, 86, 52)
FOOT = 77  # the row the paws stand on (the canvas is 48 x 80)
FRAME_TOP = 40  # the companion's frames are the bottom 40 rows


def limb(c, x0, y0, x1, y1, width=3):
    """A leg or a tail: a thick line from x0, y0 to x1, y1."""
    mask = np.zeros_like(c.alpha)
    steps = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 2)
    r = width / 2.0
    for i in range(steps + 1):
        t = i / steps
        mask |= c.ellipse(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, r)
    return mask


def leg(c, hip_x, hip_y, foot_x, foot_y, far):
    """A leg ending in a white sock. The far legs are a shade darker."""
    c.part(limb(c, hip_x, hip_y, foot_x, foot_y - 2), FUR_DARK if far else FUR, shading=False)
    c.part(c.ellipse(foot_x + 0.5, foot_y - 0.5, 2, 1.5), shade(CHEST, 0.9) if far else CHEST,
           shading=False)


def head(c, x, y, mouth_open=False, scarf=False, look_up=0):
    """The head with its muzzle pointing right; x, y is the middle of the
    skull. look_up lifts the muzzle (pixels)."""
    c.part(c.ellipse(x, y, 5.5, 5), FUR)
    muzzle_y = y + 2 - look_up
    c.part(c.ellipse(x + 5, muzzle_y, 4, 2.6), CHEST, shading=False)
    # A white blaze between the eyes.
    c.line([(x + 1, y - 3), (x + 2, y - 2), (x + 2, y - 1)], 0)
    c.pixels([(x + 8, muzzle_y - 1), (x + 9, muzzle_y - 1), (x + 9, muzzle_y)], NOSE)
    c.pixels([(x + 8, muzzle_y - 2)], (120, 110, 110))
    if mouth_open:
        c.pixels([(x + 4 + i, muzzle_y + 2) for i in range(5)], MOUTH)
        c.pixels([(x + 5, muzzle_y + 3), (x + 6, muzzle_y + 3), (x + 6, muzzle_y + 4)], TONGUE)
    else:
        c.pixels([(x + 5 + i, muzzle_y + 2) for i in range(3)], shade(CHEST, 0.6))
    c.pixels([(x + 3, y - 1), (x + 3, y)], EYE)
    c.pixels([(x + 4, y - 1)], WHITE)
    c.pixels([(x + 2, y - 2), (x + 3, y - 2)], shade(FUR, 0.6))
    # A floppy ear hanging down behind the eye.
    c.part(c.ellipse(x - 2, y + 1, 2, 3.5) | c.ellipse(x - 1, y - 3, 2, 1.5), EAR, shading=False)
    c.line([(x - 2, y), (x - 2, y + 2)], 3)
    if scarf:
        c.part(c.rect(x - 4, y + 4, x + 2, y + 5), SCARF, shading=False)
        c.part(c.trapezoid(y + 6, y + 8, 4, 1, cx=x), SCARF, shading=False)
        c.pixels([(x - 2, y + 4), (x + 1, y + 4)], (150, 190, 250))


def tufts(c, points):
    """Darker strands of scruffy fur."""
    for tx, ty in points:
        c.line([(tx, ty), (tx + 1, ty + 1)], 2)


def standing(legs, bob=0, mouth_open=False, scarf=True, tail_up=True, point=False):
    """legs: four (foot x, lift) pairs: far back, near back, far front, near
    front. bob lifts the body (pixels)."""
    c = Canvas()
    body_y = 63 - bob
    hips = ((14, body_y + 3), (17, body_y + 4), (27, body_y + 3), (30, body_y + 4))
    far = (True, False, True, False)
    # The far legs, the tail, the body, then the near legs and the head.
    for i in (0, 2):
        leg(c, hips[i][0], hips[i][1], legs[i][0], FOOT - legs[i][1], far[i])
    if point:
        c.part(limb(c, 11, body_y - 2, 4, body_y - 3, 3), FUR, shading=False)
        c.part(c.ellipse(4, body_y - 3, 1.5, 1.5), CHEST, shading=False)
    elif tail_up:
        c.part(limb(c, 11, body_y - 2, 7, body_y - 7) | limb(c, 7, body_y - 7, 8, body_y - 10),
               FUR, shading=False)
        c.part(c.ellipse(8, body_y - 10, 1.5, 1.5), CHEST, shading=False)
    else:
        c.part(limb(c, 11, body_y - 1, 7, body_y + 5), FUR, shading=False)
    c.part(c.ellipse(22, body_y, 11.5, 5.5), FUR)
    c.part(c.ellipse(22, body_y, 11.5, 5.5) & (c.yy >= body_y + 3), FUR_DARK, outline=False)
    c.part(c.ellipse(30, body_y + 1, 4, 4.5), CHEST, shading=False)
    tufts(c, [(14, body_y - 4), (19, body_y - 5), (24, body_y - 5)])
    for i in (1, 3):
        leg(c, hips[i][0], hips[i][1], legs[i][0], FOOT - legs[i][1], far[i])
    head_x, head_y = (35, body_y - 8) if not point else (36, body_y - 7)
    c.part(c.trapezoid(body_y - 6, body_y + 1, 6, 8, cx=32), FUR, shading=False)
    head(c, head_x, head_y, mouth_open, scarf, look_up=0)
    return c.image()


def trot(step):
    """Four steps of a trot: the diagonal legs move together."""
    reach = [(-2, 2, 2, -2), (0, 0, 0, 0), (2, -2, -2, 2), (0, 0, 0, 0)][step]
    lift = [(0, 0, 0, 0), (0, 2, 2, 0), (0, 0, 0, 0), (2, 0, 0, 2)][step]
    base = (13, 17, 28, 31)
    legs = [(base[i] + reach[i], lift[i]) for i in range(4)]
    return standing(legs, bob=1 if step in (1, 3) else 0)


def stand():
    return standing([(13, 0), (17, 0), (28, 0), (31, 0)])


def pointing():
    """Stock-still, nose and tail straight out, the near front paw raised."""
    return standing([(13, 0), (17, 0), (28, 0), (33, 4)], point=True)


def sitting(mouth_open=False, scarf=True, shiver=0, look_up=0):
    c = Canvas()
    s = shiver
    # The tail curls round on the ground behind.
    c.part(limb(c, 12, 74, 5, 76) | limb(c, 5, 76, 3, 73), FUR, shading=False)
    c.part(c.ellipse(3, 73, 1.5, 1.5), CHEST, shading=False)
    # The haunch on the ground, the chest upright, the front legs straight.
    c.part(c.ellipse(16, 70 + s, 8, 6.5), FUR)
    c.part(c.ellipse(16, 70 + s, 8, 6.5) & (c.yy >= 74 + s), FUR_DARK, outline=False)
    c.part(c.ellipse(13, FOOT - 1, 4, 1.5), CHEST, shading=False)
    leg(c, 25, 66 + s, 25, FOOT, True)
    c.part(c.ellipse(23, 62 + s, 6, 8.5), FUR)
    c.part(c.ellipse(25, 63 + s, 3.5, 6.5), CHEST, shading=False)
    tufts(c, [(14, 66 + s), (19, 64 + s), (12, 70 + s)])
    leg(c, 28, 66 + s, 28, FOOT, False)
    head(c, 27, 51 + s, mouth_open, scarf, look_up)
    return c.image()


def digging(step):
    """Head down, rump up, a front paw scraping; dirt flies back."""
    c = Canvas()
    paw = (36, 34)[step]
    c.part(limb(c, 9, 57, 6, 51) | limb(c, 6, 51, 7, 48), FUR, shading=False)
    c.part(c.ellipse(7, 48, 1.5, 1.5), CHEST, shading=False)
    leg(c, 13, 63, 12, FOOT, True)
    leg(c, 29, 69, 31 + step, FOOT, True)
    body = c.ellipse(20, 63, 11, 5) | c.ellipse(28, 67, 6, 4.5)
    c.part(body, FUR)
    c.part(body & (c.yy >= 67), FUR_DARK, outline=False)
    tufts(c, [(13, 58), (18, 59), (23, 61)])
    leg(c, 16, 64, 17, FOOT, False)
    c.part(limb(c, 30, 70, paw, FOOT - 2), FUR, shading=False)
    c.part(c.ellipse(paw + 0.5, FOOT - 1.5, 2, 1.5), CHEST, shading=False)
    head(c, 36, 69, scarf=True, look_up=-1)
    # Dirt kicked up behind the front paws.
    clods = [(25, 70), (22, 67), (20, 71), (18, 66)] if step == 0 else [
        (24, 66), (21, 63), (17, 68), (15, 63)]
    c.pixels(clods, DIRT)
    c.pixels([(x + 1, y) for x, y in clods[:2]], shade(DIRT, 0.7))
    c.pixels([(x, FOOT) for x in range(33, 42)], DIRT)
    return c.image()


def main():
    folder = sys.argv[1]
    stray = np.concatenate([sitting(scarf=False), sitting(scarf=False, shiver=1)], axis=1)
    Image.fromarray(stray, "RGBA").save(f"{folder}/dog.png")
    frames = [trot(0), trot(1), trot(2), trot(3), stand(), sitting(),
              sitting(mouth_open=True, look_up=1), digging(0), digging(1), pointing()]
    sheet = np.concatenate([f[FRAME_TOP:] for f in frames], axis=1)
    Image.fromarray(sheet, "RGBA").save(f"{folder}/dog_companion.png")
    if len(sys.argv) > 2:
        for name, strip in (("stray", stray), ("companion", sheet)):
            img = Image.fromarray(strip, "RGBA")
            bg = Image.new("RGBA", img.size, (74, 110, 60, 255))
            bg.alpha_composite(img)
            bg.resize((img.width * 6, img.height * 6), Image.NEAREST).save(
                f"{sys.argv[2]}_{name}.png")
    print("dog")


if __name__ == "__main__":
    main()
