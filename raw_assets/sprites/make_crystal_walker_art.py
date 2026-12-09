"""Draws the crystal walker: the owner's crystal alien (a diamond head, wide
V-shaped shoulders, a chest that narrows to a point, and arms and legs made of
crystal shards with diamond joints). It replaces the green one-eyed alien
walker in every room; the game still calls it the alien walker inside.

Run from the project folder:  python3 raw_assets/sprites/make_crystal_walker_art.py
Needs Pillow. Writes assets/sprites/enemies/alien_walker.png: 4 frames of
48 x 64 side by side, a walk cycle (frame 0 standing, 1 and 3 a step with one
leg lifted, 2 the body one pixel lower). It faces left (the glowing core sits
a little left of the middle); the game mirrors it to face right.

How it is drawn: every shard is a kite (a long diamond) split down its middle
into a lit half (the left, as the light comes from the top left) and a shaded
half, in the pink of the aliens' crystals (the same colours as the crystal
barriers). The lines between the halves are a deep pink, the outline round
everything a very dark purple, and a few white glints sit on the lit edges.
"""

import sys

from PIL import Image, ImageDraw

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
W, H = 48, 64
CLEAR = (0, 0, 0, 0)
OUTLINE = (22, 8, 28, 255)
LINE = (92, 26, 88, 255)
GLINT = (255, 246, 252, 255)
# The crystal, from the lightest: lit face, lit face low down, shaded face,
# shaded face low down, the deepest shade.
LIT = (255, 196, 232, 255)
LIT_LOW = (238, 132, 196, 255)
SHADE = (200, 80, 154, 255)
SHADE_LOW = (150, 54, 128, 255)
DEEP = (112, 36, 102, 255)
# The glowing core in the head.
CORE = (255, 255, 255, 255)
CORE_RIM = (150, 255, 236, 255)


def kite(draw, top, bottom, width, lit=LIT, shade=SHADE, middle=0.5):
    """A crystal shard from top to bottom (x, y), widest (width) at middle
    (0 = top, 1 = bottom): the left half lit, the right half shaded, a line
    down its middle."""
    tx, ty = top
    bx, by = bottom
    mx = tx + (bx - tx) * middle
    my = ty + (by - ty) * middle
    half = width / 2
    left = (mx - half, my)
    right = (mx + half, my)
    draw.polygon([top, left, bottom], fill=lit)
    draw.polygon([top, right, bottom], fill=shade)
    draw.line([top, bottom], fill=LINE)
    return left, right


def shard(draw, top, bottom, width, cap=3, end=3, lit=LIT, shade=SHADE):
    """A crystal shard from top to bottom (x, y) with straight sides, a
    pointed cap at the top (cap pixels long) and at the bottom (end pixels
    long): the left half lit, the right half shaded, a line down its middle.
    Returns the left and right corners at the bottom of the straight sides."""
    tx, ty = top
    bx, by = bottom
    length = max(by - ty, 1)
    half = width / 2

    def at(t):
        return tx + (bx - tx) * t, ty + (by - ty) * t

    ux, uy = at(cap / length)
    lx, ly = at(1.0 - end / length)
    upper_l, upper_r = (ux - half, uy), (ux + half, uy)
    lower_l, lower_r = (lx - half, ly), (lx + half, ly)
    draw.polygon([top, upper_l, lower_l, bottom], fill=lit)
    draw.polygon([top, upper_r, lower_r, bottom], fill=shade)
    draw.line([top, bottom], fill=LINE)
    return lower_l, lower_r


def walker_frame(step):
    img = Image.new("RGBA", (W, H), CLEAR)
    draw = ImageDraw.Draw(img)
    # The walk: which leg is lifted, how far the body drops, how the arms
    # swing (forward = towards the left, the way it faces).
    lift_left, lift_right, drop, swing = [(0, 0, 0, 0), (2, 0, 0, -1), (0, 0, 1, 0),
                                          (0, 2, 0, 1)][step]
    body = drop
    # Legs, at the back: a thigh shard, a small diamond knee (narrower than
    # the shards, so the joint shows as a notch), and a shin that narrows to
    # a pointed foot.
    for x, lift, lean in ((18, lift_left, -1), (30, lift_right, 1)):
        top = 40 + body - lift
        shard(draw, (x, top), (x, top + 9), 6, 1, 2)
        kite(draw, (x, top + 8), (x, top + 13), 4, LIT_LOW, SHADE_LOW)
        foot = H - 1 - lift // 2
        shard(draw, (x, top + 12), (x + lean, foot), 6, 1, 3)
    # Arms: from under each shoulder tip, an upper arm shard, a small diamond
    # elbow, and a forearm that narrows to a pointed hand.
    for x, out, sway in ((6, -1, swing), (42, 1, -swing)):
        top = 18 + body
        shard(draw, (x, top), (x, top + 10), 6, 1, 2)
        kite(draw, (x, top + 9), (x + sway, top + 14), 4, LIT_LOW, SHADE_LOW)
        shard(draw, (x + sway, top + 13), (x + sway + out, top + 29), 6, 1, 5)
    # The chest: a wide V of shoulders with the head in its notch, narrowing
    # to the waist. Two big faces each side: the shoulder bar on top, lit,
    # and the chest below it, in shade.
    t = body
    tip_l, tip_r = (1, 15 + t), (47, 13 + t)
    notch = (24, 24 + t)
    pit_l, pit_r = (11, 23 + t), (37, 22 + t)
    waist_l, waist_r = (20, 42 + t), (28, 42 + t)
    heart = (24, 32 + t)
    draw.polygon([tip_l, notch, heart, pit_l], fill=LIT)
    draw.polygon([notch, tip_r, pit_r, heart], fill=SHADE)
    draw.polygon([pit_l, heart, (24, 42 + t), waist_l], fill=LIT_LOW)
    draw.polygon([heart, pit_r, waist_r, (24, 42 + t)], fill=SHADE_LOW)
    for a, b in ((notch, (24, 42 + t)), (pit_l, heart), (pit_r, heart)):
        draw.line([a, b], fill=LINE)
    # The head: a diamond seen from the front, four faces round a glowing
    # core a little left of the middle (it faces left).
    head_top, head_bottom = (24, 1 + t), (24, 21 + t)
    head_l, head_r = (15, 10 + t), (33, 10 + t)
    core = (23, 12 + t)
    draw.polygon([head_top, head_l, core], fill=LIT)
    draw.polygon([head_top, core, head_r], fill=SHADE)
    draw.polygon([head_l, head_bottom, core], fill=LIT_LOW)
    draw.polygon([core, head_bottom, head_r], fill=DEEP)
    for a in (head_top, head_l, head_r, head_bottom):
        draw.line([a, core], fill=LINE)
    _outline(img)
    # The core glows; glints on the lit edges.
    cx, cy = core
    for x, y in ((cx, cy - 1), (cx - 1, cy), (cx + 1, cy), (cx, cy + 1)):
        img.putpixel((x, y), CORE_RIM)
    img.putpixel(core, CORE)
    for x, y in ((21, 5 + t), (19, 7 + t), (4, 16 + t), (6, 17 + t), (12, 19 + t)):
        if img.getpixel((x, y))[3] and img.getpixel((x, y)) != OUTLINE:
            img.putpixel((x, y), GLINT)
    return img


def _outline(img):
    """A dark line round everything, on the empty pixels next to it."""
    src = img.copy()
    for y in range(H):
        for x in range(W):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and src.getpixel((nx, ny))[3]:
                    img.putpixel((x, y), OUTLINE)
                    break


def main():
    frames = [walker_frame(i) for i in range(4)]
    out = Image.new("RGBA", (W * len(frames), H), CLEAR)
    for i, frame in enumerate(frames):
        out.paste(frame, (i * W, 0))
    out.save(ROOT + "assets/sprites/enemies/alien_walker.png")
    print("Wrote assets/sprites/enemies/alien_walker.png")


if __name__ == "__main__":
    main()
