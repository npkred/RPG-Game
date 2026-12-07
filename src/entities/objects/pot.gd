class_name Pot
extends StaticBody2D
## A clay pot (or, on the mothership, an alien canister) that any hit breaks:
## the sword, an arrow or a bomb blast. Sometimes it leaves a heart or a
## coin. Broken pots are back the next time the hero enters the room.

## The picture. Empty: the clay pot from the scene.
@export var picture: Texture2D = null
## The colour of the shards that fly when it breaks.
@export var shard_color: Color = Color(0.85, 0.5, 0.3)
## Chances (0 to 1) that it leaves a heart or, if not, a coin.
@export_range(0.0, 1.0) var heart_chance: float = 0.2
@export_range(0.0, 1.0) var coin_chance: float = 0.35

var _broken: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	if picture != null:
		_sprite.texture = picture


## Called by swords, arrows and bombs: any hit breaks the pot.
func take_hit(_damage: int, _from_position: Vector2, _kind: StringName) -> void:
	smash()


func smash() -> void:
	if _broken:
		return
	_broken = true
	var parent := get_parent()
	var shards := Debris.new()
	shards.color = shard_color
	shards.pieces = 12
	shards.speed = 130.0
	shards.lifetime = 0.55
	shards.position = position + Vector2(0, -12)
	# Deferred: pots break in the middle of a swing or a blast.
	parent.add_child.call_deferred(shards)
	Sound.play(&"pot_break", 0.1)
	Loot.drop(parent, position + Vector2(0, -2), heart_chance, coin_chance)
	queue_free()
