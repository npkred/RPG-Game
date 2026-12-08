class_name StrayDog
extends Villager
## The stray dog hiding in the Whispering Woods: a villager the hero can
## pet. It whimpers now and then while the hero is near. Talking to it sets
## Sets Flag (Dog.ADOPTED_FLAG) and Hidden If is the same flag, so once the
## talk is over the stray gets up and becomes the hero's dog
## (src/entities/npcs/dog.gd), right where it sat.

const DOG_SCENE: PackedScene = preload("res://src/entities/npcs/dog.tscn")
## It whimpers when the hero is this close, every few seconds.
const WHINE_RANGE := 220.0
const WHINE_GAP := Vector2(3.5, 6.5)

var _whine_timer: float = 2.0


func _process(delta: float) -> void:
	super(delta)
	if not is_here() or is_queued_for_deletion():
		return
	_whine_timer -= delta
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if _whine_timer <= 0.0:
		_whine_timer = randf_range(WHINE_GAP.x, WHINE_GAP.y)
		if hero != null and hero.global_position.distance_to(global_position) < WHINE_RANGE:
			Sound.play(&"whine", 0.1, -6.0)


# Leaves as the hero's dog, wagging, instead of in a puff.
func _leave() -> void:
	# Not solid any more, so the dog does not start inside it.
	collision_layer = 0
	var dog := DOG_SCENE.instantiate() as Dog
	dog.position = position
	get_parent().add_child(dog)
	Sound.play(&"bark", 0.05)
	queue_free()
