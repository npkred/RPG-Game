"""Draws the crystal guard: the owner's crystal walker in deep violet crystal
with an amber core, holding the owner's crystal blade (a long jagged blade
with a diamond hilt) upright in its front hand. Its energy shield is drawn by
its script (src/entities/enemies/alien_guard.gd), so it can turn.

Run from the project folder:  python3 raw_assets/sprites/make_crystal_guard_art.py
Needs Pillow. Builds on the crystal walker's drawing
(make_crystal_walker_art.py, next to this script) and writes
assets/sprites/enemies/alien_guard.png: 2 frames of 58 x 64 side by side
(standing, and a step with the body one pixel lower). Like the walker it
faces left; the game mirrors it to face right.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_crystal_walker_art as walker  # noqa: E402

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 58, 64
# Where the walker's 48-pixel-wide frame sits in the guard's frame (its
# body in the middle, room for the blade in front).
LEFT = 5
CLEAR = (0, 0, 0, 0)

# The walker's pink -> the guard's violet, and its cyan core -> amber.
VIOLET = {
    walker.LIT: (214, 188, 255, 255),
    walker.LIT_LOW: (170, 134, 240, 255),
    walker.SHADE: (124, 88, 204, 255),
    walker.SHADE_LOW: (92, 62, 166, 255),
    walker.DEEP: (64, 40, 124, 255),
    walker.LINE: (44, 24, 92, 255),
    walker.GLINT: (244, 240, 255, 255),
    walker.CORE: (255, 240, 180, 255),
    walker.CORE_RIM: (255, 184, 72, 255),
}
# The blade: pale ice-blue crystal.
BLADE_LIT = (226, 255, 252, 255)
BLADE_SHADE = (118, 214, 236, 255)
BLADE_DEEP = (60, 146, 196, 255)
BLADE_LINE = (34, 88, 140, 255)
HILT_LIT = (214, 188, 255, 255)
HILT_SHADE = (92, 62, 166, 255)
HILT_LINE = (44, 24, 92, 255)
GEM = (255, 184, 72, 255)


def blade_layer(drop):
    """The crystal blade alone, outlined, on a clear frame. The hand that
    holds it is the walker's front arm (at the left)."""
    img = Image.new("RGBA", (W, H), CLEAR)
    d = ImageDraw.Draw(img)
    x = 5  # just in front of the hand
    grip = 45 + drop  # beside the point of the hand
    base = grip - 6  # where the blade leaves the hilt
    tip = (x - 3, 3 + drop)
    # The blade: one straight edge (the back, right) and one with a kink
    # (the front, left), widest a third of the way up.
    back = [(x + 2, base), (x + 2, base - 20), tip]
    front = [(x - 2, base), (x - 4, base - 12), (x - 2, base - 16), (x - 4, base - 26), tip]
    middle = [(x, base), (x, base - 18), tip]
    d.polygon(front + middle[::-1], fill=BLADE_LIT)
    d.polygon(middle + back[::-1], fill=BLADE_SHADE)
    d.line(middle, fill=BLADE_LINE)
    # Facets across the blade, like the hatching on the sketch.
    for y in (base - 8, base - 17, base - 25):
        d.line([(x - 3, y + 2), (x + 2, y - 1)], fill=BLADE_DEEP)
    # The hilt: a diamond, then the grip, then a small diamond pommel.
    hy = base + 1
    d.polygon([(x, hy - 3), (x - 3, hy), (x, hy + 3)], fill=HILT_LIT)
    d.polygon([(x, hy - 3), (x + 3, hy), (x, hy + 3)], fill=HILT_SHADE)
    d.line([(x - 2, hy), (x + 2, hy)], fill=HILT_LINE)
    d.line([(x, grip - 2), (x, grip + 3)], fill=HILT_SHADE)
    d.polygon([(x, grip + 4), (x - 1, grip + 5), (x, grip + 6), (x + 1, grip + 5)],
              fill=HILT_LIT)
    _outline(img)
    img.putpixel((x, hy), GEM)
    return img


def guard_frame(step):
    body = walker.walker_frame(step).convert("RGBA")
    px = body.load()
    for y in range(body.height):
        for x in range(body.width):
            px[x, y] = VIOLET.get(px[x, y], px[x, y])
    img = Image.new("RGBA", (W, H), CLEAR)
    img.alpha_composite(body, (LEFT, 0))
    drop = 1 if step else 0
    img.alpha_composite(blade_layer(drop))
    return img


def _outline(img):
    """A dark line round the drawing, on the empty pixels next to it."""
    src = img.copy()
    for y in range(H):
        for x in range(W):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and src.getpixel((nx, ny))[3]:
                    img.putpixel((x, y), walker.OUTLINE)
                    break


def main():
    # Walker frame 0 stands; frame 2 has the body one pixel lower.
    frames = [guard_frame(0), guard_frame(2)]
    out = Image.new("RGBA", (W * len(frames), H), CLEAR)
    for i, frame in enumerate(frames):
        out.paste(frame, (i * W, 0))
    out.save(ROOT + "assets/sprites/enemies/alien_guard.png")
    print("Wrote assets/sprites/enemies/alien_guard.png")


if __name__ == "__main__":
    main()
