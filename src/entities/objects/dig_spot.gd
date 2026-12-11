class_name DigSpot
extends Node2D
## Something buried in a top-down room, where nothing shows. Only the hero's
## dog (src/entities/npcs/dog.gd) can smell it: when the hero comes near, the
## dog runs to the spot and digs, and Item and Amount pop out. Each spot is
## dug up once (Pickup Id, one of SPOTS) and leaves a small hole. The node's
## position is the middle of the spot, on open ground the dog can reach.
## A spot with Needs stays hidden even from the dog until that has happened,
## like the corsairs' hoard, which waits for Captain Vex's chart.

const SPOTS: Array[StringName] = [
	&"dug_sunhaven", &"dug_shore", &"dug_verdant", &"dug_coral", &"dug_ember", &"dug_hoard"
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
## Coins found with the item (0: none).
@export var coins: int = 0
## Only buried (and smelled by the dog) once this has happened: an item id or
## a flag, such as vex_chart. Empty: from the start.
@export var needs: StringName = &""
## Shown when it is dug up. Empty: the dog's usual message and the item's.
@export_multiline var message: String = ""

var _dug: bool = false


func _ready() -> void:
	_dug = pickup_id != &"" and GameState.has_flag(pickup_id)
	if not _dug and is_buried():
		add_to_group(Dog.BURIED_GROUP)


## True while there is something to dig up here: not dug up yet, and what it
## Needs has happened.
func is_buried() -> bool:
	return not _dug and (needs == &"" or Journal.has_happened(String(needs)))


## True once the dog has dug it up.
func is_dug() -> bool:
	return _dug


## Digs it up: earth flies, the item pops out with a message, a hole stays.
func dig_up() -> void:
	if not is_buried():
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
	if coins > 0:
		GameState.add_coins(coins)
	if message != "":
		GameState.show_message(message)
	else:
		var found := Items.found_message(item_id, amount)
		GameState.show_message("YOUR DOG DIGS SOMETHING UP!\n" + found)
	queue_redraw()


func _draw() -> void:
	if not _dug:
		return
	# A small hole with a rim of earth thrown up round it.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, HOLE_SIZE.y / HOLE_SIZE.x))
	draw_circle(Vector2.ZERO, HOLE_SIZE.x + 2.0, RIM_COLOR)
	draw_circle(Vector2(0, 1), HOLE_SIZE.x, HOLE_COLOR)
