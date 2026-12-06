class_name Wisp
extends Enemy
## A floating alien spark. Drifts slowly towards the hero on a wavy path.

@export var speed: float = 45.0
## The hero is followed once closer than this many pixels.
@export var notice_distance: float = 170.0

var _age: float = 0.0


func _enemy_ready() -> void:
	_age = randf() * TAU


func _move(delta: float) -> void:
	_age += delta
	var player := find_player()
	var direction := Vector2.ZERO
	if player != null:
		var target := player.global_position + Vector2(0, -30)
		if global_position.distance_to(target) < notice_distance:
			direction = global_position.direction_to(target)
	var wobble := Vector2(cos(_age * 3.0), sin(_age * 4.0)) * 24.0
	velocity = direction * speed + wobble
	move_and_slide()
