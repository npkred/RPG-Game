class_name InfoTip
extends Node2D
## The tip of the HERO screen (src/ui/menus/hero_screen.gd): a box with a
## picture, a name, a few lines about the thing in focus, and in green what
## Enter or a click does with it. It sits next to the box it tells about
## (below it when there is room, else above, else beside it) with a little
## arrow pointing at that box, and never leaves the screen. The tips over
## things in a room (src/ui/hud/world_tip.gd) use it too.

## The most letters in a line of the tip.
const LINE_LETTERS := 32
## Space round the inside of the box.
const PAD := 4.0
## The tip stays between the tabs and the bar of keys, and this far from
## the box it tells about.
const TOP := 25.0
const BOTTOM := 166.0
const GAP := 5.0
const ICON_ZOOM := 2.0
const FILL := Color(0.05, 0.035, 0.1, 0.97)
const EDGE := Color(1.0, 0.82, 0.3)
const DARK_EDGE := Color(0.02, 0.01, 0.05)
const TEXT_COLOR := Color(0.92, 0.9, 1.0)
const HINT_COLOR := Color(0.55, 1.0, 0.6)

## True: above the box it tells about when there is room (before below).
var above_first: bool = false

var _box := Rect2()
var _anchor := Rect2()
## Where the arrow is: 0 below the box it tells about, 1 above, 2 right of
## it, 3 left of it.
var _side: int = 0
var _icon: Texture2D = null
var _icon_zoom: float = ICON_ZOOM
var _icon_tint := Color.WHITE
## The words of the tip before they were cut into lines.
var _words: String = ""
var _title := PixelText.new()
var _text := PixelText.new()
var _hint := PixelText.new()


func _ready() -> void:
	for label: PixelText in [_title, _text, _hint]:
		add_child(label)
	_text.color = TEXT_COLOR
	_hint.color = HINT_COLOR
	visible = false


## Shows a tip (see src/ui/menus/screen_page.gd) next to anchor.
func show_tip(anchor: Rect2, tip: Dictionary) -> void:
	if tip.is_empty():
		hide_tip()
		return
	_anchor = anchor
	_icon = tip.get("icon", null) as Texture2D
	_icon_zoom = float(tip.get("icon_zoom", ICON_ZOOM))
	_icon_tint = tip.get("icon_tint", Color.WHITE)
	_title.text = str(tip.get("title", ""))
	_title.color = tip.get("color", EDGE)
	_words = str(tip.get("text", ""))
	_text.text = Journal.wrap(_words, LINE_LETTERS)
	var hint := str(tip.get("hint", ""))
	_hint.text = "> " + hint if hint != "" else ""
	_hint.color = tip.get("hint_color", HINT_COLOR)
	_lay_out()
	visible = true
	queue_redraw()


func hide_tip() -> void:
	visible = false


## The words of the tip: the name, the words (not cut into lines) and the
## hint, each on a line of its own (the tests read them).
func shown_text() -> String:
	if not visible:
		return ""
	var parts := PackedStringArray([_title.text, _words])
	if _hint.text != "":
		parts.append(_hint.text)
	return "\n".join(parts)


## Where the box of the tip is now.
func get_box() -> Rect2:
	return _box


func _lay_out() -> void:
	var icon_size := Vector2.ZERO
	if _icon != null:
		icon_size = (_icon.get_size() * _icon_zoom).round()
	var head_height := maxf(icon_size.y, 9.0)
	var title_size := _title.get_text_size()
	var head_width := icon_size.x + (4.0 if _icon != null else 0.0) + title_size.x
	var text_size := _text.get_text_size() if _text.text != "" else Vector2.ZERO
	var hint_size := _hint.get_text_size() if _hint.text != "" else Vector2.ZERO
	var width := maxf(maxf(head_width, text_size.x), maxf(hint_size.x, 60.0)) + PAD * 2.0
	var height := PAD * 2.0 + head_height
	if text_size.y > 0.0:
		height += 3.0 + text_size.y
	if hint_size.y > 0.0:
		height += 2.0 + hint_size.y
	var size := Vector2(roundf(width), roundf(height))
	_box = Rect2(_place(size), size)
	var inside := _box.position + Vector2(PAD, PAD)
	var title_x := inside.x + icon_size.x + (4.0 if _icon != null else 0.0)
	_title.position = Vector2(title_x, inside.y + roundf((head_height - 8.0) / 2.0))
	var y := inside.y + head_height + 3.0
	_text.position = Vector2(inside.x, y)
	y += text_size.y + (2.0 if text_size.y > 0.0 else 0.0)
	_hint.position = Vector2(inside.x, y)


# Below the anchor when there is room, else above (above first with Above
# First), else to its right, else to its left; always inside the screen.
func _place(size: Vector2) -> Vector2:
	var x := clampf(_anchor.get_center().x - size.x / 2.0, 3.0, 317.0 - size.x)
	var above_fits := _anchor.position.y - GAP - size.y >= TOP
	if _anchor.end.y + GAP + size.y <= BOTTOM and not (above_first and above_fits):
		_side = 0
		return Vector2(x, _anchor.end.y + GAP).round()
	if above_fits:
		_side = 1
		return Vector2(x, _anchor.position.y - GAP - size.y).round()
	var y := clampf(_anchor.get_center().y - size.y / 2.0, TOP, BOTTOM - size.y)
	if _anchor.end.x + GAP + size.x <= 317.0:
		_side = 2
		return Vector2(_anchor.end.x + GAP, y).round()
	_side = 3
	return Vector2(maxf(_anchor.position.x - GAP - size.x, 3.0), y).round()


func _draw() -> void:
	draw_rect(_box.grow(2.0), Color(0, 0, 0, 0.35))
	draw_rect(_box.grow(1.0), DARK_EDGE)
	draw_rect(_box, FILL)
	draw_rect(_box.grow(-0.5), EDGE, false, 1.0)
	_draw_pointer()
	if _icon != null:
		var spot := _box.position + Vector2(PAD, PAD)
		var size := (_icon.get_size() * _icon_zoom).round()
		draw_texture_rect(_icon, Rect2(spot, size), false, _icon_tint)


# The little arrow from the box of the tip to the box it tells about.
func _draw_pointer() -> void:
	var centre := _anchor.get_center()
	var points := PackedVector2Array()
	match _side:
		0:
			var x := clampf(centre.x, _box.position.x + 6, _box.end.x - 6)
			points = PackedVector2Array(
				[Vector2(x - 4, _box.position.y), Vector2(x + 4, _box.position.y)]
			)
			points.append(Vector2(x, _box.position.y - 4))
		1:
			var x := clampf(centre.x, _box.position.x + 6, _box.end.x - 6)
			points = PackedVector2Array([Vector2(x - 4, _box.end.y), Vector2(x + 4, _box.end.y)])
			points.append(Vector2(x, _box.end.y + 4))
		2:
			var y := clampf(centre.y, _box.position.y + 6, _box.end.y - 6)
			points = PackedVector2Array(
				[Vector2(_box.position.x, y - 4), Vector2(_box.position.x, y + 4)]
			)
			points.append(Vector2(_box.position.x - 4, y))
		_:
			var y := clampf(centre.y, _box.position.y + 6, _box.end.y - 6)
			points = PackedVector2Array([Vector2(_box.end.x, y - 4), Vector2(_box.end.x, y + 4)])
			points.append(Vector2(_box.end.x + 4, y))
	draw_colored_polygon(points, EDGE)
