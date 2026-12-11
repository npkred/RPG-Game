class_name Hopper
extends Enemy
## A creature that gets about in leaps (the jungle toad of Verdant Isle). It
## sits for a moment, crouches with its throat glowing red, then leaps: at
## the hero when the hero is near, a short hop somewhere else when not. In
## the air its picture rises and falls in an arc (its shadow stays on the
## ground); it lands with a thud. A hit while it crouches stops the leap.
## Its picture has 3 frames, facing left: sitting, crouched, leaping.

enum State { SIT, CROUCH, LEAP }

## How far one leap at the hero goes at most, and one idle hop.
@export var leap_distance: float = 130.0
@export var hop_distance: float = 48.0
## Seconds in the air.
@export var leap_time: float = 0.5
## Seconds it crouches before a leap.
@export var crouch_time: float = 0.5
## Seconds it sits between two leaps (a random time in this range).
@export var sit_time: Vector2 = Vector2(0.7, 1.4)
## The hero is leapt at once closer than this many pixels.
@export var notice_distance: float = 210.0
## How high the leap goes (pixels).
@export var leap_height: float = 22.0

## What it is doing now (the tests read it).
var state: State = State.SIT
## Leaps made so far (the tests read it).
var leaps: int = 0

var _timer: float = 0.0
var _leap_velocity: Vector2 = Vector2.ZERO


func _enemy_ready() -> void:
	_set_state(State.SIT)
	# Not every toad leaps in step.
	_timer = randf_range(0.2, sit_time.y)


func _move(delta: float) -> void:
	_timer -= delta
	match state:
		State.SIT:
			velocity = Vector2.ZERO
			_face_hero()
			if _timer <= 0.0:
				_set_state(State.CROUCH)
		State.CROUCH:
			velocity = Vector2.ZERO
			wind_up = 1.0 - clampf(_timer / crouch_time, 0.0, 1.0)
			if _timer <= 0.0:
				_set_state(State.LEAP)
		State.LEAP:
			velocity = _leap_velocity
			var flown := 1.0 - clampf(_timer / leap_time, 0.0, 1.0)
			_sprite.position.y = -roundf(leap_height * sin(PI * flown))
			if _timer <= 0.0:
				_land()
	move_and_slide()


func _on_hit(_kind: StringName) -> void:
	if state == State.CROUCH:
		_set_state(State.SIT)


func _set_state(new_state: State) -> void:
	state = new_state
	wind_up = 0.0
	match state:
		State.SIT:
			_timer = randf_range(sit_time.x, sit_time.y)
			_sprite.frame = 0
		State.CROUCH:
			_timer = crouch_time
			_sprite.frame = 1
		State.LEAP:
			_timer = leap_time
			_sprite.frame = 2
			_leap_velocity = _leap_target() / leap_time
			if _leap_velocity.x != 0.0:
				_sprite.flip_h = _leap_velocity.x > 0.0
			leaps += 1
			Sound.play(&"jump", 0.1, -6.0)


# Where the leap goes, from here: at the hero when near, else a short hop.
func _leap_target() -> Vector2:
	var hero := find_player()
	if hero != null:
		var to_hero := hero.global_position - global_position
		if to_hero.length() < notice_distance:
			return to_hero.limit_length(leap_distance)
	return Vector2.from_angle(randf() * TAU) * hop_distance


func _land() -> void:
	_sprite.position.y = 0.0
	Sound.play(&"land", 0.1, -8.0)
	_set_state(State.SIT)


func _face_hero() -> void:
	var hero := find_player()
	if hero != null and absf(hero.global_position.x - global_position.x) > 4.0:
		_sprite.flip_h = hero.global_position.x > global_position.x
