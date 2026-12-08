@tool
class_name PixelText
extends Node2D
## Draws text with the game's pixel font, assets/fonts/pixel_font_5x7.png
## (drawn by raw_assets/ui/make_font.py): capital letters, digits and common
## signs, each spaced by its real width. Small letters are shown as
## capitals; anything else is shown as "?".
##
## The letters get a soft shading from top to bottom and, with Shadow on, a
## dark outline with a shadow under it, so text reads well on any background.
## With Big on they are twice as big, with rounded corners: for titles.
## All of it is made from the one font picture when the game starts, so a
## letter redrawn there changes everywhere.

const FONT: Texture2D = preload("res://assets/fonts/pixel_font_5x7.png")
## Size of one character cell in the font picture.
const CELL := Vector2(6, 8)
const LINE_HEIGHT := 9
const BIG_LINE_HEIGHT := 18
const FIRST_CODE := 32
const LAST_CODE := 95
const QUESTION_MARK := 63
const COLUMNS := 16
## Width of a space, and the gap between two letters, in pixels.
const SPACE_WIDTH := 3
const LETTER_GAP := 1
const EDGE_COLOR := Color(0.055, 0.03, 0.095, 0.92)
## How bright each row of a letter is, from the top (the shading).
const SHADE: Array[float] = [1.0, 1.0, 0.96, 0.91, 0.86, 0.81, 0.76, 0.76]
const BIG_SHADE: Array[float] = [
	1.0, 1.0, 1.0, 0.97, 0.94, 0.9, 0.86, 0.82, 0.78, 0.75, 0.72, 0.7, 0.68, 0.66, 0.66, 0.66
]
## Where the outline reaches around each pixel of a letter (the last two:
## the shadow under it).
const EDGE_REACH: Array[Vector2i] = [
	Vector2i(-1, -1),
	Vector2i(0, -1),
	Vector2i(1, -1),
	Vector2i(-1, 0),
	Vector2i(1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1),
	Vector2i(1, 1),
	Vector2i(0, 2),
	Vector2i(1, 2),
]
## Room around a letter for its outline: left and top, right and bottom.
const EDGE_BEFORE := Vector2i(1, 1)
const EDGE_AFTER := Vector2i(1, 2)

## The shaded letters and their outlines, small and big, and the width of
## each letter in pixels (made once, the first time any text is drawn).
static var _fill: Texture2D = null
static var _edge: Texture2D = null
static var _big_fill: Texture2D = null
static var _big_edge: Texture2D = null
static var _widths: PackedInt32Array = PackedInt32Array()
## True when the font picture's pixels could not be read: plain letters.
static var _plain: bool = false

@export_multiline var text: String = "":
	set(value):
		text = value
		queue_redraw()
## On: every line is centred on this node's position.
@export var centered: bool = false:
	set(value):
		centered = value
		queue_redraw()
@export var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Draws a dark outline and shadow round the letters, so text is readable
## everywhere.
@export var shadow: bool = true:
	set(value):
		shadow = value
		queue_redraw()
## On: big letters, twice as tall, for titles.
@export var big: bool = false:
	set(value):
		big = value
		queue_redraw()


## Width and height of the text in pixels.
func get_text_size() -> Vector2:
	_prepare()
	var lines := text.to_upper().split("\n")
	var widest := 0
	for line: String in lines:
		widest = maxi(widest, _line_width(line))
	return Vector2(widest, lines.size() * _line_height())


func _draw() -> void:
	_prepare()
	var lines := text.to_upper().split("\n")
	var y := 0.0
	if centered:
		y = -roundf(lines.size() * _line_height() * 0.5)
	# Where each letter goes, so every outline can be drawn before any letter
	# (an outline never covers the letter beside it).
	var codes := PackedInt32Array()
	var spots := PackedVector2Array()
	for line: String in lines:
		var x := 0.0
		if centered:
			x = -roundf(_line_width(line) * 0.5)
		for i: int in line.length():
			var code := _code_of(line.unicode_at(i))
			if code != FIRST_CODE:
				codes.append(code)
				spots.append(Vector2(x, y))
			x += _advance(code)
		y += _line_height()
	var cell := CELL * (2.0 if big else 1.0)
	if shadow and not _plain:
		var room := Vector2(EDGE_BEFORE + EDGE_AFTER)
		var edges := _big_edge if big else _edge
		for i: int in codes.size():
			var source := Rect2(_cell_spot(codes[i]) * (cell + room), cell + room)
			draw_texture_rect_region(
				edges, Rect2(spots[i] - Vector2(EDGE_BEFORE), cell + room), source, EDGE_COLOR
			)
	var letters := _big_fill if big else _fill
	var source_cell := CELL if _plain else cell
	for i: int in codes.size():
		var source := Rect2(_cell_spot(codes[i]) * source_cell, source_cell)
		draw_texture_rect_region(letters, Rect2(spots[i], cell), source, color)


func _line_height() -> int:
	return BIG_LINE_HEIGHT if big else LINE_HEIGHT


func _line_width(line: String) -> int:
	var width := 0
	for i: int in line.length():
		width += _advance(_code_of(line.unicode_at(i)))
	if width > 0:
		width -= LETTER_GAP * (2 if big else 1)
	return width


# How far the next letter starts after this one.
func _advance(code: int) -> int:
	var size := 2 if big else 1
	if code == FIRST_CODE:
		return SPACE_WIDTH * size
	return (_widths[code - FIRST_CODE] + LETTER_GAP) * size


static func _code_of(character: int) -> int:
	if character < FIRST_CODE or character > LAST_CODE:
		return QUESTION_MARK
	return character


# Column and row of a character's cell in the font picture.
static func _cell_spot(code: int) -> Vector2:
	var index := code - FIRST_CODE
	return Vector2(index % COLUMNS, floori(float(index) / COLUMNS))


# Makes the shaded letters, the outlines, the big letters and the widths
# from the font picture, once.
static func _prepare() -> void:
	if not _widths.is_empty():
		return
	var count := LAST_CODE - FIRST_CODE + 1
	_widths.resize(count)
	var picture := FONT.get_image()
	if picture == null or picture.is_empty():
		# Without the picture's pixels: plain letters, all as wide as a cell.
		_widths.fill(int(CELL.x) - 1)
		_plain = true
		_fill = FONT
		_big_fill = FONT
		return
	picture = picture.duplicate() as Image
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGBA8)
	var big_picture := _doubled(picture)
	for code: int in range(FIRST_CODE, LAST_CODE + 1):
		_widths[code - FIRST_CODE] = _width_in(picture, _cell_spot(code))
	_fill = ImageTexture.create_from_image(_shaded(picture, SHADE))
	_edge = ImageTexture.create_from_image(_outlined(picture, Vector2i(CELL)))
	_big_fill = ImageTexture.create_from_image(_shaded(big_picture, BIG_SHADE))
	_big_edge = ImageTexture.create_from_image(_outlined(big_picture, Vector2i(CELL) * 2))


# How many columns of a cell hold any of the letter.
static func _width_in(picture: Image, spot: Vector2) -> int:
	var corner := Vector2i(spot * CELL)
	var width := 0
	for x: int in int(CELL.x):
		for y: int in int(CELL.y):
			if picture.get_pixel(corner.x + x, corner.y + y).a > 0.5:
				width = x + 1
				break
	return maxi(width, 1)


# A copy with each row of every cell darkened a little more than the one above.
static func _shaded(picture: Image, shade: Array[float]) -> Image:
	var result := picture.duplicate() as Image
	for y: int in result.get_height():
		var bright := shade[y % shade.size()]
		for x: int in result.get_width():
			var pixel := result.get_pixel(x, y)
			if pixel.a > 0.0:
				result.set_pixel(x, y, Color(bright, bright, bright, pixel.a))
	return result


# The outline of every letter, each in a cell with room around it.
static func _outlined(picture: Image, cell: Vector2i) -> Image:
	var room := EDGE_BEFORE + EDGE_AFTER
	var cells := _cell_of(picture.get_width(), picture.get_height(), cell)
	var result := Image.create_empty(
		cells.x * (cell.x + room.x), cells.y * (cell.y + room.y), false, Image.FORMAT_RGBA8
	)
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			if picture.get_pixel(x, y).a <= 0.5:
				continue
			var which := _cell_of(x, y, cell)
			var spot := which * (cell + room) + EDGE_BEFORE + Vector2i(x, y) - which * cell
			for reach: Vector2i in EDGE_REACH:
				result.set_pixelv(spot + reach, Color.WHITE)
	return result


# The picture twice as big, with the corners of the letters rounded off
# (the "Scale2x" way of doubling pixel art).
static func _doubled(picture: Image) -> Image:
	var width := picture.get_width()
	var height := picture.get_height()
	var result := Image.create_empty(width * 2, height * 2, false, Image.FORMAT_RGBA8)
	for y: int in height:
		for x: int in width:
			var home := _cell_of(x, y, Vector2i(CELL))
			var here := _solid(picture, x, y, home)
			var up := _solid(picture, x, y - 1, home)
			var down := _solid(picture, x, y + 1, home)
			var left := _solid(picture, x - 1, y, home)
			var right := _solid(picture, x + 1, y, home)
			var corners: Array[bool] = [
				left if left == up and up != down and left != right else here,
				right if up == right and up != down and left != right else here,
				left if left == down and left != up and down != right else here,
				right if down == right and left != down and up != right else here,
			]
			for i: int in corners.size():
				if corners[i]:
					result.set_pixel(x * 2 + (i & 1), y * 2 + (i >> 1), Color.WHITE)
	return result


# Whether a pixel of a letter is drawn. Pixels outside the cell home count
# as empty, so letters never round towards their neighbours.
static func _solid(picture: Image, x: int, y: int, home: Vector2i) -> bool:
	if x < 0 or y < 0 or x >= picture.get_width() or y >= picture.get_height():
		return false
	if _cell_of(x, y, Vector2i(CELL)) != home:
		return false
	return picture.get_pixel(x, y).a > 0.5


# Which cell (column and row) of size cell holds the pixel at x, y.
static func _cell_of(x: int, y: int, cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(x) / cell.x), floori(float(y) / cell.y))
