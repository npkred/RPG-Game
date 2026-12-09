"""Draws the village house again, from the owner's first sheet
(raw_assets/sprites/beginner_sheet.png), in the detail of the harbor
buildings: the same wooden cottage seen from the front left, with warm
orange planks, a dark red shingle roof running back to the right, a red
arched door, a red star window in the gable and a grey chimney, now drawn
plank by plank and shingle by shingle, with a stone footing, a window in
the side wall and a lantern by the door.

Writes into <project folder> (normally "."), overwriting the old pictures:

  assets/sprites/objects/house.png       168 x 138: the hero's cottage.
  assets/sprites/objects/storehouse.png  168 x 138: the locked storehouse
      next to it: the same house, older, with grey weathered planks, a
      brown roof, a plain door with an iron bar, a round vent in the gable
      and crates by the wall.

Each house stands on the bottom row of its picture. The door is in the
middle of the front wall, at x 61 of the picture; house.tscn and
storehouse.tscn shift the picture so that the door is 20 pixels left of the
house's position, where it was on the old picture. The house's footprint on
the ground (its collision shape) is the front wall (x 18 to 102 of the
picture) pushed back up and to the right by DEPTH.

Needs Python 3 with numpy and Pillow (and make_harbor_art.py next to this
script, for its drawing helpers). From the project folder:
    python3 raw_assets/sprites/make_cottage_art.py .
Add a second path to also save an enlarged preview.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_harbor_art as hb  # noqa: E402

W, H = 168, 138
# The front wall: left, right, top (where the gable starts) and bottom.
FX0, FX1, FY0, FY1 = 18, 102, 84, 136
# The top of the gable, and how far the roof and the side wall run back.
APEX = (60, 30)
DEPTH = (44, -24)
# How far the roof reaches past the walls at the front corners.
EAVE = 10

OUTLINE = hb.OUTLINE
COTTAGE = {
    "plank": (187, 117, 71),
    "line": (113, 65, 59),
    "side": (128, 74, 58),
    "roof": (115, 23, 45),
    "roof_line": (59, 23, 37),
    "trim": (214, 140, 78),
    "door": (115, 23, 45),
    "star": (180, 32, 42),
    "chimney": (109, 117, 141),
    "stone": (146, 140, 146),
}
STOREHOUSE = {
    "plank": (150, 132, 112),
    "line": (88, 76, 70),
    "side": (104, 90, 80),
    "roof": (110, 64, 44),
    "roof_line": (58, 36, 30),
    "trim": (170, 150, 122),
    "door": (96, 70, 50),
    "star": None,
    "chimney": None,
    "stone": (128, 124, 128),
}


def mask_of(points):
    """The pixels inside a polygon, as a boolean array."""
    m = hb.Pic(W, H)
    m.poly(points, (255, 255, 255))
    return m.a[:, :, 3] > 0


def shade_area(p, mask, fn):
    """Colours every pixel of mask with fn(x, y) (None leaves it)."""
    ys, xs = np.nonzero(mask)
    for x, y in zip(xs, ys):
        c = fn(int(x), int(y))
        if c is not None:
            p.px(int(x), int(y), c)


def skew_coords(origin, along, down):
    """A function giving (u, v) for a pixel: how far along `along` and down
    `down` it is from origin, each 0 to 1 over the vector."""
    ax, ay = along
    dx, dy = down
    det = ax * dy - ay * dx

    def uv(x, y):
        px, py = x + 0.5 - origin[0], y + 0.5 - origin[1]
        return ((px * dy - py * dx) / det, (ax * py - ay * px) / det)
    return uv


def side_wall(p, c, seed):
    """The right wall, in shadow, with planks running back along DEPTH, a
    stone footing and a small window (a shuttered one on the storehouse)."""
    dx, dy = DEPTH
    pts = [(FX1 + 1, FY0), (FX1 + 1 + dx, FY0 + dy), (FX1 + 1 + dx, FY1 + dy + 1),
           (FX1 + 1, FY1 + 1)]
    mask = mask_of(pts)
    rng = np.random.default_rng(seed)
    knots = {(int(rng.integers(0, 9)), int(rng.integers(2, dx - 2))) for _ in range(5)}

    def color(x, y):
        u = x - (FX1 + 1)
        # Height above the wall's bottom edge, which climbs to the right.
        h = (FY1 + 1 + dy * u / dx) - y
        if h <= 6:
            tone = hb.shade(c["stone"], 0.7)
            return hb.shade(tone, 0.8) if int(h) in (0, 6) or (u + int(h) * 3) % 9 == 0 else tone
        k = int((h - 7) // 5)
        r = (h - 7) % 5
        if r < 1:
            return c["line"]
        if (k, u) in knots and r < 3:
            return hb.shade(c["side"], 0.75)
        return hb.light(c["side"], 1.04) if r > 4 else c["side"]
    shade_area(p, mask, color)
    # The window, leaning back with the wall.
    wx, wy, ww, wh = FX1 + 17, FY0 + 18, 13, 16
    frame_pts = [(wx, wy), (wx + ww, wy + ww * dy / dx), (wx + ww, wy + wh + ww * dy / dx),
                 (wx, wy + wh)]
    inner = [(wx + 2, wy + 2 + 2 * dy / dx), (wx + ww - 2, wy + 2 + (ww - 2) * dy / dx),
             (wx + ww - 2, wy + wh - 2 + (ww - 2) * dy / dx), (wx + 2, wy + wh - 2)]
    p.poly(frame_pts, hb.shade(c["line"], 0.9))
    if c["star"] is None:
        # Shutters, closed.
        p.poly(inner, hb.shade(c["side"], 0.85))
        for k in range(1, wh - 3, 3):
            p.line(wx + 2, wy + 2 + k, wx + ww - 2, wy + 2 + k + int((ww - 4) * dy / dx),
                   hb.shade(c["side"], 0.62))
    else:
        p.poly(inner, hb.GLASS)
        p.line(wx + 3, wy + 5, wx + 6, wy + 2, hb.GLASS_LIGHT)
        mid = wx + ww // 2
        p.line(mid, wy + 1 + int(ww / 2 * dy / dx), mid, wy + wh + int(ww / 2 * dy / dx),
               hb.shade(c["line"], 0.9))
        p.line(wx, wy + wh // 2, wx + ww, wy + wh // 2 + int(ww * dy / dx),
               hb.shade(c["line"], 0.9))
    for (a, b) in zip(frame_pts, frame_pts[1:] + frame_pts[:1]):
        p.line(int(a[0]), int(a[1]), int(b[0]), int(b[1]), OUTLINE)
    # A sill below it.
    p.line(wx - 1, wy + wh + 1, wx + ww + 1, wy + wh + 1 + int((ww + 2) * dy / dx),
           hb.light(c["side"], 1.3))
    if c["star"] is not None:
        # Flowers in a box under the window.
        bx = wx
        for i in range(ww + 1):
            by = wy + wh + 3 + int(i * dy / dx)
            p.px(bx + i, by, (96, 60, 44))
            p.px(bx + i, by + 1, (96, 60, 44))
            p.px(bx + i, by + 2, OUTLINE)
            p.px(bx + i, by - 1, (80, 150, 64) if i % 2 else (58, 116, 50))
            if i % 3 == 1:
                p.px(bx + i, by - 2, [(232, 84, 96), (250, 200, 80), (250, 248, 240)][i % 3])


def roof(p, c, seed):
    """The right slope of the roof: rows of shingles running back along
    DEPTH, lighter near the ridge, with the ridge cap on top."""
    ax, ay = APEX
    dx, dy = DEPTH
    left_eave = (FX1 + EAVE, FY0 + 6)
    down = (left_eave[0] - ax, left_eave[1] - ay)
    pts = [APEX, (ax + dx, ay + dy), (left_eave[0] + dx, left_eave[1] + dy), left_eave]
    mask = mask_of(pts)
    uv = skew_coords(APEX, DEPTH, down)
    rows = 13
    cols = 7
    rng = np.random.default_rng(seed)
    tones = rng.random((rows + 1, cols + 2))

    def color(x, y):
        u, v = uv(x, y)
        r = min(rows - 1, max(0, int(v * rows)))
        fr = v * rows - r
        cu = u * cols + (0.5 if r % 2 else 0.0)
        k = int(cu)
        fc = cu - k
        base = hb.light(c["roof"], 1.16 - 0.025 * r) if r < 6 else hb.shade(
            c["roof"], 1.02 - 0.03 * (r - 6))
        if tones[r, k % (cols + 2)] < 0.25:
            base = hb.shade(base, 0.88)
        if fr > 0.82:
            return c["roof_line"]
        if fc < 0.08:
            return hb.shade(base, 0.62)
        if fr < 0.2 and fc < 0.6:
            return hb.light(base, 1.14)
        if fc > 0.88:
            return hb.shade(base, 0.85)
        return base
    shade_area(p, mask, color)
    # The ridge cap, along the top.
    for t in range(0, dx + 1):
        x = ax + t
        y = ay + int(round(t * dy / dx))
        p.px(x, y - 1, hb.light(c["roof"], 1.3))
        p.px(x, y, hb.light(c["roof"], 1.1))
        p.px(x, y + 1, hb.shade(c["roof"], 0.7))
        if t % 5 == 0:
            p.px(x, y, hb.shade(c["roof"], 0.6))
    # The bottom edge of the roof (the eave), a dark board.
    ex, ey = left_eave
    for t in range(0, dx + 1):
        x = ex + t
        y = ey + int(round(t * dy / dx))
        p.px(x, y, c["roof_line"])
        p.px(x, y + 1, OUTLINE)
        # The roof's shadow on the side wall below.
        for k, f in ((2, 0.6), (3, 0.78)):
            if p.solid(x - 2, y + k) and x - 2 > FX1 + 1:
                p.px(x - 2, y + k, hb.shade(p.get(x - 2, y + k), f))
    # The back end of the roof.
    p.line(ax + dx, ay + dy, ex + dx, ey + dy, OUTLINE)


def chimney(p, c):
    """The grey chimney on the left slope, behind the gable."""
    if c["chimney"] is None:
        return
    col = c["chimney"]
    x0, x1, y0, y1 = 25, 35, 12, 70
    p.rect(x0, y0, x1, y1, col)
    p.vline(x0 + 1, y0 + 4, y1, hb.light(col, 1.25))
    p.vline(x0 + 2, y0 + 4, y1, hb.light(col, 1.1))
    p.vline(x1 - 1, y0 + 4, y1, hb.shade(col, 0.72))
    for y in range(y0 + 8, y1, 7):
        p.hline(x0, x1, y, hb.shade(col, 0.78))
        p.hline(x0, x1, y + 1, hb.light(col, 1.12))
    p.frame(x0, y0 + 3, x1, y1, OUTLINE)
    # The cap, wider, with a light top.
    p.rect(x0 - 2, y0, x1 + 2, y0 + 3, (139, 147, 175))
    p.hline(x0 - 2, x1 + 2, y0, (218, 224, 234))
    p.hline(x0 - 1, x1 + 1, y0 + 3, hb.shade(col, 0.6))
    p.frame(x0 - 3, y0 - 1, x1 + 3, y0 + 4, OUTLINE)
    p.rect(x0 + 1, y0 - 2, x1 - 1, y0 - 2, (40, 40, 48))


def front(p, c, seed):
    """The front wall and the gable above it: planks, the trim along the
    roof's edges, the footing, the door and the gable window."""
    ax, ay = APEX
    rng = np.random.default_rng(seed)
    gable = [(FX0, FY0), APEX, (FX1 + 1, FY0)]
    planks = hb.Pic(W, H)
    hb.plank_wall(planks, FX0, ay, FX1, FY1, color=c["plank"], step=5, seed=seed)
    # Only the wall and the gable get the planks.
    keep = mask_of(gable)
    keep |= mask_of([(FX0, FY0), (FX1 + 1, FY0), (FX1 + 1, FY1 + 1), (FX0, FY1 + 1)])
    p.a[keep] = planks.a[keep]
    for y in range(ay, FY1, 5):
        if rng.random() < 0.5:
            x = int(rng.integers(FX0 + 4, FX1 - 4))
            if keep[y + 2, x]:
                p.px(x, y + 2, hb.shade(c["plank"], 0.7))
    # A soft shadow under the gable trim.
    for x in range(FX0, FX1 + 1):
        for y in range(ay, FY0 + 8):
            if keep[y, x] and not keep[y - 3, x] and keep[y - 1, x]:
                p.px(x, y, hb.shade(p.get(x, y), 0.8))
    # The stone footing.
    p.rect(FX0, FY1 - 6, FX1, FY1, c["stone"])
    for y in (FY1 - 6, FY1 - 3):
        p.hline(FX0, FX1, y, hb.shade(c["stone"], 0.7))
    for i, x in enumerate(range(FX0 + 3, FX1, 7)):
        p.vline(x + (3 if i % 2 else 0), FY1 - 5, FY1 - 4, hb.shade(c["stone"], 0.7))
        p.vline(x, FY1 - 2, FY1, hb.shade(c["stone"], 0.7))
    p.hline(FX0, FX1, FY1 - 5, hb.light(c["stone"], 1.15))
    # The corner posts.
    for x in (FX0, FX1 - 2):
        p.rect(x, FY0 - 2, x + 2, FY1 - 7, hb.shade(c["plank"], 0.8))
        p.vline(x, FY0 - 2, FY1 - 7, hb.light(c["plank"], 1.15))
    door(p, c)
    gable_window(p, c)
    trim(p, c)


def trim(p, c):
    """The wide boards along both edges of the roof at the front, meeting at
    the top, as on the first drawing."""
    ax, ay = APEX
    col = c["trim"]
    for side in (-1, 1):
        tip = (ax + side * (ax - FX0 + EAVE), FY0 + 6)
        for o in range(0, 6):
            p.line(ax, ay - 2 + o, tip[0], tip[1] + o - 2,
                   hb.light(col, 1.15) if o == 1 else (hb.shade(col, 0.75) if o >= 4 else col))
        p.line(ax, ay - 3, tip[0], tip[1] - 3, OUTLINE)
        p.line(ax, ay + 4, tip[0], tip[1] + 4, OUTLINE)
        p.line(tip[0], tip[1] - 3, tip[0], tip[1] + 4, OUTLINE)
    # Nail heads along the boards.
    for t in range(6, ax - FX0 + EAVE, 9):
        for side in (-1, 1):
            x = ax + side * t
            y = ay + int(round(t * (FY0 + 6 - ay) / (ax - FX0 + EAVE)))
            p.px(x, y, hb.shade(col, 0.55))
    # The little peak at the top.
    p.rect(ax - 1, ay - 5, ax + 1, ay - 3, col)
    p.frame(ax - 2, ay - 6, ax + 2, ay - 3, OUTLINE)


def door(p, c):
    """The arched door in the middle of the front wall."""
    col = c["door"]
    w, h = 22, 34
    x0 = (FX0 + FX1) // 2 - w // 2 + 1
    y1 = FY1 - 1
    y0 = y1 - h + 1
    r = w / 2.0
    top = y0 + int(r)
    # The frame around it.
    p.rect(x0 - 3, top, x0 + w + 2, y1, hb.shade(c["plank"], 0.62))
    p.ellipse(x0 + r - 0.5, top, r + 3, r + 3, hb.shade(c["plank"], 0.62))
    p.ellipse(x0 + r - 0.5, top, r + 2, r + 2, hb.light(c["plank"], 1.1))
    p.rect(x0 - 2, top, x0 + w + 1, y1, hb.light(c["plank"], 1.1))
    p.rect(x0, top, x0 + w - 1, y1, col)
    p.ellipse(x0 + r - 0.5, top, r, r, col)
    for x in range(x0 + 4, x0 + w - 1, 5):
        for y in range(y0, y1 + 1):
            if p.get(x, y)[:3] == col:
                p.px(x, y, hb.shade(col, 0.62))
                if p.get(x - 3, y)[:3] == col:
                    p.px(x - 3, y, hb.light(col, 1.2))
    if c["star"] is None:
        # An iron bar across the storehouse door.
        p.rect(x0 - 2, top + 8, x0 + w + 1, top + 10, hb.IRON)
        p.hline(x0 - 2, x0 + w + 1, top + 8, (100, 100, 112))
    else:
        for by in (top + 2, y1 - 6):
            p.rect(x0, by, x0 + w - 1, by + 1, hb.shade(col, 0.5))
    p.px(x0 + w - 5, top + 9, hb.GOLD)
    p.px(x0 + w - 5, top + 10, hb.shade(hb.GOLD, 0.7))
    p.px(x0 + w - 4, top + 9, hb.light(hb.GOLD, 1.2))
    # The step in front.
    p.rect(x0 - 4, y1 + 1 - 3, x0 + w + 3, y1 + 1, hb.STONE_LIGHT)
    p.hline(x0 - 4, x0 + w + 3, y1 + 1, hb.STONE_DARK)
    p.frame(x0 - 5, y1 - 3, x0 + w + 4, y1 + 2, OUTLINE)
    if c["star"] is not None:
        # A lantern on the wall left of the door.
        lx, ly = x0 - 12, top - 2
        p.rect(lx + 2, ly - 3, lx + 7, ly - 2, hb.IRON)
        p.rect(lx, ly, lx + 6, ly + 8, hb.IRON)
        p.rect(lx + 1, ly + 1, lx + 5, ly + 7, hb.GLOW)
        p.rect(lx + 2, ly + 4, lx + 4, ly + 7, hb.GLOW_DEEP)
        p.px(lx + 2, ly + 2, hb.WHITE)
        p.frame(lx - 1, ly - 1, lx + 7, ly + 9, OUTLINE)


def gable_window(p, c):
    """The round window in the gable: a red four-pointed star on the first
    drawing (a plain round vent on the storehouse)."""
    cx, cy = APEX[0], APEX[1] + 30
    p.ellipse(cx, cy, 9.5, 9.5, OUTLINE)
    p.ellipse(cx, cy, 8.4, 8.4, hb.shade(c["plank"], 0.62))
    p.ellipse(cx, cy, 7, 7, (42, 30, 40))
    if c["star"] is None:
        for k in range(-6, 7, 3):
            p.hline(cx - 6, cx + 6, cy + k, hb.shade(c["plank"], 0.55))
        return
    star = c["star"]
    for k in range(0, 8):
        width = max(0, 3 - k * 3 // 7)
        for s in (-1, 1):
            p.hline(cx - width, cx + width, cy + s * k, star)
            p.vline(cx + s * k, cy - width, cy + width, star)
    p.rect(cx - 2, cy - 2, cx + 2, cy + 2, star)
    p.px(cx - 1, cy - 1, hb.light(star, 1.4))
    p.px(cx, cy - 4, hb.light(star, 1.3))
    p.px(cx - 4, cy, hb.light(star, 1.3))
    p.px(cx, cy, (255, 220, 140))
    # A shine on the glass.
    p.px(cx + 4, cy - 4, (126, 170, 206))
    p.px(cx + 5, cy - 3, (126, 170, 206))


def crates(p, c):
    """Crates stacked by the storehouse's side wall."""
    if c["star"] is not None:
        return
    for (x, y, s) in ((112, 120, 14), (126, 112, 12), (116, 106, 11)):
        col = (150, 106, 60)
        p.rect(x, y, x + s, y + s, col)
        p.frame(x + 1, y + 1, x + s - 1, y + s - 1, hb.shade(col, 0.7))
        p.line(x + 1, y + 1, x + s - 1, y + s - 1, hb.shade(col, 0.7))
        p.hline(x, x + s, y, hb.light(col, 1.2))
        p.frame(x, y, x + s, y + s, OUTLINE)


def house(c, seed):
    p = hb.Pic(W, H)
    chimney(p, c)
    side_wall(p, c, seed)
    roof(p, c, seed + 1)
    front(p, c, seed + 2)
    crates(p, c)
    p.outline(OUTLINE)
    return p


def main():
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    pics = []
    for name, c, seed in (("house", COTTAGE, 11), ("storehouse", STOREHOUSE, 23)):
        pic = house(c, seed)
        out = root / "assets" / "sprites" / "objects" / f"{name}.png"
        pic.image().save(out)
        pics.append(pic.image())
        print("wrote", out)
    if len(sys.argv) > 2:
        sheet = Image.new("RGBA", (W * 2 + 24, H + 16), (96, 150, 80, 255))
        for i, im in enumerate(pics):
            sheet.alpha_composite(im, (8 + i * (W + 8), 8))
        sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(sys.argv[2])


if __name__ == "__main__":
    main()
