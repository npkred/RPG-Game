"""Hydra's gear from the owner's sketch, painted over the detailed hero by
make_hero_detail.py (it is not run on its own).

What it adds to every frame, found from the shape of the plain drawing:

- a dark gunmetal plate over the shoulders and the top of the chest, its
  lower edge pointing down in the middle like a V (front and back views), or
  over the shoulder (side views);
- two striped vents on the chest, slanting in towards the waist (front
  view only);
- small dark diamonds on the upper arms and forearms (front and back views,
  standing and walking);
- dark gloves on the hands, and a dark bracer band on each wrist;
- dark eyes and two slash marks on the cheeks;
- the sword (only in the swinging frames) as a plain steel blade with a dark
  line down its middle (the fuller) and a dark crossguard with a blue gem.

The hero's pose and outline are not changed: only colours inside the hero
are. To move something, change the numbers here and run
make_hero_detail.py again.
"""

from math import hypot

from PIL import Image

# The colours the detail pass gives the armour, from the brightest, and the
# line between plates (these match make_hero_detail.py).
METAL = [(238, 242, 252), (210, 216, 234), (182, 189, 212), (152, 160, 188), (120, 128, 160),
         (88, 94, 128)]
REFLECTED = (150, 172, 220)
METAL_LINE = (54, 58, 88)

# Dark gunmetal, the same steps as METAL.
GUNMETAL = [(142, 148, 182), (118, 124, 158), (98, 102, 136), (80, 84, 114), (64, 66, 94),
            (50, 52, 76)]
GUNMETAL_LINE = (30, 30, 46)
# Dark leather for the gloves.
GLOVE = [(122, 114, 136), (98, 90, 112), (78, 72, 94), (62, 56, 78), (48, 44, 62), (38, 34, 50)]
VENT_SLAT = (48, 50, 72)
VENT_GAP = (124, 130, 164)
DIAMOND = (62, 64, 92)
EYE = (20, 14, 30)
MARK = (92, 46, 66)

# The sword's old colours and their new ones.
BLADE_LIGHT = (166, 252, 219)
BLADE_WHITE = (218, 224, 234)
BLADE_TEAL = (32, 214, 199)
BLADE_DARK = (109, 117, 141)
GUARD_LIGHT = (255, 252, 64)
GUARD_DARK = (184, 130, 22)
SWORD = {
    BLADE_WHITE: (204, 212, 230),
    BLADE_TEAL: (92, 100, 134),
    BLADE_DARK: (140, 148, 176),
    GUARD_LIGHT: (116, 120, 152),
    GUARD_DARK: (56, 58, 84),
}
STEEL_EDGE = (242, 246, 253)
FULLER = (92, 100, 134)
GEM = (110, 222, 255)
GEM_DARK = (40, 118, 214)

# Where things go, in pixels from the top of the shoulders (shoulder_y).
YOKE_DEEP = 8  # how far the plate reaches down in the middle of the chest
YOKE_SIDE = 5  # ... at the sides of the chest
YOKE_CAP = 6  # ... on the shoulder caps
VENT_TOP = 10
VENT_ROWS = 8


def apply(frame, out: Image.Image, view: str, action: str) -> None:
    """Paints the gear on out (the detailed frame). frame is the plain
    frame (make_hero_detail.Frame); view is down, up or side; action is the
    strip's action (idle, walk, attack ...)."""
    marks = Landmarks(frame)
    if marks.shoulder_y is None:
        return
    pixels = out.load()
    hands = _hands(frame, marks, view, action)
    _yoke(frame, pixels, marks, view, hands)
    if view == "down":
        _vents(frame, pixels, marks)
    if view in ("down", "up") and action in ("idle", "walk"):
        _diamonds(frame, pixels, marks)
    _gloves(frame, pixels, hands)
    if action == "attack":
        _sword(frame, pixels)
    _face(frame, pixels, marks, view)


class Landmarks:
    """Where the neck and the shoulders are in one frame."""

    def __init__(self, frame) -> None:
        skin = [(x, y) for x in range(frame.width) for y in range(frame.height)
                if frame.kinds[x][y] == "skin"]
        self.shoulder_y = None
        if not skin:
            return
        self.face_top = min(y for _, y in skin)
        self.face_bottom = max(y for _, y in skin)
        low = [x for x, y in skin if y == self.face_bottom]
        self.cx = round(sum(low) / len(low))
        tops = [y for x in range(self.cx - 7, self.cx + 8) for y in range(frame.height)
                if frame.kind(x, y) == "armour" and y >= self.face_bottom - 3]
        if tops:
            self.shoulder_y = min(tops)
        armour = [y for x in range(frame.width) for y in range(frame.height)
                  if frame.kinds[x][y] == "armour"]
        self.lowest = max(armour) if armour else frame.height


def _step(colour: tuple[int, int, int]) -> int:
    """Which METAL step a detailed armour colour is (3 for the reflected
    light, -1 for anything else)."""
    if colour in METAL:
        return METAL.index(colour)
    if colour == REFLECTED:
        return 3
    return -1


def _recolour(pixels, x: int, y: int, ramp: list, line: tuple | None = None) -> None:
    colour = pixels[x, y][:3]
    step = _step(colour)
    if step >= 0:
        pixels[x, y] = ramp[step] + (255,)
    elif line is not None and colour == METAL_LINE:
        pixels[x, y] = line + (255,)


def _yoke(frame, pixels, marks: Landmarks, view: str, hands: set) -> None:
    top = marks.shoulder_y
    for x in range(frame.width):
        dx = abs(x - marks.cx)
        if view == "side":
            depth = YOKE_CAP if dx <= 8 else -1
        elif dx <= 9:
            depth = max(YOKE_SIDE, YOKE_DEEP - dx // 2) if view == "down" else YOKE_SIDE
        elif dx <= 17:
            depth = YOKE_CAP
        else:
            depth = -1
        for y in range(top, top + depth + 1):
            if (x, y) in hands:
                continue
            kind = frame.kind(x, y)
            if kind == "armour" or kind == "outline":
                _recolour(pixels, x, y, GUNMETAL, GUNMETAL_LINE)


def _vents(frame, pixels, marks: Landmarks) -> None:
    y0 = marks.shoulder_y + VENT_TOP
    for row in range(VENT_ROWS):
        y = y0 + row
        slant = row // 3
        colour = VENT_SLAT if row % 2 == 0 else VENT_GAP
        for side in (-1, 1):
            for k in range(3):
                x = marks.cx + side * (6 - slant - k) - (1 if side > 0 else 0)
                if frame.kind(x, y) == "armour":
                    pixels[x, y] = colour + (255,)


def _runs(frame, y: int) -> list[tuple[int, int]]:
    """The stretches of the hero (anything not empty) along row y."""
    runs = []
    start = None
    for x in range(frame.width + 1):
        filled = x < frame.width and frame.kind(x, y) != ""
        if filled and start is None:
            start = x
        elif not filled and start is not None:
            runs.append((start, x - 1))
            start = None
    return runs


def _arm(frame, marks: Landmarks, side: int) -> dict[int, tuple[int, int]]:
    """The arm on one side (-1 left, 1 right) where it hangs free of the
    body: row -> (first x, last x) of its outer stretch."""
    rows: dict[int, tuple[int, int]] = {}
    for y in range(marks.shoulder_y + 8, min(marks.shoulder_y + 34, frame.height)):
        runs = _runs(frame, y)
        if len(runs) < 2:
            continue
        run = runs[0] if side < 0 else runs[-1]
        near = run[1] if side < 0 else run[0]
        if side * (near - marks.cx) > 7 and run[1] - run[0] <= 11:
            rows[y] = run
    return rows


def _hands(frame, marks: Landmarks, view: str, action: str) -> set:
    """The armour pixels of the hands, as (x, y)."""
    found: set[tuple[int, int]] = set()
    if view in ("down", "up"):
        for side in (-1, 1):
            rows = _arm(frame, marks, side)
            if len(rows) < 4:
                continue
            bottom = max(y for y in rows if any(
                frame.kind(x, y) == "armour" for x in range(rows[y][0], rows[y][1] + 1)))
            for y, (a, b) in rows.items():
                if y >= bottom - 5:
                    found.update((x, y) for x in range(a, b + 1)
                                 if frame.kind(x, y) == "armour")
    if view == "side" or action in ("shoot", "attack"):
        found.update(_fists(frame, marks, view))
    found.update(_weapon_hand(frame))
    return found


def _plates(frame) -> list[list[tuple[int, int]]]:
    """The armour plates: armour pixels joined up, split by the drawn lines."""
    seen: set[tuple[int, int]] = set()
    plates = []
    for x in range(frame.width):
        for y in range(frame.height):
            if (x, y) in seen or frame.kinds[x][y] != "armour":
                continue
            plate = []
            todo = [(x, y)]
            seen.add((x, y))
            while todo:
                px, py = todo.pop()
                plate.append((px, py))
                for spot in ((px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1)):
                    if spot not in seen and frame.kind(*spot) == "armour":
                        seen.add(spot)
                        todo.append(spot)
            plates.append(plate)
    return plates


def _fists(frame, marks: Landmarks, view: str) -> set:
    """The fists drawn as a small round plate of their own (about 6 or 7
    pixels across: every fist in the side views, and the raised ones in the
    others). In the front and back views, not the tops of the thighs, which
    are plates of the same size just under the middle of the waist."""
    found: set[tuple[int, int]] = set()
    for plate in _plates(frame):
        xs = [x for x, _ in plate]
        ys = [y for _, y in plate]
        w, h = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
        mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
        thigh = view != "side" and abs(mx - marks.cx) <= 7 and my >= marks.shoulder_y + 18
        if (30 <= len(plate) <= 40 and 6 <= w <= 7 and 6 <= h <= 7
                and my <= marks.shoulder_y + 34 and not thigh):
            found.update(plate)
    return found


def _weapon_hand(frame) -> set:
    """The fist round the sword's grip: the armour just behind the guard
    (on the side away from the blade)."""
    guard = [(x, y) for x in range(frame.width) for y in range(frame.height)
             if frame.pixels[x, y][:3] in (GUARD_LIGHT, GUARD_DARK)]
    blade = [(x, y) for x in range(frame.width) for y in range(frame.height)
             if frame.pixels[x, y][:3] in (BLADE_WHITE, BLADE_TEAL, BLADE_LIGHT)]
    if not guard or not blade:
        return set()
    gx = sum(x for x, _ in guard) / len(guard)
    gy = sum(y for _, y in guard) / len(guard)
    bx = sum(x for x, _ in blade) / len(blade) - gx
    by = sum(y for _, y in blade) / len(blade) - gy
    found = set()
    for x in range(int(gx) - 8, int(gx) + 9):
        for y in range(int(gy) - 8, int(gy) + 9):
            if frame.kind(x, y) != "armour":
                continue
            ax, ay = x - gx, y - gy
            if hypot(ax, ay) <= 6.0 and ax * bx + ay * by < 0:
                found.add((x, y))
    return found


def _gloves(frame, pixels, hands: set) -> None:
    for x, y in hands:
        _recolour(pixels, x, y, GLOVE)
    # A bracer: the two rows of armour just above each hand (front and back)
    # or round it where it meets the arm.
    for x, y in hands:
        for dy in (1, 2):
            spot = (x, y - dy)
            if spot not in hands and frame.kind(*spot) == "armour":
                _recolour(pixels, spot[0], spot[1], GUNMETAL)


def _diamonds(frame, pixels, marks: Landmarks) -> None:
    for side in (-1, 1):
        rows = _arm(frame, marks, side)
        for dy in (7, 15):
            y = marks.shoulder_y + dy
            span = rows.get(y)
            if span is None:
                span = _outer_span(frame, y, side)
            if span is None:
                continue
            cx = (span[0] + span[1]) // 2
            for ox, oy in ((0, -1), (-1, 0), (0, 0), (1, 0), (-1, 1), (0, 1), (1, 1), (0, 2)):
                if frame.kind(cx + ox, y + oy) == "armour":
                    pixels[cx + ox, y + oy] = DIAMOND + (255,)


def _outer_span(frame, y: int, side: int) -> tuple[int, int] | None:
    """The outermost plate along row y on one side: from the hero's edge to
    the first drawn line inside it."""
    runs = _runs(frame, y)
    if not runs:
        return None
    start = runs[0][0] if side < 0 else runs[-1][1]
    step = 1 if side < 0 else -1
    x = start + step
    while frame.kind(x, y) == "armour":
        x += step
    a, b = sorted((start + step, x - step))
    if 3 <= b - a + 1 <= 10:
        return a, b
    return None


def _sword(frame, pixels) -> None:
    teal = BLADE_TEAL
    guard = []
    blade = []
    for x in range(frame.width):
        for y in range(frame.height):
            colour = frame.pixels[x, y][:3]
            if colour in (GUARD_LIGHT, GUARD_DARK):
                guard.append((x, y))
            if colour in (BLADE_LIGHT, BLADE_WHITE, BLADE_TEAL):
                blade.append((x, y))
            if colour == BLADE_LIGHT:
                around = [frame.pixels[x + dx, y + dy][:3] for dx, dy in
                          ((1, 0), (-1, 0), (0, 1), (0, -1))
                          if 0 <= x + dx < frame.width and 0 <= y + dy < frame.height]
                if sum(1 for c in around if c == teal) >= 2:
                    new = FULLER
                elif BLADE_DARK in around:
                    new = SWORD[BLADE_DARK]
                else:
                    new = STEEL_EDGE
                pixels[x, y] = new + (255,)
            elif colour in SWORD:
                pixels[x, y] = SWORD[colour] + (255,)
    if guard and blade:
        bx = sum(x for x, _ in blade) / len(blade)
        by = sum(y for _, y in blade) / len(blade)
        gem = min(guard, key=lambda p: hypot(p[0] - bx, p[1] - by))
        pixels[gem] = GEM + (255,)
        for spot in ((gem[0] + 1, gem[1]), (gem[0] - 1, gem[1]), (gem[0], gem[1] + 1),
                     (gem[0], gem[1] - 1)):
            if spot in guard:
                pixels[spot] = GEM_DARK + (255,)
                break


def _face(frame, pixels, marks: Landmarks, view: str) -> None:
    """Dark eyes and slash marks on the cheeks, placed from the face's
    shape: the eyes on the dark line drawn across the face (front), the
    marks below them at the cheeks."""
    if view == "up":
        return
    skin_rows: dict[int, list[int]] = {}
    for x in range(frame.width):
        for y in range(marks.face_top, marks.face_bottom + 1):
            if frame.kinds[x][y] == "skin":
                skin_rows.setdefault(y, []).append(x)
    if view == "down":
        # The eye line: a row of the face with a short black stretch inside
        # it, between skin on both sides.
        for y in sorted(skin_rows):
            xs = skin_rows[y]
            inside = [x for x in range(min(xs), max(xs) + 1) if frame.kind(x, y) == "outline"]
            if 3 <= len(inside) <= 5 and inside[-1] - inside[0] == len(inside) - 1:
                left, right = inside[0], inside[-1]
                for x in range(left + 1, right):
                    pixels[x, y] = METAL_SKIN + (255,)
                pixels[left, y] = EYE + (255,)
                pixels[right, y] = EYE + (255,)
                for x in (left - 1, right + 1):
                    for dy in (1, 2):
                        if frame.kind(x, y + dy) == "skin":
                            pixels[x, y + dy] = MARK + (255,)
                return
    else:
        rows = sorted(skin_rows)
        if len(rows) < 6:
            return
        # Facing right: the eye three pixels in from the tip of the nose, on
        # the fourth row of skin (just under the fringe); the mark on the
        # cheek, below and behind it.
        y = rows[3]
        eye = (max(skin_rows[y]) - 3, y)
        if frame.kind(*eye) == "skin":
            pixels[eye] = EYE + (255,)
        for dy in (2, 3):
            spot = (eye[0] - 2, y + dy)
            if frame.kind(*spot) == "skin":
                pixels[spot] = MARK + (255,)


# The skin colour put between the two eyes, where the old dark line was.
METAL_SKIN = (222, 168, 106)
