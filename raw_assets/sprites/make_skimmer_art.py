"""Draws the alien skimmer, a flying enemy of the Gull Cliffs.

Run from the project folder:  python3 raw_assets/sprites/make_skimmer_art.py
Needs Pillow. Writes into assets/ (overwriting the old picture):

  assets/sprites/enemies/alien_skimmer.png  3 frames of 48 x 32 side by side:
                                            wings up, wings down, and wings
                                            folded back for a dive (its eye
                                            red). It faces left; the game
                                            mirrors it to face right.
"""

import sys

from PIL import Image, ImageDraw

ROOT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/") + "/"
OUTLINE = (18, 14, 26, 255)
BODY_DARK = (30, 96, 104, 255)
BODY = (52, 150, 150, 255)
BODY_LIGHT = (120, 214, 196, 255)
BELLY = (196, 240, 214, 255)
WING_DARK = (70, 40, 112, 255)
WING = (112, 70, 168, 255)
WING_LIGHT = (160, 120, 214, 255)
GLOW = (110, 250, 220, 255)
EYE = (250, 230, 90, 255)
EYE_RED = (255, 70, 60, 255)
PUPIL = (20, 16, 30, 255)
W, H = 48, 32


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


def wing(draw, tip, root_a, root_b):
    """The near wing: a triangle from two points on the back out to the tip,
    with a lighter leading edge and two glowing spots."""
    draw.polygon([root_a, tip, root_b], fill=WING)
    draw.line([root_a, tip], fill=WING_LIGHT)
    # A darker band along the trailing edge.
    draw.line([(root_b[0] - 1, root_b[1]), tip], fill=WING_DARK)
    for t in (0.45, 0.7):
        x = round(root_a[0] + (tip[0] - root_a[0]) * t + (root_b[0] - root_a[0]) * 0.25)
        y = round(root_a[1] + (tip[1] - root_a[1]) * t)
        draw.point((x, y), fill=GLOW)


def body(draw, img, diving):
    # Tail: a thin whip trailing to the right, with a glowing tip.
    for x in range(29, 45):
        y = 16 + round((x - 29) * 0.12) + (1 if (x // 4) % 2 else 0)
        draw.point((x, y), fill=BODY_DARK)
    draw.point((45, 18), fill=GLOW)
    draw.point((44, 18), fill=GLOW)
    # Body: a flat, rounded shape, light on top and pale underneath.
    draw.ellipse([12, 10, 32, 20], fill=BODY)
    draw.ellipse([14, 10, 30, 14], fill=BODY_LIGHT)
    draw.ellipse([15, 16, 30, 20], fill=BELLY)
    # Two little feelers at the front.
    draw.line([(13, 13), (9, 11)], fill=BODY_DARK)
    draw.line([(13, 16), (9, 17)], fill=BODY_DARK)
    # The one big eye near the front.
    draw.rectangle([15, 12, 18, 15], fill=EYE_RED if diving else EYE)
    img.putpixel((16, 13), PUPIL)
    img.putpixel((16, 14), PUPIL)
    img.putpixel((18, 12), (255, 255, 255, 255))


def draw_frame(frame):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    diving = frame == 2
    if frame == 0:
        wing(draw, (29, 1), (15, 12), (31, 12))     # raised
    elif frame == 1:
        wing(draw, (30, 30), (15, 17), (31, 17))    # lowered
    else:
        wing(draw, (40, 9), (17, 12), (28, 15))     # folded back
    body(draw, img, diving)
    if frame == 0:
        # The far wing peeks out under the body.
        draw.polygon([(19, 19), (23, 25), (26, 19)], fill=WING_DARK)
    elif frame == 1:
        draw.polygon([(19, 10), (22, 5), (26, 10)], fill=WING_DARK)
    outline(img)
    return img


def main():
    sheet = Image.new("RGBA", (W * 3, H), (0, 0, 0, 0))
    for i in range(3):
        sheet.paste(draw_frame(i), (i * W, 0))
    sheet.save(ROOT + "assets/sprites/enemies/alien_skimmer.png")
    print("Wrote alien_skimmer.png")


if __name__ == "__main__":
    main()
