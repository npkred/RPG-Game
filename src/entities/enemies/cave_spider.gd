class_name CaveSpider
extends Enemy
## A spider that hangs on a silk thread under a ceiling or a ledge in a
## side-view room. When the hero walks underneath, it drops down fast, waits
## a moment, then climbs slowly back up its thread.
##
## Place the node exactly at the underside of the tile it hangs from: that
## point is where the thread is tied.

enum State { HANGING, DROPPING, WAITING, CLIMBING }

## The colour of the thread.
const THREAD_COLOR := Color(0.92, 0.9, 1.0, 0.75)

## How far it drops at most, in pixels (it stops sooner on solid ground).
@export var drop_depth: float = 200.0
@export var drop_speed: float = 320.0
@export var climb_speed: float = 60.0
## It drops when the hero is below it and closer than this sideways.
@export var notice_width: float = 40.0
## Seconds it waits at the bottom, and at the top before it can drop again.
@export var bottom_time: float = 0.8
@export var rest_time: float = 1.0

## What the spider is doing (the tests read it).
var state: State = State.HANGING

var _anchor: Vector2 = Vector2.ZERO
var _timer: float = 0.0
var _age: float = 0.0


func _enemy_ready() -> void:
	_anchor = global_position
	global_position = _anchor + Vector2(0, 8)


func _move(delta: float) -> void:
	_age += delta
	_timer = maxf(_timer - delta, 0.0)
	velocity = Vector2((_anchor.x - global_position.x) * 8.0, 0.0)
	match state:
		State.HANGING:
			velocity.y = (_anchor.y + 8.0 + sin(_age * 2.5) * 3.0 - global_position.y) * 4.0
			if _timer <= 0.0 and _hero_below():
				state = State.DROPPING
		State.DROPPING:
			velocity.y = drop_speed
		State.WAITING:
			if _timer <= 0.0:
				state = State.CLIMBING
		State.CLIMBING:
			velocity.y = -climb_speed
			if global_position.y <= _anchor.y + 8.0:
				state = State.HANGING
				_timer = rest_time
	move_and_slide()
	var depth := global_position.y - _anchor.y
	if state == State.DROPPING and (depth >= drop_depth or get_slide_collision_count() > 0):
		state = State.WAITING
		_timer = bottom_time
	var moving := state == State.DROPPING or state == State.CLIMBING
	_sprite.frame = int(_age * (10.0 if moving else 3.0)) % 2
	queue_redraw()


func _draw() -> void:
	if is_harmful():
		draw_line(to_local(_anchor), Vector2(0, 2), THREAD_COLOR, 1.0)


func _hero_below() -> bool:
	var hero := find_player()
	if hero == null:
		return false
	var offset := hero.global_position - global_position
	return absf(offset.x) < notice_width and offset.y > 0.0 and offset.y < drop_depth + 70.0
