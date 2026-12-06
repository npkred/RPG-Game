class_name HarmfulArea
extends Area2D
## An area that hurts the hero on touch: spikes, enemy shots, and so on.
##
## Put it on the "enemy_attacks" collision layer (layer 5). The hero's
## Hurtbox looks for it there.

## Hearts the hero loses on touch.
@export var damage: int = 1
## On: the area disappears after hurting the hero (for shots).
@export var vanish_on_hit: bool = false


## Called by the hero after being hurt by this area.
func on_hit_player() -> void:
	if vanish_on_hit:
		queue_free()
