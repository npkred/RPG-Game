"""Draws the alien pods of the mothership: tall glass pods full of green
fluid on an alien pedestal, each holding one of the captured knights asleep
(their pictures come from make_villagers.py). 56 x 96 frames; one row per
knight (Cedric, Isolde, Gareth, Brenna, Osric), three frames each:

0  whole: the knight asleep in the glowing fluid
1  cracked: white cracks across the glass
2  broken: the glass shattered, the pod empty, a puddle on the floor

Writes <folder>/alien_pods.png (168 x 480). Needs Python 3 with numpy and
Pillow, and make_villagers.py next to this script. From the project folder:
    python3 raw_assets/sprites/make_pod_art.py assets/sprites/objects
Add a second path to also save an enlarged preview.
"""

import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_villagers as mv  # noqa: E402

W, H = 56, 96
CX = W // 2
KNIGHTS = ["knight_cedric", "knight_isolde", "knight_gareth", "knight_brenna", "knight_osric"]
OUTLINE = (12, 8, 18, 255)
METAL = (78, 66, 100)
METAL_LIGHT = (122, 108, 150)
METAL_DARK = (46, 38, 62)
FLUID = (110, 226, 168)
FLUID_DARK = (40, 120, 96)
TUBE = (150, 62, 176)
GLOW = (170, 255, 200)

yy, xx = np.mgrid[0:H, 0:W]


def ellipse(cx, cy, rx, ry):
    return ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0


def rect(x0, y0, x1, y1):
    return (xx >= x0) & (xx <= x1) & (yy >= y0) & (yy <= y1)


GLASS = (rect(5, 26, 50, 84) | ellipse(CX - 0.5, 27, 22.6, 20)) & (yy >= 8)


def blend(img, mask, color, alpha):
    """Paints color over img where mask is set, alpha 0 to 1."""
    c = np.array(color[:3], float)
    a = img[..., 3:4] / 255.0
    rgb = img[..., :3].astype(float)
    new_rgb = rgb * (1 - alpha) + c * alpha
    out_rgb = np.where(a > 0, new_rgb, c)
    out_a = np.where(a > 0, img[..., 3:4], 255 * alpha)
    m = mask[..., None]
    img[..., :3] = np.where(m, out_rgb, rgb).astype(np.uint8)
    img[..., 3:4] = np.where(m, np.maximum(out_a, img[..., 3:4]), img[..., 3:4]).astype(np.uint8)


def solid(img, mask, color):
    img[mask] = (*color[:3], 255)


def outline(img):
    """A dark line round everything drawn."""
    filled = img[..., 3] > 0
    around = mv.grown(filled) & ~filled
    img[around] = OUTLINE


def pedestal(img):
    solid(img, ellipse(CX - 0.5, 89, 25, 6.5), METAL_DARK)
    solid(img, ellipse(CX - 0.5, 87, 24, 5.5), METAL)
    solid(img, rect(4, 82, 51, 87) & ellipse(CX - 0.5, 85, 24, 9), METAL)
    solid(img, rect(4, 82, 51, 83), METAL_LIGHT)
    for x in (12, 20, 28, 36, 44):
        solid(img, rect(x - 1, 86, x, 87), GLOW)
        solid(img, rect(x - 1, 88, x, 88), FLUID_DARK)


def cap(img):
    solid(img, rect(18, 0, 20, 6), TUBE)
    solid(img, rect(36, 0, 38, 6), TUBE)
    solid(img, rect(19, 0, 19, 6), (196, 120, 220))
    solid(img, ellipse(CX - 0.5, 8, 15, 4.5), METAL)
    solid(img, rect(14, 6, 41, 7), METAL_LIGHT)


def knight_inside(img, name):
    person = mv.person(mv.VILLAGERS[name], 0)
    knight = np.zeros((H, W, 4), np.uint8)
    knight[8:88, 4:52] = person
    inside = GLASS & (knight[..., 3] > 0)
    # Seen through green fluid: tinted and a little dark.
    rgb = knight[..., :3].astype(float) * 0.62 + np.array(FLUID, float) * 0.3
    img[inside, :3] = rgb[inside].astype(np.uint8)
    img[inside, 3] = 255
    # Eyes shut: the face is calm, a dark line where the eyes are.
    return knight


def glass(img, broken=False):
    if not broken:
        blend(img, GLASS, FLUID, 0.38)
        # The glass edge, a bright streak, a softer one, and bubbles.
        edge = GLASS & ~(rect(7, 28, 48, 84) | ellipse(CX - 0.5, 27, 20.6, 18))
        blend(img, edge, FLUID_DARK, 0.85)
        blend(img, rect(10, 22, 11, 78) & GLASS, (255, 255, 255), 0.55)
        blend(img, rect(44, 34, 44, 64) & GLASS, (255, 255, 255), 0.35)
        for bx, by in ((40, 70), (42, 58), (38, 46), (16, 62), (14, 40)):
            blend(img, ellipse(bx, by, 1.6, 1.6) & GLASS, (230, 255, 240), 0.7)
    else:
        # Only jagged teeth of glass are left round the bottom and the top.
        teeth = np.zeros((H, W), bool)
        # Sharp points of different heights, joined by low broken edges.
        points = [(5, 16), (10, 6), (15, 22), (20, 9), (25, 4), (30, 14), (35, 7), (41, 19),
                  (46, 8), (50, 12)]
        for x in range(5, 51):
            for (x0, h0), (x1, h1) in zip(points, points[1:]):
                if x0 <= x <= x1:
                    t = (x - x0) / (x1 - x0)
                    height = int(round(min(h0, h1) * 0.35 + abs(t - 0.5) * 2 * 0.0
                                       + (h0 * (1 - t) + h1 * t) * (abs(2 * t - 1) ** 2)))
                    teeth[84 - max(height, 2):85, x] = True
        top = np.zeros((H, W), bool)
        for x, depth in ((13, 3), (16, 9), (19, 4), (23, 7), (27, 3), (31, 11), (35, 4),
                         (39, 8), (42, 3)):
            for dx in range(-2, 3):
                d = depth - abs(dx) * depth // 3
                top[9:9 + max(d, 2), x + dx] = True
        shell = (teeth | top) & GLASS
        blend(img, shell, FLUID, 0.45)
        blend(img, shell & ~mv.grown(~shell), FLUID_DARK, 0.0)
        border = shell & mv.grown(~shell)
        blend(img, border, (220, 255, 236), 0.8)


def cracks(img):
    lines = [
        [(14, 30), (18, 36), (16, 42), (21, 48), (19, 55), (24, 60)],
        [(40, 40), (36, 46), (39, 52), (34, 58)],
        [(18, 36), (24, 34), (28, 38)],
    ]
    for points in lines:
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            steps = max(abs(x1 - x0), abs(y1 - y0))
            for i in range(steps + 1):
                x = round(x0 + (x1 - x0) * i / steps)
                y = round(y0 + (y1 - y0) * i / steps)
                img[y, x] = (250, 255, 250, 255)


def puddle(img):
    blend(img, ellipse(CX - 0.5, 92, 26, 3.4) & ~ellipse(CX - 0.5, 88, 24, 5.5), FLUID, 0.55)
    for x, y in ((3, 93), (9, 95), (47, 94), (52, 92), (40, 95)):
        img[y, x] = (220, 255, 236, 255)
        img[y, x + 1] = (110, 226, 168, 255)


def frame(name, kind):
    img = np.zeros((H, W, 4), np.uint8)
    if kind == 2:
        puddle(img)
    pedestal(img)
    if kind < 2:
        knight_inside(img, name)
        glass(img)
        if kind == 1:
            cracks(img)
    else:
        glass(img, broken=True)
    cap(img)
    outline(img)
    return img


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else "."
    rows = [np.concatenate([frame(n, k) for k in range(3)], axis=1) for n in KNIGHTS]
    sheet = Image.fromarray(np.concatenate(rows, axis=0), "RGBA")
    sheet.save(os.path.join(folder, "alien_pods.png"))
    if len(sys.argv) > 2:
        back = Image.new("RGBA", sheet.size, (52, 46, 70, 255))
        back.alpha_composite(sheet)
        back.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(sys.argv[2])
    print("Alien pods written.")


if __name__ == "__main__":
    main()
