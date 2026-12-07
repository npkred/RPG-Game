class_name Portal
extends RoomExit
## A swirling alien portal: a room exit with a picture. Walking into it takes
## the hero to Target Room, like any exit. With Appears After set (the id of a
## boss, chest or door), it stays hidden and shut until that has happened, and
## then opens with a flash.
##
## The swirl is drawn by this script; change its colours below.

## Empty: always open. Otherwise the id it waits for, such as &"horned_brute".
@export var appears_after: StringName = &""
@export var outer_color: Color = Color(0.55, 0.25, 0.85)
@export var inner_color: Color = Color(0.45, 1.0, 0.75)

var _age: float = 0.0
var _open: bool = false
var _grow: float = 0.0


func _ready() -> void:
	super._ready()
	_open = appears_after == &"" or GameState.has_flag(appears_after)
	_grow = 1.0 if _open else 0.0
	visible = _open
	monitoring = _open


func _process(delta: float) -> void:
	_age += delta
	if not _open and GameState.has_flag(appears_after):
		open()
	if _open:
		_grow = minf(_grow + delta * 1.5, 1.0)
		queue_redraw()


## Shows the portal and lets the hero through.
func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	set_deferred(&"monitoring", true)
	Sound.play(&"secret", 0.0)


## True once the portal can be walked through.
func is_open() -> bool:
	return _open


func _draw() -> void:
	var size := _grow * (1.0 + 0.04 * sin(_age * 3.0))
	var centre := Vector2(0, -26)
	# A glow on the ground, then rings that turn, from the outside in.
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 26.0 * size, Color(outer_color, 0.35))
	draw_set_transform(centre, 0.0, Vector2(0.62, 1.0))
	for ring: int in 5:
		var radius := (24.0 - ring * 4.5) * size
		var color := outer_color.lerp(inner_color, ring / 4.0)
		# Every other ring turns the other way.
		var turn := _age * (1.5 + ring * 0.6) * (1.0 if ring % 2 == 0 else -1.0)
		draw_arc(Vector2.ZERO, radius, turn, turn + TAU * 0.8, 24, color, 3.0)
	draw_circle(Vector2.ZERO, 4.0 * size, Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Sparks drifting up.
	for i: int in 6:
		var phase := fmod(_age * 0.8 + i / 6.0, 1.0)
		var x := sin(i * 2.4 + _age) * 14.0 * size
		var spark := Vector2(x, -6.0 - phase * 48.0 * size)
		draw_rect(Rect2(spark.round(), Vector2(2, 2)), Color(inner_color, 1.0 - phase))
