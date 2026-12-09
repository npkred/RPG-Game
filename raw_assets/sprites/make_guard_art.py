"""Draws the alien guard: an alien walker in armour (a metal helmet and a
chest plate) with purple skin and an amber eye. Its energy shield is drawn by
its script, so it can turn.

It builds on the first, simple alien walker picture (2 frames of 54 x 64),
which is no longer in the project: the walker has been redrawn twice since
(now it is the crystal walker). Get that first picture back from the history,
then pass it in. From the project folder:

  git show 5bad859:assets/sprites/enemies/alien_walker.png > /tmp/old_walker.png
  python3 raw_assets/sprites/make_guard_art.py . /tmp/old_walker.png

Needs Pillow and numpy. Writes assets/sprites/enemies/alien_guard.png: 2 frames
of 54 x 64 side by side (standing, and a step with the body one pixel lower).
"""

import sys

import numpy as np
from PIL import Image

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"

SKIN = (93, 175, 141)
WHITE = (255, 255, 255)
OUTLINE = (6, 6, 8)
NEW_SKIN = np.array((132, 104, 186, 255))
SKIN_DARK = np.array((96, 72, 146, 255))
EYE = np.array((255, 196, 84, 255))
METAL_DARK = np.array((52, 44, 74, 255))
METAL = np.array((96, 88, 124, 255))
METAL_LIGHT = np.array((150, 142, 180, 255))
GLOW = np.array((120, 255, 230, 255))


def frame(walker, step):
    img = walker.copy()
    rgb = img[:, :, :3]
    skin = np.all(rgb == SKIN, axis=2)
    eye = np.all(rgb == WHITE, axis=2)
    img[skin] = NEW_SKIN
    img[eye] = EYE
    yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]]
    # Shade the right-hand side of the skin, like the other monsters.
    img[skin & (xx > 36)] = SKIN_DARK
    # A metal helmet over the top of the head, with a glowing stripe.
    helmet = skin & (yy <= 5)
    img[helmet] = METAL
    img[helmet & (yy <= 3)] = METAL_LIGHT
    img[helmet & (yy == 5)] = METAL_DARK
    img[skin & (yy == 4) & (np.abs(xx - 27) <= 3)] = GLOW
    # A chest plate across the body, with a light top edge and a gem.
    plate = skin & (yy >= 30) & (yy <= 41) & (xx >= 15) & (xx <= 38)
    img[plate] = METAL
    img[plate & (yy == 30)] = METAL_LIGHT
    img[plate & (yy == 41)] = METAL_DARK
    img[plate & (xx > 33)] = METAL_DARK
    img[(np.abs(xx - 26) <= 1) & (np.abs(yy - 35) <= 1)] = GLOW
    if step:
        # Everything above the legs one pixel lower.
        top = img[:52].copy()
        img[1:53] = top
        img[0] = 0
    return img


def main():
    if len(sys.argv) < 3:
        sys.exit("Give the project folder and the first walker picture: see the top of "
                 "this file.")
    walker = np.array(Image.open(sys.argv[2]).convert("RGBA"))
    sheet = np.concatenate([frame(walker, False), frame(walker, True)], axis=1)
    Image.fromarray(sheet, "RGBA").save(ROOT + "assets/sprites/enemies/alien_guard.png")
    print("Alien guard written.")


if __name__ == "__main__":
    main()
