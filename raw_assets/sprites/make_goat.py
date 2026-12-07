"""Draws Bessie, Farmer Bram's goat, in the villagers' style: dark outline,
flat colours, 48 x 80 frames (the goat stands at the bottom), 2 idle frames
(in the second one the body breathes one pixel lower). She faces right; the
game turns her towards the hero.

Writes <folder>/goat.png (96 x 80: two frames side by side). Needs Python 3
with numpy and Pillow, and make_villagers.py next to this file. From the
project folder:
    python3 raw_assets/sprites/make_goat.py assets/sprites/npcs
"""

import sys

import numpy as np
from PIL import Image

from make_villagers import Canvas, shade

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
    # Tail, body, neck and head.
    c.part(c.ellipse(9, 55 + b, 2, 3), FUR, shading=False)
    c.part(c.ellipse(23, 59 + b, 14, 7), FUR, shading=False)
    belly = c.ellipse(23, 59 + b, 14, 7) & (c.yy >= 63 + b)
    c.rgb[belly] = FUR_DARK
    c.part(c.trapezoid(48 + b, 59 + b, 7, 9, cx=35), FUR, shading=False)
    c.part(c.ellipse(36, 48 + b, 6, 5), FUR, shading=False)
    c.part(c.ellipse(41, 51 + b, 4, 3), FUR, shading=False)
    c.pixels([(43, 51 + b), (44, 51 + b), (43, 52 + b)], NOSE)
    # Beard under the chin.
    c.part(c.trapezoid(53 + b, 57 + b, 4, 1, cx=40), FUR_DARK, shading=False)
    # Ear and horns, swept back.
    c.part(c.ellipse(31, 46 + b, 3, 1.5), EAR, shading=False)
    c.part((c.ellipse(32, 44 + b, 4, 3) & ~c.ellipse(33, 45 + b, 3, 2) & (c.xx >= 31)
            & (c.yy <= 44 + b)), HORN, shading=False)
    c.pixels([(38, 47 + b)], EYE)
    c.pixels([(39, 47 + b)], (255, 255, 255))
    # A red collar with a little bell: she belongs to somebody.
    c.part(c.rect(32, 55 + b, 37, 56 + b), COLLAR, shading=False)
    c.part(c.ellipse(35, 58.5 + b, 1.5, 1.5), BELL, shading=False)
    c.pixels([(36, 58 + b)], shade(BELL, 0.8))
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
