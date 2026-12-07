class_name Chest
extends StaticBody2D
## A treasure chest. It opens when the hero walks into it and gives its item.
## Every chest needs its own chest_id, so it stays open after leaving the room.
##
## Items (see src/core/items.gd): &"sword", &"bow", &"coins", &"key",
## &"potion", &"heart_container". For coins, keys and potions, amount says how
## many are inside.

const OPEN_TEXTURE: Texture2D = preload("res://assets/sprites/objects/chest_open.png")
const SPARKLE_SCENE: PackedScene = preload("res://src/effects/poof.tscn")

## A name no other chest, crystal or pickup uses, for example &"village_sword".
@export var chest_id: StringName = &""
## The item inside: an id from src/core/items.gd, such as &"sword" or &"bow".
@export var item_id: StringName = &"sword"
## How many: used for coins, keys and potions.
@export_range(1, 999) var amount: int = 1

var opened: bool = false

@onready var _sprite: Sprite2D = $Sprite
@onready var _item_icon: Sprite2D = $ItemIcon
@onready var _open_zone: Area2D = $OpenZone


func _ready() -> void:
	_item_icon.visible = false
	if chest_id != &"" and GameState.has_flag(chest_id):
		_show_open()
	_open_zone.body_entered.connect(_on_open_zone_body_entered)


func open() -> void:
	if opened:
		return
	_show_open()
	if chest_id != &"":
		GameState.set_flag(chest_id)
	# The lid pops: the chest squashes, springs back, and a sparkle flies out.
	_sprite.scale = Vector2(1.25, 0.8)
	var pop := create_tween()
	pop.tween_property(_sprite, ^"scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	var sparkle := SPARKLE_SCENE.instantiate() as Node2D
	sparkle.position = Vector2(0, -24)
	add_child(sparkle)
	var start_y := _item_icon.position.y
	_item_icon.texture = Items.icon(item_id)
	_item_icon.visible = true
	var tween := create_tween()
	tween.tween_property(_item_icon, ^"position:y", start_y - 20.0, 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.0)
	tween.tween_callback(_item_icon.hide)
	tween.tween_property(_item_icon, ^"position:y", start_y, 0.0)
	Sound.play(&"chest_open")
	get_tree().create_timer(0.3).timeout.connect(Sound.play.bind(&"item_get", 0.0))
	GameState.give_item(item_id, amount)


func _show_open() -> void:
	opened = true
	_sprite.texture = OPEN_TEXTURE


func _on_open_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		open()
