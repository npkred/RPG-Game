class_name CoinPickup
extends Area2D
## A spinning coin. Touching it adds its value to the hero's coins. When the
## hero comes close, the coin flies to them.

## Coins given.
@export var value: int = 1
## Seconds before it disappears. 0 = it stays forever.
@export var lifetime: float = 0.0
## The coin starts flying to the hero from this far away, in pixels.
@export var pull_distance: float = 48.0
@export var pull_speed: float = 260.0

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_sprite.frame = int(_age * 8.0) % _sprite.hframes
	_sprite.position.y = roundf(sin(_age * 4.0) * 2.0) - 8.0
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
			global_position = global_position.move_toward(target, pull_speed * delta)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		GameState.add_coins(value)
		Sound.play(&"coin", 0.0)
		queue_free()
