class_name ArcheryTarget
extends StaticBody2D
## A straw target on a wooden easel, part of an archery range
## (src/entities/objects/archery_range.gd): put targets under an ArcheryRange
## node. Only arrows count: a hit target shows the arrow stuck in it until
## the range sets it up again.

signal struck(target: ArcheryTarget)

const ARROWS_ONLY_MESSAGE := "ONLY ARROWS COUNT ON A TARGET.\nSTAND BACK AND SHOOT!"

## True once an arrow has hit it (until the range sets it up again).
var is_hit: bool = false

var _hint_cooldown: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _process(delta: float) -> void:
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)


## Called by swords, arrows and bombs: only an arrow counts.
func take_hit(_damage: int, _from_position: Vector2, kind: StringName) -> void:
	if kind != &"arrow":
		Sound.play(&"arrow_hit", 0.1, -6.0)
		if _hint_cooldown <= 0.0:
			_hint_cooldown = 3.0
			GameState.show_message(ARROWS_ONLY_MESSAGE)
		return
	if is_hit:
		Sound.play(&"arrow_hit", 0.1)
		return
	is_hit = true
	_sprite.frame = 1
	_sprite.scale = Vector2(1.2, 0.85)
	create_tween().tween_property(_sprite, ^"scale", Vector2.ONE, 0.2)
	Sound.play(&"target_hit", 0.05)
	struck.emit(self)


## Sets the target up again, ready for another arrow.
func reset() -> void:
	if not is_hit:
		return
	is_hit = false
	_sprite.frame = 0
	_sprite.scale = Vector2(0.8, 1.2)
	create_tween().tween_property(_sprite, ^"scale", Vector2.ONE, 0.25)
