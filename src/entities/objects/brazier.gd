class_name Brazier
extends StaticBody2D
## An old stone brazier. Walking up to it with the lantern lights it for good
## (saved in GameState by its Brazier Id). A lit brazier burns and lights up
## the dark round it (src/effects/darkness.gd). Once every brazier in a dark
## room burns, the whole room is lit. An energy gate can wait for brazier ids
## in its Opened By, like the gate in the Ember Temple.
## An arrow shot through a burning brazier catches fire, and a burning arrow
## lights a cold brazier it hits (src/entities/projectiles/arrow.gd). A
## brazier with Always Lit on burns from the start: the first flame to light
## arrows at.

const FLAME_COLOR := Color(1.0, 0.68, 0.28)
const COLD_MESSAGE := "AN OLD BRAZIER, COLD FOR AGES.\nA FLAME COULD LIGHT IT."
## Frames per second of the flame.
const FLAME_SPEED := 8.0

## A name no other brazier, chest or door uses, such as &"temple_brazier_west".
@export var brazier_id: StringName = &""
## How far its light reaches in a dark room (pixels).
@export var light_radius: float = 100.0
## From the brazier's foot to the middle of its flame.
@export var light_offset: Vector2 = Vector2(0, -36)
## 1: its light is warm, orange firelight.
@export_range(0.0, 1.0) var light_warmth: float = 1.0
## Shown when the hero walks up to it cold, without the lantern.
@export_multiline var cold_message: String = COLD_MESSAGE
## On: it burns from the start and needs no Brazier Id.
@export var always_lit: bool = false

var _age: float = 0.0
var _hint_cooldown: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _light_zone: Area2D = $LightZone


func _ready() -> void:
	add_to_group(&"braziers")
	_light_zone.body_entered.connect(_on_light_zone_body_entered)
	if is_lit():
		add_to_group(&"lights")
	_show_flame()


func _process(delta: float) -> void:
	_age += delta
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	_show_flame()


## True once the hero has lit this brazier (or when it is Always Lit).
func is_lit() -> bool:
	return always_lit or (brazier_id != &"" and GameState.has_flag(brazier_id))


## Lights the brazier (once): saved, with a sound and a burst of sparks.
func light() -> void:
	if brazier_id == &"" or is_lit():
		return
	GameState.set_flag(brazier_id)
	add_to_group(&"lights")
	Sound.play(&"brazier_light")
	var sparks := Debris.new()
	sparks.color = FLAME_COLOR
	sparks.pieces = 12
	sparks.speed = 80.0
	sparks.lifetime = 0.6
	sparks.spread = Vector2(8, 6)
	sparks.position = position + light_offset
	get_parent().add_child(sparks)
	_show_flame()


func _show_flame() -> void:
	_sprite.frame = 1 + int(_age * FLAME_SPEED) % 3 if is_lit() else 0


func _on_light_zone_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player") or is_lit():
		return
	if GameState.has_item(Items.LANTERN):
		light()
	elif _hint_cooldown <= 0.0:
		_hint_cooldown = 3.0
		GameState.show_message(cold_message)
