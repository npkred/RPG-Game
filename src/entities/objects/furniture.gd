class_name Furniture
extends StaticBody2D
## One piece of furniture from data/world/furniture.json (src/core/decor.gd
## reads it): its picture, and, if the piece is solid, a body the hero cannot
## walk through that covers the cells the piece stands on. It stands on the
## middle of the bottom edge of those cells. Pieces that move (a lamp, a
## clock, a fish tank) swap between their two pictures.
##
## The hero's home places pieces by itself (src/entities/objects/home_decor.gd);
## the furniture shop shows pieces put straight into its scene.

## Seconds each picture of a moving piece shows.
const FRAME_TIME := 0.5

## The piece: an id from data/world/furniture.json.
@export var piece_id: StringName = &"barrel"

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var region := Decor.region_of(piece_id)
	_sprite.texture = Decor.SHEET
	_sprite.region_enabled = true
	_sprite.region_rect = region
	_sprite.offset = Vector2(0, -region.size.y / 2.0)
	var cells := Vector2(Decor.size_of(piece_id)) * Decor.CELL
	if Decor.is_solid(piece_id):
		var box := RectangleShape2D.new()
		box.size = cells - Vector2(4, 8)
		_shape.shape = box
		_shape.position = Vector2(0, -cells.y / 2.0 + 2.0)
	else:
		_shape.disabled = true
		collision_layer = 0
	set_process(Decor.frames_of(piece_id) > 1)


func _process(delta: float) -> void:
	_age += delta
	var frame := int(_age / FRAME_TIME) % 2
	_sprite.region_rect = Decor.region_of(piece_id, frame)


## A little bounce, for a piece just put down.
func bounce() -> void:
	_sprite.scale = Vector2(1.15, 0.8)
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_sprite, ^"scale", Vector2(0.94, 1.08), 0.08)
	tween.tween_property(_sprite, ^"scale", Vector2.ONE, 0.12)
