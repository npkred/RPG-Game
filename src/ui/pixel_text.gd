@tool
class_name PixelText
extends Node2D
## Draws text with the small pixel font in assets/fonts/pixel_font_5x7.png.
##
## The font has capital letters, digits and common signs. Small letters are
## shown as capitals; anything else is shown as "?".

const FONT: Texture2D = preload("res://assets/fonts/pixel_font_5x7.png")
## Size of one character cell in the font picture.
const CELL := Vector2(6, 8)
const LINE_HEIGHT := 9
const FIRST_CODE := 32
const LAST_CODE := 95
const QUESTION_MARK := 63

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
## Draws a dark copy one pixel lower right, so text is readable everywhere.
@export var shadow: bool = true:
	set(value):
		shadow = value
		queue_redraw()


## Width and height of the text in pixels.
func get_text_size() -> Vector2:
	var lines := text.split("\n")
	var widest := 0
	for line: String in lines:
		widest = maxi(widest, line.length())
	return Vector2(widest * CELL.x, lines.size() * LINE_HEIGHT)


func _draw() -> void:
	var lines := text.to_upper().split("\n")
	var y := 0.0
	if centered:
		y = -roundf(lines.size() * LINE_HEIGHT * 0.5)
	for line: String in lines:
		var x := 0.0
		if centered:
			x = -roundf(line.length() * CELL.x * 0.5)
		for i: int in line.length():
			_draw_char(line.unicode_at(i), Vector2(x, y))
			x += CELL.x
		y += LINE_HEIGHT


func _draw_char(code: int, where: Vector2) -> void:
	if code == 32:
		return
	if code < FIRST_CODE or code > LAST_CODE:
		code = QUESTION_MARK
	var index := code - FIRST_CODE
	# 16 characters per row in the font picture.
	var source := Rect2(Vector2(index % 16, index >> 4) * CELL, CELL)
	if shadow:
		draw_texture_rect_region(
			FONT, Rect2(where + Vector2.ONE, CELL), source, Color(0, 0, 0, 0.85)
		)
	draw_texture_rect_region(FONT, Rect2(where, CELL), source, color)
