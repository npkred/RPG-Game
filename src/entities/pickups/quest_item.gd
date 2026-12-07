class_name QuestItem
extends Area2D
## Something a villager has lost, such as Old Nell's lucky shell. Walking
## over it picks it up: Item Flag is saved as done (a villager's Later If,
## Last If or Gift If can wait for it) and Message is shown. It can only be
## found once.

## A name no other pickup, chest or flag uses, for example &"lucky_shell_found".
@export var item_flag: StringName = &""
@export var picture: Texture2D = null
## Shown when the hero picks it up.
@export_multiline var message: String = ""

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	if item_flag != &"" and GameState.has_flag(item_flag):
		queue_free()
		return
	if picture != null:
		_sprite.texture = picture
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_sprite.position.y = roundf(sin(_age * 3.0) * 2.0) - 10.0
	# A short sparkle every two seconds, so it catches the eye.
	var glint := maxf(0.0, 1.0 - fposmod(_age, 2.0) * 4.0)
	_sprite.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.6, 1.4), glint)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	if item_flag != &"":
		GameState.set_flag(item_flag)
	Sound.play(&"item_get", 0.0)
	if message != "":
		GameState.show_message(message)
	queue_free()
