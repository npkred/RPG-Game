"""Draws the detailed hero: assets/sprites/player/hero_*.png (14 strips).

Run it from the project folder:  python3 raw_assets/sprites/make_hero_detail.py

The hero's poses come from the owner's drawing (hero_master.png): the plain
strips in raw_assets/sprites/hero_plain/ hold every frame, in flat colours
(two greys for the armour, two blues for the hair, two skin colours). This
script keeps every pose and outline exactly as drawn and adds the detail:

- the silver armour gets five shades of polished metal: every plate (the
  parts between the drawn lines) is lit from the top left, bright on that
  side and dark on the other, with a small shine near its top corner and a
  cool reflected light along its shadowed edge;
- the lines drawn inside the armour and the hair become dark steel and dark
  blue instead of black, so the plates look fitted together; the outline
  round the whole hero stays black, so Hydra stands out everywhere;
- the boots become blue steel, with gold bands where the drawn lines cross
  them;
- the hair gets bright streaks along the top of its spikes and deep shade
  underneath; the face gets a shadow under the fringe;
- the far arm and leg (side views) are shaded darker than the near ones.

Then hero_gear.py (next to this script) paints Hydra's gear from the
owner's second sketch over it: a dark gunmetal plate over the shoulders,
striped chest vents, diamonds on the arms, dark gloves and bracers, dark eyes
with slash marks on the cheeks, and the sword as a plain steel blade with a
dark crossguard and a blue gem. The bow and anything else keeps its own
colours. Each strip is a row of 120 x 96 frames, as hero_frames.tres expects.
To change a pose, redraw it in the plain strip (flat colours, the same frame
size) and run the script again.
"""

from pathlib import Path

from PIL import Image

import hero_gear

PLAIN = Path("raw_assets/sprites/hero_plain")
OUT = Path("assets/sprites/player")
FRAME = 120

OUTLINE = (6, 6, 8, 255)
# The plain strips' colours.
ARMOUR = (179, 185, 209, 255)
ARMOUR_SHADE = (139, 147, 175, 255)
ARMOUR_FAR = (106, 113, 142, 255)
HAIR = (40, 92, 196, 255)
HAIR_SHADE = (20, 52, 100, 255)
SKIN = (244, 210, 156, 255)
SKIN_SHADE = (219, 164, 99, 255)

# The new shades, from the brightest.
METAL = [(238, 242, 252), (210, 216, 234), (182, 189, 212), (152, 160, 188), (120, 128, 160),
         (88, 94, 128)]
BOOT = [(150, 170, 222), (116, 138, 200), (88, 108, 170), (64, 80, 136), (44, 54, 100),
        (30, 36, 72)]
GOLD = [(255, 236, 150), (246, 206, 96), (214, 166, 58), (176, 124, 40), (136, 90, 30),
        (100, 64, 24)]
HAIR_SHADES = [(120, 182, 255), (72, 136, 232), (44, 96, 200), (28, 66, 148), (16, 40, 96)]
SKIN_SHADES = [(255, 232, 192), (246, 212, 160), (222, 168, 106), (180, 120, 76)]
REFLECTED = (150, 172, 220)
METAL_LINE = (54, 58, 88)
HAIR_LINE = (10, 24, 60)

# How the light falls: how much the left-right place on a plate counts
# against the top-bottom place.
ACROSS = 0.62
# A boot is a plate of at most this many pixels starting at most this many
# rows above the hero's lowest pixel.
BOOT_SIZE = 60
BOOT_REACH = 17


def material(pixel: tuple[int, int, int, int]) -> str:
    """What a plain pixel is: armour, hair, skin, outline, other or empty."""
    if pixel[3] == 0:
        return ""
    if pixel in (ARMOUR, ARMOUR_SHADE, ARMOUR_FAR):
        return "armour"
    if pixel in (HAIR, HAIR_SHADE):
        return "hair"
    if pixel in (SKIN, SKIN_SHADE):
        return "skin"
    if pixel == OUTLINE:
        return "outline"
    return "other"


class Frame:
    """One plain frame, read once, with helpers to look around a pixel."""

    def __init__(self, image: Image.Image) -> None:
        self.width, self.height = image.size
        self.pixels = image.load()
        self.kinds = [[material(self.pixels[x, y]) for y in range(self.height)]
                      for x in range(self.width)]

    def kind(self, x: int, y: int) -> str:
        if 0 <= x < self.width and 0 <= y < self.height:
            return self.kinds[x][y]
        return ""

    def run(self, x: int, y: int, dx: int, dy: int) -> int:
        """How many pixels of the same kind there are from x, y that way."""
        kind = self.kinds[x][y]
        count = 0
        while self.kind(x, y) == kind:
            count += 1
            x += dx
            y += dy
        return count

    def boots(self) -> set[tuple[int, int]]:
        """The armour plates low down on the legs: the boots."""
        filled = [(x, y) for x in range(self.width) for y in range(self.height)
                  if self.kinds[x][y]]
        if not filled:
            return set()
        lowest = max(y for _, y in filled)
        found: set[tuple[int, int]] = set()
        seen: set[tuple[int, int]] = set()
        for start in filled:
            if start in seen or self.kind(*start) != "armour":
                continue
            plate = []
            todo = [start]
            seen.add(start)
            while todo:
                x, y = todo.pop()
                plate.append((x, y))
                for spot in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if spot not in seen and self.kind(*spot) == "armour":
                        seen.add(spot)
                        todo.append(spot)
            top = min(y for _, y in plate)
            if top >= lowest - BOOT_REACH and len(plate) <= BOOT_SIZE:
                found.update(plate)
        return found


def detailed(plain: Image.Image, view: str = "", action: str = "") -> Image.Image:
    """The detailed frame; with a view (down, up or side) and an action
    (idle, walk, attack ...) also Hydra's gear (hero_gear.py)."""
    frame = Frame(plain)
    out = plain.copy()
    boots = frame.boots()
    for y in range(frame.height):
        for x in range(frame.width):
            kind = frame.kinds[x][y]
            if kind in ("armour", "hair", "skin"):
                colour = shaded(frame, x, y, (x, y) in boots, (x, y - 1) in boots)
                out.putpixel((x, y), colour + (255,))
            elif kind == "outline":
                line = inner_line(frame, x, y)
                if line is not None:
                    out.putpixel((x, y), line + (255,))
    if view:
        hero_gear.apply(frame, out, view, action)
    return out


def shaded(frame: Frame, x: int, y: int, boot: bool, boot_above: bool) -> tuple[int, int, int]:
    """The new colour of an armour, hair or skin pixel."""
    pixel = frame.pixels[x, y]
    kind = frame.kinds[x][y]
    left, right = frame.run(x, y, -1, 0), frame.run(x, y, 1, 0)
    up, down = frame.run(x, y, 0, -1), frame.run(x, y, 0, 1)
    # Where the pixel is on its plate: 0 at the lit edge, 1 at the far edge.
    across = (left - 0.5) / (left + right - 1) if left + right > 2 else 0.5
    along = (up - 0.5) / (up + down - 1) if up + down > 2 else 0.5
    dark = ACROSS * across + (1.0 - ACROSS) * along
    if kind == "armour":
        step = 0 if dark < 0.12 else 1 if dark < 0.32 else 2 if dark < 0.62 else 3
        if dark >= 0.85:
            step = 4
        if pixel == ARMOUR_SHADE:
            step = min(5, step + 2)
        elif pixel == ARMOUR_FAR:
            step = min(5, step + 3)
        elif left == 2 and up in (2, 3) and right >= 4:
            step = 0
        if boot:
            if not boot_above and frame.kind(x, y - 1) == "outline":
                return GOLD[step]
            return BOOT[step]
        if right == 1 and dark > 0.7 and left >= 3:
            return REFLECTED
        return METAL[step]
    if kind == "hair":
        step = 0 if dark < 0.15 else 1 if dark < 0.4 else 2 if dark < 0.75 else 3
        if pixel == HAIR_SHADE:
            step = min(4, step + 2)
        return HAIR_SHADES[step]
    step = 0 if dark < 0.15 else 1 if dark < 0.7 else 2
    if pixel == SKIN_SHADE:
        step = min(3, step + 1)
    elif frame.kind(x, y - 1) in ("hair", "outline"):
        step = 2
    return SKIN_SHADES[step]


def inner_line(frame: Frame, x: int, y: int) -> tuple[int, int, int] | None:
    """A softer colour for a line drawn inside the armour or the hair, or
    None to keep it black (the outline round the hero, the face, the
    weapons)."""
    beside = []
    for spot in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        kind = frame.kind(*spot)
        if kind == "":
            return None
        if kind != "outline":
            beside.append(kind)
    if not beside:
        return None
    if all(kind == "armour" for kind in beside):
        return METAL_LINE
    if all(kind == "hair" for kind in beside):
        return HAIR_LINE
    return None


def main() -> None:
    for path in sorted(PLAIN.glob("hero_*.png")):
        _, action, view = path.stem.split("_")
        strip = Image.open(path).convert("RGBA")
        result = Image.new("RGBA", strip.size, (0, 0, 0, 0))
        for left in range(0, strip.width, FRAME):
            frame = strip.crop((left, 0, left + FRAME, strip.height))
            result.paste(detailed(frame, view, action), (left, 0))
        result.save(OUT / path.name)
        print("wrote", OUT / path.name)


if __name__ == "__main__":
    main()
