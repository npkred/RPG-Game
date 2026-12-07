class_name CrumblingPlatform
extends StaticBody2D
## A rotten plank for side-view rooms. It holds the hero for a moment after
## they step on it, shakes, then breaks and falls away, and is back a few
## seconds later (once nobody is in its way). The hero can jump up through it
## from below, like a plank. Its position is the middle of its top edge.

enum State { SOLID, SHAKING, GONE }

## Seconds it shakes under the hero before it breaks.
@export var shake_time: float = 0.45
## Seconds until a broken plank is back.
@export var return_time: float = 3.0
@export var splinter_color: Color = Color(0.4, 0.33, 0.24)

## What it is doing now (the tests read it).
var state: State = State.SOLID

var _timer: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _top: Area2D = $Top


func _physics_process(delta: float) -> void:
	match state:
		State.SOLID:
			if _hero_standing():
				state = State.SHAKING
				_timer = shake_time
				Sound.play(&"block_push", 0.2, -8.0)
		State.SHAKING:
			_timer -= delta
			_sprite.position.x = roundf(sin(_timer * 80.0))
			if _timer <= 0.0:
				_break()
		State.GONE:
			_timer -= delta
			if _timer <= 0.0 and _top.get_overlapping_bodies().is_empty():
				_come_back()


func _hero_standing() -> bool:
	for body: Node2D in _top.get_overlapping_bodies():
		var hero := body as Player
		if (
			hero != null
			and hero.is_on_floor()
			and hero.global_position.y <= global_position.y + 2.0
		):
			return true
	return false


func _break() -> void:
	state = State.GONE
	_timer = return_time
	_shape.set_deferred(&"disabled", true)
	_sprite.position.x = 0.0
	Sound.play(&"wall_crumble", 0.15, -6.0)
	var splinters := Debris.new()
	splinters.color = splinter_color
	splinters.pieces = 8
	splinters.speed = 70.0
	splinters.lifetime = 0.6
	splinters.spread = Vector2(12, 3)
	splinters.position = position + Vector2(0, 6)
	get_parent().add_child(splinters)
	var tween := create_tween()
	tween.tween_property(_sprite, ^"modulate:a", 0.0, 0.25)


func _come_back() -> void:
	state = State.SOLID
	_shape.set_deferred(&"disabled", false)
	var tween := create_tween()
	tween.tween_property(_sprite, ^"modulate:a", 1.0, 0.3)
