class_name Spitter
extends Enemy
## A rooted plant that spits seeds (the snapjaw of Verdant Isle). It never
## moves. When it can see the hero (no wall in between) and the hero is close
## enough, it glows red for a moment as a warning, then it spits a quick burst
## of seeds at where the hero is. A sword swing bats a seed back.

const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
## Where the seeds come from: the open jaws, from the plant's foot.
const LENS := Vector2(-2, -26)
## What blocks its view: walls and solid objects (layer 1).
const SIGHT_MASK := 1

## Only fires when the hero is closer than this many pixels.
@export var sight_range: float = 240.0
## Seconds the lens glows red before the burst.
@export var warn_time: float = 0.6
## Orbs in one burst, and seconds between them.
@export var burst_size: int = 3
@export var burst_gap: float = 0.15
## Seconds of rest after a burst.
@export var rest_time: float = 2.0
@export var shot_speed: float = 150.0

## Orbs fired so far (the tests read it).
var shots_fired: int = 0

var _warn_timer: float = 0.0
var _rest_timer: float = 1.0
var _shots_left: int = 0
var _shot_timer: float = 0.0
var _aim: Vector2 = Vector2.DOWN


func _move(delta: float) -> void:
	velocity = Vector2.ZERO
	if _shots_left > 0:
		_shot_timer -= delta
		if _shot_timer <= 0.0:
			_fire()
		return
	if _warn_timer > 0.0:
		_warn_timer -= delta
		# Shakes and glows red while it charges.
		wind_up = 1.0 - maxf(_warn_timer, 0.0) / warn_time
		if _warn_timer <= 0.0:
			wind_up = 0.0
			_start_burst()
		return
	_sprite.frame = 0
	_rest_timer -= delta
	if _rest_timer <= 0.0 and can_see_hero():
		_warn_timer = warn_time
		_sprite.frame = 1
		Sound.play(&"sentry_warn", 0.1)


## True when the hero is in range and no wall stands between them.
func can_see_hero() -> bool:
	var hero := find_player()
	if hero == null:
		return false
	var from := global_position + LENS
	var to := hero.global_position + Vector2(0, -20)
	if from.distance_to(to) > sight_range:
		return false
	var query := PhysicsRayQueryParameters2D.create(from, to, SIGHT_MASK, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _start_burst() -> void:
	var hero := find_player()
	if hero == null:
		_rest_timer = rest_time
		return
	_aim = (global_position + LENS).direction_to(hero.global_position + Vector2(0, -20))
	_shots_left = burst_size
	_shot_timer = 0.0


func _fire() -> void:
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = _aim
	shot.speed = shot_speed
	shot.position = position + LENS + _aim * 10.0
	get_parent().add_child(shot)
	Sound.play(&"orb_fire", 0.1, -3.0)
	shots_fired += 1
	_shots_left -= 1
	_shot_timer = burst_gap
	if _shots_left <= 0:
		_sprite.frame = 0
		_rest_timer = rest_time
