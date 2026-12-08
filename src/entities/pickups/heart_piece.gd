class_name HeartPiece
extends Area2D
## A piece of heart, hidden somewhere in the kingdom. Every fourth piece the
## hero finds gives one more heart (GameState counts them). Each piece can
## only be taken once, so every one needs its own pickup_id.

## A name no other pickup, chest or crystal uses, for example &"fields_piece".
@export var pickup_id: StringName = &""

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	if pickup_id != &"" and GameState.has_flag(pickup_id):
		queue_free()
		return
	# The hero's dog can smell it (src/entities/npcs/dog.gd).
	add_to_group(Dog.HIDDEN_GROUP)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_sprite.position.y = roundf(sin(_age * 3.0) * 3.0) - 12.0
	# A short sparkle every two seconds, so the piece catches the eye.
	var glint := maxf(0.0, 1.0 - fposmod(_age, 2.0) * 4.0)
	_sprite.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.6, 1.3), glint)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	if pickup_id != &"":
		GameState.set_flag(pickup_id)
	Sound.play(&"item_get", 0.0)
	GameState.give_item(Items.HEART_PIECE)
	queue_free()
