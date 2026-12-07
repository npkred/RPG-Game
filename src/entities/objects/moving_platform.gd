@tool
class_name MovingPlatform
extends AnimatableBody2D
## A wooden lift for side-view rooms. It rides back and forth between where it
## is placed and that spot plus Travel, waiting a moment at each end. The hero
## stands on it and rides along, and can jump up through it from below, like a
## plank. Its position is the middle of its top edge. In the editor a line
## shows where it goes.

## Where it rides to, from where it is placed (pixels). (160, 0): five tiles
## to the right; (0, -160): five tiles up.
@export var travel: Vector2 = Vector2(160, 0):
	set(value):
		travel = value
		queue_redraw()
## Seconds for one ride from one end to the other.
@export var trip_time: float = 2.5
## Seconds it waits at each end.
@export var wait_time: float = 0.8
## Where in its round it starts, from 0 to 1 (0.5: at the far end). Lifts
## next to each other can be set apart with it.
@export_range(0.0, 1.0) var start_offset: float = 0.0

var _start: Vector2 = Vector2.ZERO
var _time: float = 0.0


func _ready() -> void:
	_start = position
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	_time = start_offset * round_time()
	position = _start + travel * progress()


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, round_time())
	position = _start + travel * progress()


## How far along it is: 0 where it was placed, 1 at the far end.
func progress() -> float:
	var t := _time
	if t < wait_time:
		return 0.0
	t -= wait_time
	if t < trip_time:
		return smoothstep(0.0, 1.0, t / trip_time)
	t -= trip_time
	if t < wait_time:
		return 1.0
	t -= wait_time
	return 1.0 - smoothstep(0.0, 1.0, t / trip_time)


## Seconds for a whole round: there, wait, back, wait.
func round_time() -> float:
	return 2.0 * (trip_time + wait_time)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_line(Vector2.ZERO, travel, Color(1, 0.8, 0.3, 0.8), 1.0)
	draw_rect(Rect2(travel - Vector2(32, 0), Vector2(64, 8)), Color(1, 0.8, 0.3, 0.5), false)
