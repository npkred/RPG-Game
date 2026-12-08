@tool
class_name ShipWreck
extends StaticBody2D
## A heap of the mothership's hull that crashed down into the great hall when
## the Overmind fell (docs/STORY.md). It is only there during the escape
## (src/main/ship_escape.gd); at any other time it is gone, unless Escape Only
## is off (the wreck on the shore after the end). It blocks the way like a
## wall, so the hero has to run round it. Size is the heap's width and height
## in pixels, centred on the node; the editor shows it too.

const HULL := Color(0.42, 0.46, 0.58)
const HULL_DARK := Color(0.2, 0.22, 0.3)
const HULL_LIGHT := Color(0.66, 0.7, 0.82)
const GLOW := Color(0.8, 0.4, 1.0)
const FLAMES: Array[Color] = [Color(1.0, 0.85, 0.35), Color(1.0, 0.55, 0.2), Color(0.9, 0.3, 0.15)]

@export var size: Vector2 = Vector2(160, 32):
	set(value):
		size = value
		if is_inside_tree():
			_make_plates()

## On: only there during the escape from the falling ship. Off: always there.
@export var escape_only: bool = true

var _age: float = 0.0
var _plates: Array[PackedVector2Array] = []
var _fires: Array[Vector2] = []


func _ready() -> void:
	if not Engine.is_editor_hint():
		if escape_only and not ShipEscape.is_due():
			queue_free()
			return
		var shape := RectangleShape2D.new()
		shape.size = size
		var collision := CollisionShape2D.new()
		collision.shape = shape
		add_child(collision)
	_make_plates()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


# Bent hull plates leaning on each other across the heap, and a few fires.
func _make_plates() -> void:
	_plates.clear()
	_fires.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(size)) + hash(name)
	var half := size / 2.0
	var x := -half.x
	while x < half.x - 4.0:
		var width := rng.randf_range(18.0, 30.0)
		var right := minf(x + width, half.x)
		var top := -half.y - rng.randf_range(2.0, 12.0)
		var lean := rng.randf_range(-6.0, 6.0)
		var plate := PackedVector2Array(
			[
				Vector2(x + lean, top),
				Vector2(right + lean, top + rng.randf_range(-4.0, 4.0)),
				Vector2(right, half.y - rng.randf_range(0.0, 4.0)),
				Vector2(x, half.y),
			]
		)
		for i: int in plate.size():
			plate[i] = plate[i].round()
		_plates.append(plate)
		if rng.randf() < 0.3:
			_fires.append(Vector2(rng.randf_range(x, right), rng.randf_range(-half.y, 0.0)).round())
		x += width - 4.0
	queue_redraw()


func _draw() -> void:
	var half := size / 2.0
	draw_rect(Rect2(-half.x - 4.0, half.y - 2.0, size.x + 8.0, 8.0), Color(0, 0, 0, 0.35))
	for i: int in _plates.size():
		var plate := _plates[i]
		draw_colored_polygon(plate, HULL if i % 2 == 0 else HULL.darkened(0.15))
		var outline := plate.duplicate()
		outline.append(plate[0])
		draw_polyline(outline, HULL_DARK, 1.0)
		draw_line(plate[0], plate[1], HULL_LIGHT, 1.0)
		var middle := ((plate[0] + plate[2]) / 2.0).round()
		draw_rect(Rect2(middle, Vector2(2, 2)), HULL_DARK)
	# A broken power line glows along the heap.
	var pulse := 0.5 + 0.3 * sin(_age * 5.0)
	draw_line(Vector2(-half.x + 6.0, 2.0), Vector2(half.x - 6.0, -2.0), Color(GLOW, pulse), 1.0)
	for k: int in _fires.size():
		var at := _fires[k]
		for j: int in FLAMES.size():
			var lick := 4.0 - j + sin(_age * 9.0 + k * 1.7 + j) * 1.5
			draw_circle(at + Vector2(0, -j * 2.0), maxf(lick, 1.0), FLAMES[j])
