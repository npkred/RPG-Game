class_name AlienHatchling
extends Enemy
## A small crystal creature fresh out of an egg in the hatchery. It scuttles at
## the hero in quick bursts with short stops between them, and one hit is
## enough to beat it. It tenses up and glows red during each stop, just
## before it darts.

## Speed of a burst (pixels per second).
@export var scuttle_speed: float = 120.0
## Seconds one burst lasts, and the stop after it.
@export var scuttle_time: float = 0.45
@export var rest_time: float = 0.25
## How far a burst may veer off the straight line to the hero (radians).
@export var veer: float = 0.6

var _timer: float = 0.0
var _resting: bool = true
var _direction: Vector2 = Vector2.ZERO
var _step: float = 0.0


func _enemy_ready() -> void:
	# Fresh out of the egg: a moment to find its feet.
	_timer = rest_time * 2.0


func _move(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_resting = not _resting
		_timer = rest_time if _resting else scuttle_time
		if not _resting:
			_direction = _aim()
	velocity = Vector2.ZERO if _resting else _direction * scuttle_speed
	wind_up = (1.0 - _timer / rest_time) * 0.7 if _resting else 0.0
	move_and_slide()
	# The legs patter while it runs.
	if not _resting:
		_step += delta
		_sprite.frame = int(_step * 12.0) % 2
	if velocity.x != 0.0:
		_sprite.flip_h = velocity.x > 0.0


func _aim() -> Vector2:
	var hero := find_player()
	if hero == null:
		return Vector2.from_angle(randf() * TAU)
	var to_hero := global_position.direction_to(hero.global_position)
	return to_hero.rotated(randf_range(-veer, veer))
