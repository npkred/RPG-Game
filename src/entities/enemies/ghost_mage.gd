class_name GhostMage
extends Enemy
## A hooded alien caster. Hovers in place and fires glowing orbs at the hero.
## Its picture has 5 frames: 4 of its robe waving, then casting (frame 4,
## shown for a moment after each shot).

const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
const CAST_FRAME := 4
## Seconds the casting picture shows after a shot.
const CAST_TIME := 0.4

## Seconds between two shots.
@export var shot_interval: float = 2.2
## Only shoots when the hero is closer than this many pixels.
@export var shot_range: float = 280.0

var _shot_timer: float = 1.5
var _age: float = 0.0
var _cast_timer: float = 0.0


func _move(delta: float) -> void:
	_age += delta
	velocity = Vector2(sin(_age * 0.8) * 20.0, 0.0)
	move_and_slide()
	_sprite.position.y = roundf(sin(_age * 2.0) * 3.0)
	_cast_timer = maxf(_cast_timer - delta, 0.0)
	_sprite.frame = CAST_FRAME if _cast_timer > 0.0 else int(_age * 6.0) % 4
	_shot_timer -= delta
	if _shot_timer <= 0.0:
		_shot_timer = shot_interval
		_try_to_shoot()


func _try_to_shoot() -> void:
	var player := find_player()
	if player == null:
		return
	var target := player.global_position + Vector2(0, -34)
	var from := global_position + Vector2(0, -32)
	if from.distance_to(target) > shot_range:
		return
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = from.direction_to(target)
	shot.position = position + Vector2(0, -32)
	get_parent().add_child(shot)
	Sound.play(&"orb_fire")
	_sprite.flip_h = target.x > from.x
	_cast_timer = CAST_TIME
