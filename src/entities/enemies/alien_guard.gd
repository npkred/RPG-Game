class_name AlienGuard
extends Enemy
## The crystal guard: a violet crystal walker with a crystal blade and an
## energy shield (the scene keeps the old name, alien_guard). The shield stops sword hits and
## arrows from the front, and the guard keeps turning to face the hero, but
## slowly: dash around it and strike from the side or from behind. Bomb
## blasts go round the shield. Close up, it bashes forward with the shield.

## Where the shield is drawn round: the guard's middle, from its feet.
const SHIELD_CENTRE := Vector2(0, -28)
const SHIELD_RADIUS := 30.0

@export var walk_speed: float = 45.0
## How fast it turns to face the hero (radians per second).
@export var turn_speed: float = 2.0
## Half the width of the shield, in degrees either side of where it faces.
@export_range(10.0, 170.0) var shield_half_angle: float = 65.0
## It walks towards the hero once closer than this many pixels.
@export var sight_range: float = 260.0
## Closer than this, it bashes forward.
@export var bash_range: float = 70.0
@export var bash_speed: float = 240.0
@export var bash_time: float = 0.2
## Seconds it rears back (glowing red) before a bash.
@export var wind_time: float = 0.4
## Seconds between bashes.
@export var bash_rest: float = 1.6

## Where the guard (and its shield) faces.
var facing: Vector2 = Vector2.DOWN
## Hits the shield has stopped so far (the tests read it).
var blocked_hits: int = 0

var _bash_timer: float = 0.0
var _wind_timer: float = 0.0
var _rest_timer: float = 1.0
var _block_flash: float = 0.0
var _step_time: float = 0.0


## True when an attack coming from from_position would hit the shield.
func shield_covers(from_position: Vector2) -> bool:
	var towards := global_position.direction_to(from_position)
	if towards == Vector2.ZERO:
		return true
	return towards.dot(facing) >= cos(deg_to_rad(shield_half_angle))


func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if not is_harmful():
		return
	if kind != &"bomb" and shield_covers(from_position):
		blocked_hits += 1
		_block_flash = 0.2
		Sound.play(&"crystal_clink", 0.1)
		queue_redraw()
		return
	super.take_hit(damage, from_position, kind)


func _move(delta: float) -> void:
	_rest_timer = maxf(_rest_timer - delta, 0.0)
	_block_flash = maxf(_block_flash - delta, 0.0)
	var hero := find_player()
	if _wind_timer > 0.0:
		_wind_timer -= delta
		wind_up = 1.0 - maxf(_wind_timer, 0.0) / wind_time
		velocity = Vector2.ZERO
		if _wind_timer <= 0.0:
			wind_up = 0.0
			_bash_timer = bash_time
			Sound.play(&"boss_charge", 0.1)
	elif _bash_timer > 0.0:
		_bash_timer -= delta
		velocity = facing * bash_speed
	elif hero == null or global_position.distance_to(hero.global_position) > sight_range:
		velocity = Vector2.ZERO
	else:
		var towards := global_position.direction_to(hero.global_position)
		if side_view:
			towards = Vector2(signf(towards.x), 0.0)
		var turn := clampf(facing.angle_to(towards), -turn_speed * delta, turn_speed * delta)
		facing = facing.rotated(turn).normalized()
		var close := global_position.distance_to(hero.global_position) < bash_range
		if close and _rest_timer <= 0.0 and facing.dot(towards) > 0.9:
			_wind_timer = wind_time
			_rest_timer = bash_rest
		velocity = facing * walk_speed if not close else Vector2.ZERO
	if side_view:
		velocity.y = minf(get_real_velocity().y + GRAVITY * delta, MAX_FALL_SPEED)
	move_and_slide()
	_step_time += delta * (1.0 if velocity.length() > 1.0 else 0.0)
	_sprite.frame = int(_step_time * 6.0) % 2
	if absf(facing.x) > 0.2:
		_sprite.flip_h = facing.x > 0.0
	queue_redraw()


func _draw() -> void:
	if not is_harmful():
		return
	var middle := facing.angle()
	var half := deg_to_rad(shield_half_angle)
	var colour := Color(0.47, 1.0, 0.9, 0.75)
	if _block_flash > 0.0:
		colour = Color(1.0, 1.0, 1.0, 0.95)
	elif _bash_timer > 0.0:
		colour = Color(1.0, 0.85, 0.4, 0.9)
	draw_arc(SHIELD_CENTRE, SHIELD_RADIUS, middle - half, middle + half, 24, colour, 4.0)
	var inner := Color(colour, colour.a * 0.4)
	draw_arc(SHIELD_CENTRE, SHIELD_RADIUS - 5.0, middle - half, middle + half, 20, inner, 3.0)
