"""Gives all of the game's art one small shared palette (Starfall Kingdom).

What it does, for every PNG in assets/ (the font, the faces in the dialogue
box, the story pictures and plain grey or white pictures, which the game
tints itself, are left alone):

1. The tile sheets in assets/tilesets/ are calmed first: each pixel is pulled
   half-way towards the pixels round it that are nearly the same colour, so
   grass, stone and planks read as one calm surface with fewer speckles.
   Edges between different colours (outlines, flowers, cracks) are kept.
2. Every pixel is moved to the nearest colour of the palette
   (raw_assets/palette/starfall_palette.gpl), in a colour space that matches
   how people see colour; a bright colour is never swapped for a dull one.
   Transparency is never changed.

A picture whose colours are all in the palette already is not touched, so it
is safe to run again. Run it after redrawing any art with a make_*.py script:

    python3 raw_assets/palette/apply_palette.py

To build the palette again from the art as it is now (it picks the colours
the art uses most, then adds the ones it would miss most):

    python3 raw_assets/palette/apply_palette.py --new-palette

The palette file opens in most paint programs (GIMP, Aseprite, Krita), and
starfall_palette.png beside it shows every colour.
"""

import glob
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
ASSETS = os.path.join(ROOT, "assets")
PALETTE_FILE = os.path.join(HERE, "starfall_palette.gpl")
SWATCH_FILE = os.path.join(HERE, "starfall_palette.png")

# Pictures left as they are: the font, the game's own icon, and the large
# painted close-ups (the faces in the dialogue box and the story pictures),
# whose soft shading needs more colours than the world does.
SKIP = ("assets/fonts/", "assets/branding/", "assets/ui/portraits/", "assets/ui/menus/story_")
# Pictures whose main colours are always kept exactly (the hero is on screen
# all the time: its skin, hair and armour must stay true).
IMPORTANT = ("assets/sprites/player/",)
# Pictures whose textures are calmed before the palette is applied.
CALM = ("assets/tilesets/",)
TILE = 32
# How close two colours must be to count as the same surface, and how far a
# pixel moves towards its surface's average.
CALM_CLOSENESS = 0.075
CALM_STRENGTH = 0.5
# Colours picked from the art, then colours added where the art would lose
# the most (by turns: in many pictures, and over the most ground).
BASE_COLOURS = 64
EXTRA_COLOURS = 14
# Hue counts more than lightness when colours are compared.
CHROMA_WEIGHT = 2.0
# Matching a bright colour to a duller one costs this much more.
DULLING_COST = 1.5

M1 = np.array(
    [
        [0.4122214708, 0.5363325363, 0.0514459929],
        [0.2119034982, 0.6806995451, 0.1073969566],
        [0.0883024619, 0.2817188376, 0.6299787005],
    ]
)
M2 = np.array(
    [
        [0.2104542553, 0.7936177850, -0.0040720468],
        [1.9779984951, -2.4285922050, 0.4505937099],
        [0.0259040371, 0.7827717662, -0.8086757660],
    ]
)


def to_lab(rgb):
    """sRGB 0-255 (any shape ending in 3) to OKLab."""
    c = np.asarray(rgb, dtype=float) / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return np.cbrt(lin @ M1.T) @ M2.T


def to_rgb(lab):
    lms = np.asarray(lab) @ np.linalg.inv(M2).T
    lin = np.clip((lms**3) @ np.linalg.inv(M1).T, 0.0, 1.0)
    c = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)
    return np.clip(np.round(c * 255), 0, 255).astype(int)


def distance(lab, pal_lab):
    """Distance from each colour in lab (N, 3) to each palette colour (P, 3)."""
    d = lab[:, None, :] - pal_lab[None, :, :]
    chroma = np.hypot(lab[:, 1], lab[:, 2])[:, None]
    pal_chroma = np.hypot(pal_lab[:, 1], pal_lab[:, 2])[None, :]
    dulling = np.maximum(0.0, chroma - pal_chroma)
    return (
        d[..., 0] ** 2
        + CHROMA_WEIGHT * (d[..., 1] ** 2 + d[..., 2] ** 2)
        + DULLING_COST * dulling**2
    )


def pictures():
    for path in sorted(glob.glob(os.path.join(ASSETS, "**", "*.png"), recursive=True)):
        rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
        if not rel.startswith(SKIP):
            yield path, rel


def is_tint_mask(rgba):
    """True for pictures in plain grey or white: the game colours them itself."""
    seen = rgba[rgba[:, 3] > 0][:, :3].astype(int)
    if len(seen) == 0:
        return True
    return bool(np.all((seen.max(1) - seen.min(1)) <= 2))


# --- Building the palette -------------------------------------------------


def art_colours():
    """Every colour the art uses, weighted so that each picture counts the same
    and rare colours (a hero's hair, a gem) still count."""
    weights = {}
    areas = {}
    for path, _rel in pictures():
        rgba = np.array(Image.open(path).convert("RGBA")).reshape(-1, 4)
        if is_tint_mask(rgba):
            continue
        seen = rgba[rgba[:, 3] > 0][:, :3]
        cols, counts = np.unique(seen, axis=0, return_counts=True)
        share = counts / counts.sum()
        for c, w, a in zip(map(tuple, cols), np.sqrt(share), share):
            weights[c] = weights.get(c, 0.0) + float(w)
            areas[c] = areas.get(c, 0.0) + float(a)
    keys = list(weights.keys())
    return (
        np.array(keys),
        np.array([weights[k] for k in keys]),
        np.array([areas[k] for k in keys]),
    )


def key_colours():
    """The colours that cover more than 1 in 100 pixels of an important picture."""
    keep = []
    for path, rel in pictures():
        if not rel.startswith(IMPORTANT):
            continue
        rgba = np.array(Image.open(path).convert("RGBA")).reshape(-1, 4)
        seen = rgba[rgba[:, 3] > 0][:, :3]
        cols, counts = np.unique(seen, axis=0, return_counts=True)
        for c in cols[counts > 0.01 * counts.sum()]:
            if tuple(c) not in keep:
                keep.append(tuple(int(v) for v in c))
    return keep


def new_palette():
    cols, w, area = art_colours()
    x = to_lab(cols)
    x[:, 1:] *= np.sqrt(CHROMA_WEIGHT)
    rng = np.random.default_rng(7)
    centres = [x[rng.choice(len(x), p=w / w.sum())]]
    for _ in range(BASE_COLOURS - 1):
        d = np.min(((x[:, None, :] - np.array(centres)[None]) ** 2).sum(-1), axis=1)
        p = d * w
        centres.append(x[rng.choice(len(x), p=p / p.sum())])
    centres = np.array(centres)
    for _ in range(40):
        owner = ((x[:, None, :] - centres[None]) ** 2).sum(-1).argmin(1)
        for j in range(len(centres)):
            mine = owner == j
            if mine.any():
                centres[j] = (x[mine] * w[mine, None]).sum(0) / w[mine].sum()
    centres[:, 1:] /= np.sqrt(CHROMA_WEIGHT)
    pal = [tuple(c) for c in to_rgb(centres)]
    pal += [(255, 255, 255), (0, 0, 0)]
    # The hero's own main colours, where the palette has nothing close.
    for c in key_colours():
        if distance(to_lab(np.array([c])), to_lab(np.array(pal))).min() > 0.0007:
            pal.append(c)
    # Add the art colours the palette would lose most: by turns the ones that
    # matter most in many pictures and the ones that cover the most ground.
    lab = to_lab(cols)
    for i in range(EXTRA_COLOURS):
        loss = distance(lab, to_lab(np.array(pal))).min(1) * (w if i % 2 else area)
        pal.append(tuple(int(v) for v in cols[int(loss.argmax())]))
    unique = []
    for c in pal:
        if c not in unique:
            unique.append(c)
    # Order: greys first, then by hue, dark to light.
    lab = to_lab(np.array(unique))
    hue = np.round(np.degrees(np.arctan2(lab[:, 2], lab[:, 1])) % 360 / 30)
    hue[np.hypot(lab[:, 1], lab[:, 2]) < 0.03] = -1
    order = np.lexsort((lab[:, 0], hue))
    return [unique[i] for i in order]


def write_palette(pal):
    with open(PALETTE_FILE, "w", encoding="utf-8") as f:
        f.write("GIMP Palette\nName: Starfall Kingdom\nColumns: 12\n#\n")
        for r, g, b in pal:
            f.write("%3d %3d %3d\t#%02x%02x%02x\n" % (r, g, b, r, g, b))
    cols = 12
    rows = (len(pal) + cols - 1) // cols
    img = Image.new("RGB", (cols * 16, rows * 16), (0, 0, 0))
    for i, c in enumerate(pal):
        img.paste(c, ((i % cols) * 16, (i // cols) * 16, (i % cols) * 16 + 16, (i // cols) * 16 + 16))
    img.save(SWATCH_FILE)


def read_palette():
    pal = []
    with open(PALETTE_FILE, encoding="utf-8") as f:
        for line in f:
            parts = line.split()
            if len(parts) >= 3 and all(p.isdigit() for p in parts[:3]):
                pal.append(tuple(int(p) for p in parts[:3]))
    return pal


# --- Applying it ------------------------------------------------------------


def calm(lab, alpha):
    """Pulls each pixel towards the nearly-same-coloured pixels round it, within
    its own tile."""
    h, w = alpha.shape
    ys, xs = np.mgrid[0:h, 0:w]
    total = lab.copy()
    count = np.ones((h, w))
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dx == 0 and dy == 0:
                continue
            ny = np.clip(ys + dy, 0, h - 1)
            nx = np.clip(xs + dx, 0, w - 1)
            other = lab[ny, nx]
            near = (
                (alpha[ny, nx] > 0)
                & (ny // TILE == ys // TILE)
                & (nx // TILE == xs // TILE)
                & (np.sqrt(((other - lab) ** 2).sum(-1)) < CALM_CLOSENESS)
            )
            total += other * near[..., None]
            count += near
    mean = total / count[..., None]
    return lab + CALM_STRENGTH * (mean - lab)


def apply(path, rel, pal, pal_lab, pal_set):
    img = Image.open(path).convert("RGBA")
    rgba = np.array(img)
    flat = rgba.reshape(-1, 4)
    if is_tint_mask(flat):
        return False
    alpha = rgba[..., 3]
    seen = flat[flat[:, 3] > 0][:, :3]
    if all(tuple(c) in pal_set for c in np.unique(seen, axis=0)):
        return False
    lab = to_lab(rgba[..., :3])
    if rel.startswith(CALM):
        lab = calm(lab, alpha)
    shown = alpha > 0
    picked = np.zeros(int(shown.sum()), dtype=int)
    want = lab[shown]
    for start in range(0, len(want), 20000):
        part = want[start : start + 20000]
        picked[start : start + 20000] = distance(part, pal_lab).argmin(1)
    out = rgba.copy()
    out[shown, :3] = np.array(pal)[picked]
    if np.array_equal(out, rgba):
        return False
    Image.fromarray(out.astype(np.uint8), "RGBA").save(path)
    return True


def main():
    if "--new-palette" in sys.argv or not os.path.exists(PALETTE_FILE):
        write_palette(new_palette())
        print("wrote", os.path.relpath(PALETTE_FILE, ROOT))
    pal = read_palette()
    pal_lab = to_lab(np.array(pal))
    pal_set = set(pal)
    changed = 0
    for path, rel in pictures():
        if apply(path, rel, pal, pal_lab, pal_set):
            changed += 1
            print("  ", rel)
    print("%d colours; %d pictures changed" % (len(pal), changed))


if __name__ == "__main__":
    main()
