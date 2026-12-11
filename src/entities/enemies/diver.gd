class_name Diver
extends Enemy
## A flier that circles and dives (the gull of Palm Shore). Once the hero
## comes close it circles at a distance; every few seconds it stops, glows red,
## and it dives in a straight line through where the hero stood. After the
## dive it slows down for a moment (the best time to strike), then circles
## again. A hit while it is locked on or diving stops the dive.

enum State { IDLE, CIRCLE, LOCK, DIVE, RECOVER }

const HOVER_FRAME_TIME := 0.2
const LOCK_FRAME := 2
## The soft shadow on the ground under it, which shows that it flies.
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.3)

## Starts circling once the hero is closer than this many pixels.
@export var notice_distance: float = 240.0
## How far from the hero it circles, and how fast it goes round (radians
## per second).
@export var orbit_radius: float = 110.0
@export var orbit_speed: float = 1.6
@export var circle_speed: float = 120.0
## Seconds of circling between two dives (a little more or less each time).
@export var circle_time: float = 2.4
## Seconds it stays still, red, before it dives.
@export var lock_time: float = 0.5
@export var dive_speed: float = 280.0
@export var dive_time: float = 0.7
## Seconds it drifts slowly after a dive.
@export var recover_time: float = 0.7

var state: State = State.IDLE

var _state_timer: float = 0.0
var _angle: float = 0.0
var _dive_direction: Vector2 = Vector2.RIGHT
var _age: float = 0.0


func _enemy_ready() -> void:
	_age = randf() * 10.0
	# It draws its own shadow (see _draw), so the room adds none.
	add_to_group(SunShadows.SKIP_GROUP)


func _draw() -> void:
	# A flat oval: a circle drawn squashed to a third of its height.
	draw_set_transform(Vector2(0, -3), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 11.0, SHADOW_COLOR)
	draw_set_transform(Vector2.ZERO)


func _move(delta: float) -> void:
	_age += delta
	_state_timer -= delta
	var player := find_player()
	match state:
		State.IDLE:
			velocity = Vector2(0.0, sin(_age * 3.0) * 12.0)
			if player != null and _distance_to(player) < notice_distance:
				_angle = (global_position - player.global_position).angle()
				_enter(State.CIRCLE)
		State.CIRCLE:
			if player == null:
				_enter(State.IDLE)
			else:
				_angle += orbit_speed * delta
				var spot := player.global_position + Vector2.from_angle(_angle) * orbit_radius
				velocity = ((spot - global_position) * 3.0).limit_length(circle_speed)
				if _state_timer <= 0.0:
					_enter(State.LOCK)
		State.LOCK:
			velocity = Vector2.ZERO
			_sprite.position.x = roundf(sin(_state_timer * 70.0))
			if _state_timer <= 0.0:
				if player != null:
					var aim := player.global_position - global_position
					_dive_direction = aim.normalized() if aim.length() > 1.0 else Vector2.DOWN
				_enter(State.DIVE)
		State.DIVE:
			velocity = _dive_direction * dive_speed
			if _state_timer <= 0.0 or is_on_wall():
				_enter(State.RECOVER)
		State.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _state_timer <= 0.0:
				_enter(State.CIRCLE)
	move_and_slide()
	_show_frame()


func _on_hit(_kind: StringName) -> void:
	if state == State.LOCK or state == State.DIVE:
		_enter(State.RECOVER)


func _enter(new_state: State) -> void:
	state = new_state
	_sprite.position.x = 0.0
	match new_state:
		State.CIRCLE:
			_state_timer = circle_time * randf_range(0.8, 1.25)
		State.LOCK:
			_state_timer = lock_time
			Sound.play(&"sentry_warn", 0.1)
		State.DIVE:
			_state_timer = dive_time
			Sound.play(&"dash", 0.15)
		State.RECOVER:
			_state_timer = recover_time


func _show_frame() -> void:
	# The picture faces left: mirrored while it flies to the right.
	if absf(velocity.x) > 4.0:
		_sprite.flip_h = velocity.x > 0.0
	if state == State.LOCK or state == State.DIVE:
		_sprite.frame = LOCK_FRAME
	else:
		_sprite.frame = int(_age / HOVER_FRAME_TIME) % 2
	_sprite.position.y = roundf(sin(_age * 4.0) * 2.0)


func _distance_to(player: Player) -> float:
	return global_position.distance_to(player.global_position)
