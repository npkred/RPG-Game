class_name AlienHopper
extends Enemy
## A squat purple alien with strong back legs. It sits still, or hops about a
## little, until the hero comes close. Then it crouches low for a moment (the
## warning) and leaps at the hero. After landing it sits for a moment: the
## best time to strike.
##
## Side-view rooms: real leaps in an arc, pulled down by gravity. Its little
## hops turn back at walls and ledges, but a leap at the hero can carry it
## down from a ledge.
## Top-down rooms: quick hops along the ground towards the hero, with a
## shadow under it.

enum State { REST, CROUCH, LEAP }

const SIT_FRAME := 0
const CROUCH_FRAME := 1
const LEAP_FRAME := 2
## How high a hop seems to rise in top-down rooms (pixels, only drawn).
const TOP_HOP_HEIGHT := 18.0
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.3)
## Side-view rooms: how fast a little hop rises and moves sideways.
const SMALL_HOP_UP := 260.0
const SMALL_HOP_RUN := 60.0
## Seconds in the air before it can land (it leaves the ground first).
const LIFT_OFF_TIME := 0.08

## It notices the hero closer than this many pixels.
@export var notice_distance: float = 250.0
## Seconds it crouches before a leap: the warning.
@export var crouch_time: float = 0.45
## Seconds it sits after landing from a leap.
@export var rest_time: float = 0.9
## Side-view rooms: how fast a leap rises (a hero jump is 480).
@export var leap_speed: float = 400.0
## Side-view rooms: the fastest a leap moves sideways.
@export var max_leap_run: float = 150.0
## Top-down rooms: how fast a hop moves and how long it lasts.
@export var hop_speed: float = 210.0
@export var hop_time: float = 0.4

## What the hopper is doing (the tests read it).
var state: State = State.REST
## How many leaps at the hero it made (the tests read it).
var leaps: int = 0

var _timer: float = 0.0
var _facing: float = -1.0
var _hop_direction: Vector2 = Vector2.ZERO
var _air_time: float = 0.0


func _enemy_ready() -> void:
	_timer = randf_range(0.3, 1.0)


func _draw() -> void:
	if side_view:
		return
	# A flat oval under it: a circle drawn squashed to a third of its height.
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 13.0, SHADOW_COLOR)
	draw_set_transform(Vector2.ZERO)


func _move(delta: float) -> void:
	_timer -= delta
	if side_view:
		_move_side(delta)
	else:
		_move_top()
	_sprite.flip_h = _facing > 0.0
	match state:
		State.REST:
			_sprite.frame = SIT_FRAME
		State.CROUCH:
			_sprite.frame = CROUCH_FRAME
		State.LEAP:
			_sprite.frame = LEAP_FRAME


func _on_hit(_kind: StringName) -> void:
	# A hit while it crouches spoils the leap.
	if state == State.CROUCH:
		_rest(rest_time)


func _move_side(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	match state:
		State.REST:
			if is_on_floor():
				velocity.x = 0.0
				if _timer <= 0.0:
					_choose()
		State.CROUCH:
			velocity.x = 0.0
			if _timer <= 0.0:
				_leap_side()
		State.LEAP:
			_air_time += delta
			if is_on_floor() and _air_time > LIFT_OFF_TIME:
				_rest(rest_time)
	move_and_slide()


func _move_top() -> void:
	match state:
		State.REST:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				_choose()
		State.CROUCH:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				state = State.LEAP
				_timer = hop_time
				velocity = _hop_direction * hop_speed
				leaps += 1
				Sound.play(&"hop", 0.1)
		State.LEAP:
			velocity = _hop_direction * hop_speed
			if _timer <= 0.0:
				_rest(rest_time)
	move_and_slide()
	var lift := 0.0
	if state == State.LEAP:
		lift = sin(PI * clampf(1.0 - _timer / hop_time, 0.0, 1.0)) * TOP_HOP_HEIGHT
	_sprite.position.y = -lift
	queue_redraw()


# Sitting is over: crouch to leap at the hero when they are near, otherwise
# hop about a little.
func _choose() -> void:
	var hero := find_player()
	var near := hero != null and global_position.distance_to(hero.global_position) < notice_distance
	if near:
		var offset := hero.global_position - global_position
		if absf(offset.x) > 2.0:
			_facing = signf(offset.x)
		_hop_direction = offset.normalized()
		state = State.CROUCH
		_timer = crouch_time
		return
	if randf() < 0.3:
		_facing = -_facing
	if side_view:
		_small_hop_side()
	else:
		# Slower than a hop at the hero.
		_hop_direction = Vector2(_facing, randf_range(-0.6, 0.6)).normalized() * 0.4
		state = State.LEAP
		_timer = hop_time


func _leap_side() -> void:
	# Fast enough sideways to come down where the hero stands, if it can.
	var run := _facing * max_leap_run * 0.5
	var hero := find_player()
	if hero != null:
		var flight := 2.0 * leap_speed / GRAVITY
		var gap := hero.global_position.x - global_position.x
		run = clampf(gap / flight, -max_leap_run, max_leap_run)
	velocity = Vector2(run, -leap_speed)
	state = State.LEAP
	_air_time = 0.0
	leaps += 1
	Sound.play(&"hop", 0.1)


# A little hop along the floor, turning back first at a wall or a ledge.
func _small_hop_side() -> void:
	var room := Room.find_room(self)
	if room != null:
		var reach := SMALL_HOP_RUN * 2.0 * SMALL_HOP_UP / GRAVITY + 12.0
		var wall := room.is_solid_at(global_position + Vector2(_facing * reach, -12.0))
		var ground := room.is_solid_at(global_position + Vector2(_facing * reach, 6.0))
		if wall or not ground:
			_facing = -_facing
	velocity = Vector2(_facing * SMALL_HOP_RUN, -SMALL_HOP_UP)
	state = State.LEAP
	_air_time = 0.0


func _rest(seconds: float) -> void:
	state = State.REST
	_timer = seconds + randf_range(0.6, 1.4)
	velocity.x = 0.0
	_sprite.position.y = 0.0
