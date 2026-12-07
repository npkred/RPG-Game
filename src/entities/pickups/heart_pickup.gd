class_name HeartPickup
extends Area2D
## A small heart that gives back one heart when the hero touches it.

## Hearts given back.
@export var amount: int = 1
## Seconds before it disappears. 0 = it stays forever.
@export var lifetime: float = 0.0

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_sprite.position.y = roundf(sin(_age * 4.0) * 3.0) - 8.0
	if lifetime > 0.0:
		var left := lifetime - _age
		if left <= 0.0:
			queue_free()
		elif left < 2.0:
			# Blink during the last two seconds.
			_sprite.visible = fmod(left, 0.2) > 0.1


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		GameState.heal(amount)
		Sound.play(&"heart", 0.0)
		queue_free()
