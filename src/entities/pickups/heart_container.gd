class_name HeartContainer
extends Area2D
## A big heart: the hero gets one more heart for good. Each one can only be
## taken once, so every heart container needs its own pickup_id.

## A name no other pickup, chest or crystal uses, for example &"fields_heart".
@export var pickup_id: StringName = &""

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	if pickup_id != &"" and GameState.has_flag(pickup_id):
		queue_free()
		return
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_sprite.position.y = roundf(sin(_age * 3.0) * 4.0) - 12.0


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	if pickup_id != &"":
		GameState.set_flag(pickup_id)
	GameState.add_heart_container()
	Sound.play(&"item_get", 0.0)
	GameState.show_message("YOU FOUND A HEART CONTAINER!\nYOUR LIFE GREW BY ONE HEART.")
	queue_free()
