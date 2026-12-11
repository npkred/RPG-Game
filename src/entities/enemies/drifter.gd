class_name Drifter
extends Enemy
## A glowing jellyfish of Coral Isle. Drifts slowly towards the hero on a
## wavy path.
## It glows: in a dark room it lights up a little of the dark round it.
## Its picture has 4 frames of the flame flickering.

## Frames of the flicker per second.
const FLICKER_SPEED := 9.0

@export var speed: float = 60.0
## The hero is followed once closer than this many pixels.
@export var notice_distance: float = 240.0
## How far its glow reaches in a dark room (pixels; src/effects/darkness.gd).
@export var light_radius: float = 36.0
## From the jellyfish's position to the middle of its glow.
@export var light_offset: Vector2 = Vector2(0, -20)

var _age: float = 0.0


func _enemy_ready() -> void:
	_age = randf() * TAU
	add_to_group(&"lights")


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
	_sprite.frame = int(_age * FLICKER_SPEED) % 4
