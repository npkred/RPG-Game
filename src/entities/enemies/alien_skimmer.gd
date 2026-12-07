class_name AlienSkimmer
extends Enemy
## A flat alien flier that skims the sea wind, for side-view rooms out in the
## open. It flies to and fro round where it starts, flapping. When the hero
## is below it and not far to the side, it stops, folds its wings and its eye
## turns red (the warning), then dives at the spot where the hero was. After
## the dive it climbs back up to its height (the best time to strike) and
## flies on. A hit while it aims or dives sends it climbing at once.

enum State { PATROL, AIM, DIVE, CLIMB }

const FLAP_TIME := 0.15
const DIVE_FRAME := 2

## How far it flies to each side of where it starts, in pixels.
@export var patrol_range: float = 96.0
@export var patrol_speed: float = 60.0
## It notices a hero up to this many pixels to either side, and up to this
## many pixels below it (never above it).
@export var notice_width: float = 150.0
@export var notice_depth: float = 300.0
## Seconds it stays still, wings folded and eye red, before it dives.
@export var aim_time: float = 0.45
@export var dive_speed: float = 270.0
## The longest a dive lasts, in seconds (a wall or the floor ends it sooner).
@export var dive_time: float = 1.0
@export var climb_speed: float = 100.0
## Seconds after a dive before it can notice the hero again.
@export var rest_time: float = 1.0

var state: State = State.PATROL
## Dives so far (the tests read it).
var dives: int = 0

var _home: Vector2 = Vector2.ZERO
var _heading: float = -1.0
var _state_timer: float = 0.0
var _rest_timer: float = 0.0
var _dive_direction: Vector2 = Vector2.DOWN
var _age: float = 0.0


func _enemy_ready() -> void:
	_home = global_position
	_age = randf() * 10.0


func _move(delta: float) -> void:
	_age += delta
	_state_timer -= delta
	_rest_timer = maxf(_rest_timer - delta, 0.0)
	var player := find_player()
	match state:
		State.PATROL:
			_patrol()
			if player != null and _rest_timer <= 0.0 and can_see(player.global_position):
				_enter(State.AIM)
		State.AIM:
			velocity = Vector2.ZERO
			_sprite.position.x = roundf(sin(_state_timer * 70.0))
			if _state_timer <= 0.0:
				if player != null:
					var aim := player.global_position + Vector2(0, -24) - global_position
					_dive_direction = aim.normalized() if aim.length() > 1.0 else Vector2.DOWN
				_enter(State.DIVE)
		State.DIVE:
			velocity = _dive_direction * dive_speed
			if _state_timer <= 0.0 or get_slide_collision_count() > 0:
				_enter(State.CLIMB)
		State.CLIMB:
			# Up, and back towards its route (out from under any overhang).
			var back := signf(_home.x - global_position.x) * patrol_speed * 0.6
			velocity = Vector2(back, -climb_speed)
			if global_position.y <= _home.y:
				_enter(State.PATROL)
	move_and_slide()
	_show_frame()


## True when a hero standing at spot is below it and close enough to dive at.
func can_see(spot: Vector2) -> bool:
	var below := spot.y - global_position.y
	return (
		absf(spot.x - global_position.x) <= notice_width and below > 0.0 and below <= notice_depth
	)


func _on_hit(_kind: StringName) -> void:
	if state == State.AIM or state == State.DIVE:
		_enter(State.CLIMB)


func _patrol() -> void:
	var from_home := global_position.x - _home.x
	if from_home <= -patrol_range:
		_heading = 1.0
	elif from_home >= patrol_range:
		_heading = -1.0
	# Bobbing gently, and drifting back to its own height.
	var bob := sin(_age * 3.0) * 16.0 + (_home.y - global_position.y) * 2.0
	velocity = Vector2(_heading * patrol_speed, bob)
	if is_on_wall():
		_heading = -_heading


func _enter(new_state: State) -> void:
	state = new_state
	_sprite.position.x = 0.0
	match new_state:
		State.AIM:
			_state_timer = aim_time
			Sound.play(&"sentry_warn", 0.1, -4.0)
		State.DIVE:
			_state_timer = dive_time
			dives += 1
			Sound.play(&"dash", 0.15)
		State.CLIMB:
			_rest_timer = rest_time


func _show_frame() -> void:
	if state == State.AIM or state == State.DIVE:
		_sprite.frame = DIVE_FRAME
	else:
		_sprite.frame = int(_age / FLAP_TIME) % 2
	# The picture faces left; it turns to face the way it flies.
	var going := _dive_direction.x if state == State.AIM or state == State.DIVE else velocity.x
	if absf(going) > 0.01:
		_sprite.flip_h = going > 0.0
