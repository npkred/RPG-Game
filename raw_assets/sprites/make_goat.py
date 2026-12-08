"""Draws Bessie, Farmer Bram's goat, in the villagers' style (dark outline,
each part shaded from the top left, see make_villagers.py), 48 x 80 frames
(the goat stands at the bottom), 2 idle frames (in the second one the body
breathes one pixel lower). She faces right; the game turns her towards the
hero. Tufts of fur, ridged horns, a glinting eye and a bell on her collar
give her detail.

Writes <folder>/goat.png (96 x 80: two frames side by side). Needs Python 3
with numpy and Pillow, and make_villagers.py next to this file. From the
project folder:
    python3 raw_assets/sprites/make_goat.py assets/sprites/npcs
"""

import sys

import numpy as np
from PIL import Image

from make_villagers import WHITE, Canvas, ramp, shade

FUR = (238, 232, 216)
FUR_DARK = (196, 188, 172)
HOOF = (72, 60, 54)
HORN = (166, 140, 102)
EAR = (214, 176, 150)
NOSE = (230, 168, 160)
COLLAR = (196, 46, 52)
BELL = (255, 214, 64)
EYE = (20, 16, 18)


def goat(breathe):
    c = Canvas()
    b = breathe
    foot = 77
    # Legs and hooves (they do not breathe): two at the back, two in front.
    for x0 in (12, 17, 28, 33):
        far = x0 in (17, 33)
        c.part(c.rect(x0, 64, x0 + 2, foot - 2), FUR_DARK if far else FUR, shading=False)
        c.part(c.rect(x0, foot - 1, x0 + 2, foot), HOOF, shading=False)
        c.pixels([(x0, foot - 1)], ramp(HOOF)[0])
        c.line([(x0 + 1, 68), (x0 + 1, 69)], 2)
    # Tail, body, neck and head.
    c.part(c.ellipse(9, 55 + b, 2, 3), FUR, shading=False)
    c.part(c.ellipse(23, 59 + b, 14, 7), FUR)
    belly = c.ellipse(23, 59 + b, 14, 7) & (c.yy >= 63 + b)
    c.part(belly, FUR_DARK, outline=False)
    c.part(c.trapezoid(48 + b, 59 + b, 7, 9, cx=35), FUR)
    c.part(c.ellipse(36, 48 + b, 6, 5), FUR)
    c.part(c.ellipse(41, 51 + b, 4, 3), FUR, shading=False)
    c.pixels([(43, 51 + b), (44, 51 + b), (43, 52 + b)], NOSE)
    c.pixels([(44, 51 + b)], shade(NOSE, 0.6))
    # Tufts of fur along the back and the flank.
    for tx, ty in ((14, 53), (19, 52), (24, 52), (29, 53), (16, 58), (22, 57), (27, 58)):
        c.line([(tx, ty + b), (tx + 1, ty + 1 + b)], 2)
    # Beard under the chin, in strands.
    c.part(c.trapezoid(53 + b, 57 + b, 4, 1, cx=40), FUR_DARK, shading=False)
    c.line([(40, 54 + b), (40, 55 + b)], 3)
    # Ear and horns, swept back, with ridges.
    c.part(c.ellipse(31, 46 + b, 3, 1.5), EAR, shading=False)
    c.pixels([(31, 46 + b), (32, 46 + b)], shade(EAR, 0.8))
    c.part((c.ellipse(32, 44 + b, 4, 3) & ~c.ellipse(33, 45 + b, 3, 2) & (c.xx >= 31)
            & (c.yy <= 44 + b)), HORN, shading=False)
    c.line([(31, 43 + b), (33, 41 + b), (35, 41 + b)], 3)
    c.pixels([(38, 47 + b), (38, 48 + b)], EYE)
    c.pixels([(39, 47 + b)], WHITE)
    # A red collar with studs and a little bell: she belongs to somebody.
    c.part(c.rect(32, 55 + b, 37, 56 + b), COLLAR, shading=False)
    c.pixels([(33, 55 + b), (36, 55 + b)], BELL)
    c.part(c.ellipse(35, 58.5 + b, 1.5, 1.5), BELL, shading=False, gloss=True)
    c.pixels([(36, 58 + b)], shade(BELL, 0.8))
    c.pixels([(34, 58 + b)], WHITE)
    return c.image()


def main():
    folder = sys.argv[1]
    strip = np.concatenate([goat(0), goat(1)], axis=1)
    Image.fromarray(strip, "RGBA").save(f"{folder}/goat.png")
    if len(sys.argv) > 2:
        img = Image.fromarray(strip, "RGBA")
        bg = Image.new("RGBA", img.size, (74, 110, 60, 255))
        bg.alpha_composite(img)
        bg.resize((img.width * 6, img.height * 6), Image.NEAREST).save(sys.argv[2])
    print("goat")


if __name__ == "__main__":
    main()
