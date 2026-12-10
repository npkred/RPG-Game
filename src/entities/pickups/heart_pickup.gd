class_name HeartPickup
extends Area2D
## A small heart that gives back one heart when the hero touches it. When
## the hero comes close it flies to them, like a coin; one left by a
## creature or a pot hops out of it.

const GLINT_COLOR := Color(1.0, 0.5, 0.55)

## Hearts given back.
@export var amount: int = 1
## Seconds before it disappears. 0 = it stays forever.
@export var lifetime: float = 0.0
## The heart starts flying to the hero from this far away, in pixels.
@export var pull_distance: float = 48.0
@export var pull_speed: float = 220.0

var _age: float = 0.0
var _pulled: float = 0.0
var _taken: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	var hop := CoinPickup.hop_height(_age, lifetime)
	_sprite.position.y = roundf(sin(_age * 4.0) * 3.0) - 8.0 - hop
	if lifetime > 0.0:
		var left := lifetime - _age
		if left <= 0.0:
			queue_free()
			return
		if left < 2.0:
			# Blink during the last two seconds.
			_sprite.visible = fmod(left, 0.2) > 0.1
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero != null and _age > 0.3:
		var target := hero.global_position + Vector2(0, -16)
		if global_position.distance_to(target) < pull_distance:
			_pulled += delta
			var speed := pull_speed * (1.0 + CoinPickup.PULL_GAIN * _pulled)
			global_position = global_position.move_toward(target, speed * delta)
			if global_position.distance_to(target) < 2.0:
				# There: picked up, even if it never touched the hero's feet.
				_on_body_entered(hero)
		else:
			_pulled = 0.0


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group(&"player"):
		return
	_taken = true
	GameState.heal(amount)
	Sound.play(&"heart", 0.0)
	CoinPickup.glint(self, global_position + Vector2(0, -8), GLINT_COLOR)
	queue_free()
