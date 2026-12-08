class_name DigSpot
extends Node2D
## Something buried in a top-down room, where nothing shows. Only the hero's
## dog (src/entities/npcs/dog.gd) can smell it: when the hero comes near, the
## dog runs to the spot and digs, and Item and Amount pop out. Each spot is
## dug up once (Pickup Id, one of SPOTS) and leaves a small hole. The node's
## position is the middle of the spot, on open ground the dog can reach.

const SPOTS: Array[StringName] = [
	&"dug_village", &"dug_woods", &"dug_fields", &"dug_shore", &"dug_hollow", &"dug_ring"
]
const HOLE_COLOR := Color(0.24, 0.16, 0.1)
const RIM_COLOR := Color(0.48, 0.35, 0.21)
## Half the width and half the height of the hole left behind (pixels).
const HOLE_SIZE := Vector2(7, 3)

## One of SPOTS, used by no other spot.
@export var pickup_id: StringName = &""
## An item id from src/core/items.gd (coins, potion ...) and how many.
@export var item_id: StringName = &"coins"
@export var amount: int = 10

var _dug: bool = false


func _ready() -> void:
	_dug = pickup_id != &"" and GameState.has_flag(pickup_id)
	if not _dug:
		add_to_group(Dog.BURIED_GROUP)


## True once the dog has dug it up.
func is_dug() -> bool:
	return _dug


## Digs it up: earth flies, the item pops out with a message, a hole stays.
func dig_up() -> void:
	if _dug:
		return
	_dug = true
	remove_from_group(Dog.BURIED_GROUP)
	if pickup_id != &"":
		GameState.set_flag(pickup_id)
	var earth := Debris.new()
	earth.color = RIM_COLOR
	earth.pieces = 12
	earth.spread = Vector2(8, 4)
	earth.position = position
	get_parent().add_child(earth)
	Sound.play(&"item_get", 0.0)
	GameState.give_item(item_id, amount, false)
	GameState.show_message("YOUR DOG DIGS SOMETHING UP!\n" + Items.found_message(item_id, amount))
	queue_redraw()


func _draw() -> void:
	if not _dug:
		return
	# A small hole with a rim of earth thrown up round it.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, HOLE_SIZE.y / HOLE_SIZE.x))
	draw_circle(Vector2.ZERO, HOLE_SIZE.x + 2.0, RIM_COLOR)
	draw_circle(Vector2(0, 1), HOLE_SIZE.x, HOLE_COLOR)
