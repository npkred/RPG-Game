class_name GreatHopper
extends Enemy
## The boss of the Hopper Den, behind a cracked wall at the foot of the Old
## Well: a huge red hopper with a crest of orange spikes. It crouches, then
## leaps high at the hero. When it lands the room shakes and a shockwave runs
## along the floor both ways: jump over it. After landing it sits for a
## moment, panting: the best time to strike. Once badly hurt (half its health)
## its eyes turn red: it waits less, its shockwaves are faster, and every few
## leaps it calls small hoppers down from the dark. Beating it leaves a heart
## container. Made for side-view rooms (in a top-down room its leaps are
## dashes along the ground).

enum State { SIT, CROUCH, LEAP }

const HOPPER_SCENE: PackedScene = preload("res://src/entities/enemies/alien_hopper.tscn")
const WAVE_SCENE: PackedScene = preload("res://src/entities/projectiles/ground_wave.tscn")
const HEART_CONTAINER_SCENE: PackedScene = preload(
	"res://src/entities/pickups/heart_container.tscn"
)
const SIT_FRAME := 0
const CROUCH_FRAME := 1
const LEAP_FRAME := 2
## The angry pictures come after the three calm ones.
const ANGRY_FRAMES := 3
## Seconds in the air before it can land (it leaves the ground first).
const LIFT_OFF_TIME := 0.1
## Top-down rooms: how long a leap (a dash) lasts.
const DASH_TIME := 0.6
## How far to each side of its feet the shockwaves start (pixels).
const WAVE_START := 40.0
const DUST_COLOR := Color(0.42, 0.36, 0.48)
## Once angry, everything it waits for is this much shorter.
const ANGRY_HASTE := 0.65

## A name that marks this boss as beaten in GameState.
@export var boss_id: StringName = &"great_hopper"
## The id of the heart container it leaves behind.
@export var heart_id: StringName = &"den_boss_heart"
## Seconds it sits after landing.
@export var sit_time: float = 1.5
## Seconds it crouches before a leap: the warning.
@export var crouch_time: float = 0.6
## How fast a leap rises (a hero jump is 480).
@export var leap_speed: float = 600.0
## The fastest a leap moves sideways.
@export var max_leap_run: float = 240.0
## How fast its shockwaves run along the floor.
@export var wave_speed: float = 170.0
## Small hoppers it calls at a time once angry...
@export var brood_per_call: int = 2
## ...but never more than this many alive at once.
@export var max_brood: int = 2
## Leaps between two calls.
@export var leaps_per_call: int = 3

## What it is doing now (the tests read it).
var state: State = State.SIT
## Leaps so far (the tests read it).
var leaps: int = 0
## Shockwaves sent so far (the tests read it).
var waves_sent: int = 0
## Small hoppers called so far (the tests read it).
var brood_called: int = 0

var _timer: float = 0.0
var _facing: float = -1.0
var _air_time: float = 0.0
var _leaps_since_call: int = 0
var _brood: Array[AlienHopper] = []


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	_timer = sit_time


## True once it is badly hurt: half its health or less.
func is_angry() -> bool:
	return health * 2 <= max_health


## The small hoppers it called that are still alive.
func brood() -> Array[AlienHopper]:
	var alive: Array[AlienHopper] = []
	for hopper: AlienHopper in _brood:
		if is_instance_valid(hopper) and hopper.is_alive():
			alive.append(hopper)
	_brood = alive
	return alive


func _move(delta: float) -> void:
	_timer -= delta
	if side_view:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	match state:
		State.SIT, State.CROUCH:
			velocity.x = 0.0
			if not side_view:
				velocity = Vector2.ZERO
			var grounded := is_on_floor() or not side_view
			if _timer <= 0.0 and grounded:
				if state == State.SIT:
					_stop_sitting()
				else:
					_leap()
		State.LEAP:
			_air_time += delta
			var down := is_on_floor() if side_view else _air_time >= DASH_TIME
			if down and _air_time > LIFT_OFF_TIME:
				_land()
	move_and_slide()
	_sprite.flip_h = _facing > 0.0
	var pose := SIT_FRAME
	if state == State.CROUCH:
		pose = CROUCH_FRAME
	elif state == State.LEAP:
		pose = LEAP_FRAME
	_sprite.frame = pose + (ANGRY_FRAMES if is_angry() else 0)


func _on_death() -> void:
	GameState.defeat_boss(boss_id)
	var heart := HEART_CONTAINER_SCENE.instantiate() as HeartContainer
	heart.position = position + Vector2(0, -8)
	heart.pickup_id = heart_id
	get_parent().add_child.call_deferred(heart)
	# Its brood falls with it.
	for hopper: AlienHopper in brood():
		hopper.die()


# Sitting is over: call the brood, if it is time, or crouch to leap.
func _stop_sitting() -> void:
	var calling := is_angry() and _leaps_since_call >= leaps_per_call
	if calling and brood().size() < max_brood:
		_call_brood()
		_leaps_since_call = 0
		_timer = 0.8
		return
	var hero := find_player()
	if hero != null and absf(hero.global_position.x - global_position.x) > 4.0:
		_facing = signf(hero.global_position.x - global_position.x)
	state = State.CROUCH
	_timer = crouch_time * (ANGRY_HASTE if is_angry() else 1.0)


func _leap() -> void:
	var hero := find_player()
	if side_view:
		# Fast enough sideways to come down where the hero stands, if it can.
		var run := _facing * max_leap_run * 0.5
		if hero != null:
			var flight := 2.0 * leap_speed / GRAVITY
			var gap := hero.global_position.x - global_position.x
			run = clampf(gap / flight, -max_leap_run, max_leap_run)
		velocity = Vector2(run, -leap_speed)
	else:
		var aim := Vector2(_facing, 0.0)
		if hero != null:
			aim = global_position.direction_to(hero.global_position)
		velocity = aim * max_leap_run
	state = State.LEAP
	_air_time = 0.0
	leaps += 1
	_leaps_since_call += 1
	Sound.play(&"hop", 0.05, 3.0)


func _land() -> void:
	state = State.SIT
	_timer = sit_time * (ANGRY_HASTE if is_angry() else 1.0)
	velocity.x = 0.0
	if not side_view:
		velocity = Vector2.ZERO
	Sound.play(&"boss_stomp", 0.1)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(6.0, 0.4)
	var dust := Debris.new()
	dust.color = DUST_COLOR
	dust.pieces = 16
	dust.speed = 140.0
	dust.lifetime = 0.5
	dust.spread = Vector2(36, 4)
	dust.position = position + Vector2(0, -4)
	get_parent().add_child(dust)
	for side: float in [-1.0, 1.0]:
		var wave := WAVE_SCENE.instantiate() as EnemyShot
		wave.direction = Vector2(side, 0.0)
		wave.speed = wave_speed / (ANGRY_HASTE if is_angry() else 1.0)
		wave.position = position + Vector2(side * WAVE_START, 0.0)
		get_parent().add_child(wave)
		waves_sent += 1


# Small hoppers drop down from the dark, on both sides when there is room.
func _call_brood() -> void:
	Sound.play(&"boss_roar", 0.1, -4.0)
	var spots: Array[Vector2] = []
	for dx: float in [-96.0, 96.0, -152.0, 152.0]:
		var offset := Vector2(dx, -96.0)
		if _is_clear(global_position + offset):
			spots.append(offset)
	var count := mini(mini(brood_per_call, max_brood - brood().size()), spots.size())
	for i: int in count:
		var hopper := HOPPER_SCENE.instantiate() as AlienHopper
		hopper.position = position + spots[i]
		get_parent().add_child(hopper)
		_brood.append(hopper)
		brood_called += 1


# True when a small hopper can appear here: inside the room, not in rock.
func _is_clear(spot: Vector2) -> bool:
	var room := Room.find_room(self)
	if room == null:
		return true
	var inside := room.get_bounds().grow(-32.0).has_point(room.tiles.to_local(spot))
	return inside and not room.is_solid_at(spot)
