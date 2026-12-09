class_name ScreenPage
extends Node2D
## One page of the HERO screen (src/ui/menus/hero_screen.gd): HERO, ITEMS,
## UPGRADES, QUESTS, FISH, CREATURES or FEATS. A page draws itself and lists
## its spots: the boxes the player can point at with the mouse or move to
## with the arrow keys. The screen draws the frame round the spot in focus
## and the tip that tells about it, so every page works the same way.
##
## A page fills in the functions marked "A page fills this in". A tip is a
## Dictionary: "icon" (Texture2D, may be missing), "title", "text", "hint"
## (what Enter or a click does, may be empty) and "color" (the title's);
## "icon_zoom" (how big the icon is drawn, 2 if missing), "icon_tint"
## (UNKNOWN_TINT for a thing not found yet) and "hint_color" (green if
## missing) may be added.
## The drawing helpers at the bottom keep all pages looking alike.

const BOX_COLOR := Color(0.13, 0.1, 0.22)
const EDGE_COLOR := Color(0.36, 0.3, 0.52)
const DARK_EDGE := Color(0.03, 0.02, 0.07)
const PANEL_COLOR := Color(0.1, 0.07, 0.18)
const GOLD := Color(1.0, 0.82, 0.3)
const GOLD_LIGHT := Color(1.0, 0.95, 0.65)
const GOLD_DARK := Color(0.78, 0.52, 0.14)
const MUTED := Color(0.62, 0.58, 0.78)
const TEXT_COLOR := Color(0.92, 0.9, 1.0)
const COUNT_COLOR := Color(1.0, 0.95, 0.7)
const GOOD_COLOR := Color(0.55, 1.0, 0.6)
## A thing not found yet is drawn as a dark shape with a "?" on it.
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.85)
const UNKNOWN_MARK := Color(0.7, 0.66, 0.9)
## The icon of a thing not found yet in its tip: only its shape.
const UNKNOWN_TINT := Color(0.3, 0.27, 0.42)
## What step_from() gives when the screen should find the nearest spot.
const FIND_NEAREST := -2
## Words of a tip about something not found yet.
const UNKNOWN_TITLE := "???"
const UNKNOWN_TEXT := "NOT FOUND YET."

## The spot in focus (the screen sets it with set_focus()).
var focused: int = 0
var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


## How many spots the page has. A page fills this in.
func spot_count() -> int:
	return 0


## Where spot number index is on the 320 x 180 grid. A page fills this in.
func spot_rect(_index: int) -> Rect2:
	return Rect2()


## A name for spot number index, such as an item id. A page fills this in.
func spot_id(_index: int) -> StringName:
	return &""


## What the tip says about spot number index. A page fills this in.
func tip(_index: int) -> Dictionary:
	return {}


## Enter or a click on spot number index. Returns true when it did
## something. A page that can do something fills this in.
func use(_index: int) -> bool:
	return false


## What Enter does on this page in a word or two, for the bar of keys (""
## for nothing).
func use_words() -> String:
	return ""


## Reads the game again (the page is shown, or a point was spent). A page
## fills this in when it shows numbers.
func refresh() -> void:
	queue_redraw()


## The spot that moving the focus that way (Vector2.UP, DOWN, LEFT or RIGHT)
## from spot number index goes to: -1 for nowhere, or FIND_NEAREST to let the
## screen take the nearest spot that way. A page whose spots are not all
## shown at once (a list that scrolls) fills this in.
func step_from(_index: int, _direction: Vector2) -> int:
	return FIND_NEAREST


## The mouse wheel over the page: moves a list that is too long to show
## whole one row up (step -1) or down (step 1). Returns false when the page
## has nothing to scroll, so the wheel changes the page instead. A page with
## such a list fills this in.
func scroll(_step: int) -> bool:
	return false


## The spot to start on when the page is opened.
func start_spot() -> int:
	return 0


## Everything the page shows besides its tips (the tests read it).
func shown_text() -> String:
	return ""


## The number of the spot named id, or -1.
func find_spot(id: StringName) -> int:
	for i: int in spot_count():
		if spot_id(i) == id:
			return i
	return -1


## The spot under a point, or -1.
func spot_at(point: Vector2) -> int:
	for i: int in spot_count():
		if spot_rect(i).has_point(point):
			return i
	return -1


## Puts the focus on a spot (the screen calls it).
func set_focus(index: int) -> void:
	focused = clampi(index, 0, maxi(spot_count() - 1, 0))
	queue_redraw()


func _add_text(spot: Vector2, color: Color, words: String = "") -> PixelText:
	var label := PixelText.new()
	label.position = spot
	label.color = color
	label.text = words
	add_child(label)
	return label


# A panel: a dark line round it, a coloured inner edge and gold corner studs.
func _draw_frame(box: Rect2, fill: Color, edge: Color) -> void:
	draw_rect(box.grow(1.0), DARK_EDGE)
	draw_rect(box, fill)
	draw_rect(box.grow(-0.5), edge, false, 1.0)
	draw_rect(
		Rect2(box.position.x + 1, box.position.y + 1, box.size.x - 2, 1), Color(1, 1, 1, 0.06)
	)
	for corner: Vector2 in [
		box.position,
		Vector2(box.end.x - 2, box.position.y),
		Vector2(box.position.x, box.end.y - 2),
		box.end - Vector2(2, 2)
	]:
		draw_rect(Rect2(corner, Vector2(2, 2)), GOLD_DARK)


# A box with a picture in the middle, drawn zoom times as big. One not found
# yet shows only as a dark shape with a "?" in its corner.
func _draw_picture_box(box: Rect2, picture: Texture2D, known: bool, zoom: float = 2.0) -> void:
	draw_rect(box.grow(1.0), DARK_EDGE)
	draw_rect(box, BOX_COLOR if known else BOX_COLOR.darkened(0.35))
	draw_rect(box.grow(-0.5), EDGE_COLOR if known else EDGE_COLOR.darkened(0.4), false, 1.0)
	if picture != null:
		var shown := picture.get_size() * zoom
		var spot := (box.position + (box.size - shown) / 2.0).round()
		draw_texture_rect(
			picture, Rect2(spot, shown), false, Color.WHITE if known else SHADOW_COLOR
		)
	if not known:
		_draw_question(box.position + Vector2(box.size.x - 6, 2))


# A small "?" made of pixels, top left at spot.
func _draw_question(spot: Vector2) -> void:
	for cell: Vector2 in [
		Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(2, 1), Vector2(1, 2), Vector2(1, 4)
	]:
		draw_rect(Rect2(spot + cell, Vector2.ONE), UNKNOWN_MARK)


# A diamond-shaped gem with a light top-left edge.
func _draw_gem(centre: Vector2, radius: float, color: Color, lit: bool) -> void:
	var points := PackedVector2Array(
		[
			centre + Vector2(0, -radius - 0.5),
			centre + Vector2(radius + 0.5, 0),
			centre + Vector2(0, radius + 0.5),
			centre + Vector2(-radius - 0.5, 0),
		]
	)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_colored_polygon(points, color)
	if lit:
		draw_line(points[3], points[0], color.lerp(Color.WHITE, 0.6))
	draw_polyline(outline, DARK_EDGE if lit else EDGE_COLOR.darkened(0.35), 1.0)


# A little arrow pointing right, between two steps (gold when lit).
func _draw_arrow(tip_spot: Vector2, lit: bool) -> void:
	var color := GOLD if lit else EDGE_COLOR.darkened(0.2)
	var shaft := Rect2(tip_spot.x - 7, tip_spot.y - 0.5, 5, 1)
	draw_rect(shaft.grow(1.0), DARK_EDGE)
	draw_rect(shaft, color)
	var head := PackedVector2Array(
		[tip_spot, tip_spot + Vector2(-4, -3.5), tip_spot + Vector2(-4, 3.5)]
	)
	draw_colored_polygon(head, color)
