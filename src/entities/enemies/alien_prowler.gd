class_name AlienProwler
extends Enemy
## A long, low alien that hunts only at night in the outdoor areas
## (src/core/day_night.gd): by day it is not there at all. It is as dark as
## the night, so far from a light only its eyes show; they glow over the dark
## (drawn above src/effects/night.gd). It stalks round the hero at a distance,
## then crouches with a growl while its eyes turn red, and pounces in a
## straight line. After a pounce it stands still for a moment: the time to
## strike back. Top-down rooms only.
## Its picture has 4 frames of 56 x 36: two steps of walking, crouched,
## pouncing (raw_assets/sprites/make_prowler_art.py).

enum State { STALK, CROUCH, POUNCE, REST }

const FRAME_CROUCH := 2
const FRAME_POUNCE := 3
## Pixels walked per step of the walk.
const STRIDE := 9.0
## Where the front eye is in each frame (pixels from the frame's top left,
## facing left); the other eye is EYE_GAP from it.
const EYE_SPOTS: PackedVector2Array = [
	Vector2(7, 14), Vector2(7, 13), Vector2(7, 26), Vector2(5, 12)
]
const EYE_GAP := Vector2(3, -1)
const FRAME_SIZE := Vector2(56, 36)
const EYE_COLOR := Color(0.75, 1.0, 0.95)
const ANGRY_EYE_COLOR := Color(1.0, 0.3, 0.2)
## Seconds it stalks before it crouches (at least, at most), crouches, pounces
## and rests.
const STALK_TIME := Vector2(1.4, 2.6)
const CROUCH_TIME := 0.55
const POUNCE_TIME := 0.38
const REST_TIME := 0.9

@export var stalk_speed: float = 62.0
## It keeps about this far from the hero while stalking.
@export var stalk_distance: float = 110.0
## It notices the hero once closer than this.
@export var notice_distance: float = 320.0
@export var pounce_speed: float = 330.0

var state: State = State.STALK
## Which way its last pounce went.
var pounce_direction: Vector2 = Vector2.ZERO

var _state_time: float = 0.0
var _circling: float = 1.0
var _walked: float = 0.0
var _eyes: Node2D = null


func _enemy_ready() -> void:
	# Only at night: by day there is no prowler at all.
	if not DayNight.is_night():
		remove_from_group(&"enemies")
		set_physics_process(false)
		queue_free()
		return
	_circling = -1.0 if randf() < 0.5 else 1.0
	_state_time = randf_range(STALK_TIME.x, STALK_TIME.y)
	_eyes = Node2D.new()
	_eyes.name = "Eyes"
	# Above the dark of the night, so the eyes glow in it.
	_eyes.z_as_relative = false
	_eyes.z_index = Darkness.GLOW_Z
	_eyes.draw.connect(_draw_eyes)
	add_child(_eyes)


## True while its eyes are red: crouched, then pouncing.
func eyes_red() -> bool:
	return state == State.CROUCH or state == State.POUNCE


func _move(delta: float) -> void:
	_state_time -= delta
	var hero := find_player()
	match state:
		State.STALK:
			_stalk(hero)
			if _state_time <= 0.0 and hero != null and _near(hero, stalk_distance + 70.0):
				_crouch()
		State.CROUCH:
			velocity = Vector2.ZERO
			if hero != null:
				_sprite.flip_h = hero.global_position.x > global_position.x
			if _state_time <= 0.0:
				_pounce(hero)
		State.POUNCE:
			velocity = pounce_direction * pounce_speed
			if _state_time <= 0.0:
				_rest()
		State.REST:
			velocity = Vector2.ZERO
			if _state_time <= 0.0:
				state = State.STALK
				_state_time = randf_range(STALK_TIME.x, STALK_TIME.y)
				_circling = -_circling
	move_and_slide()
	if state == State.POUNCE and get_slide_collision_count() > 0:
		_rest()
	if state == State.STALK and absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x > 0.0
	_animate(delta)
	_eyes.queue_redraw()


func _on_hit(_kind: StringName) -> void:
	# A blow breaks off a crouch or a pounce.
	if state != State.REST:
		_rest()


func _stalk(hero: Player) -> void:
	if hero == null or not _near(hero, notice_distance):
		velocity = Vector2.ZERO
		return
	var to_hero := hero.global_position - global_position
	var away := to_hero.length()
	var toward := to_hero / maxf(away, 1.0)
	# Closer or further to keep its distance, while it circles round.
	var closer := clampf((away - stalk_distance) / 40.0, -1.0, 1.0)
	var round_hero := toward.orthogonal() * _circling
	velocity = (toward * closer + round_hero * 0.8).normalized() * stalk_speed


func _crouch() -> void:
	state = State.CROUCH
	_state_time = CROUCH_TIME
	Sound.play(&"growl", 0.08)


func _pounce(hero: Player) -> void:
	state = State.POUNCE
	_state_time = POUNCE_TIME
	var target := hero.global_position if hero != null else global_position + Vector2.LEFT
	pounce_direction = global_position.direction_to(target)
	if pounce_direction == Vector2.ZERO:
		pounce_direction = Vector2.LEFT
	_sprite.flip_h = pounce_direction.x > 0.0
	velocity = pounce_direction * pounce_speed
	Sound.play(&"dash", 0.1)


func _rest() -> void:
	state = State.REST
	_state_time = REST_TIME


func _near(hero: Node2D, distance: float) -> bool:
	return global_position.distance_to(hero.global_position) < distance


func _animate(delta: float) -> void:
	match state:
		State.CROUCH:
			_sprite.frame = FRAME_CROUCH
		State.POUNCE:
			_sprite.frame = FRAME_POUNCE
		State.REST:
			_sprite.frame = 0
		_:
			_walked += get_real_velocity().length() * delta
			_sprite.frame = int(_walked / STRIDE) % 2


# The two eyes again, over the dark: pale while it stalks, red when it is
# about to pounce. They follow the frame and the way it faces.
func _draw_eyes() -> void:
	if _sprite.modulate.r > 1.5:
		return
	var color := ANGRY_EYE_COLOR if eyes_red() else EYE_COLOR
	var front := EYE_SPOTS[_sprite.frame]
	var top_left := _sprite.position + _sprite.offset - FRAME_SIZE / 2.0
	for spot: Vector2 in [front, front + EYE_GAP]:
		var x := spot.x if not _sprite.flip_h else FRAME_SIZE.x - 1.0 - spot.x
		var pixel := top_left + Vector2(x, spot.y)
		_eyes.draw_rect(Rect2(pixel - Vector2(2, 2), Vector2(5, 5)), Color(color, 0.1))
		_eyes.draw_rect(Rect2(pixel - Vector2.ONE, Vector2(3, 3)), Color(color, 0.25))
		_eyes.draw_rect(Rect2(pixel, Vector2.ONE), color)
