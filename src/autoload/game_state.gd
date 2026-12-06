extends Node
## Remembers the current adventure: hearts, items and everything already done
## (opened chests, broken crystals, defeated bosses).
##
## This script is an autoload, so every other script can use it by its name,
## GameState (Project > Project Settings > Globals lists it).

## The hero's hearts changed (damage, healing or a new heart container).
signal health_changed(health: int, max_health: int)
## The hero picked up an item from a chest.
signal item_obtained(item_id: StringName)
## Something wants a message box on screen.
signal message_requested(text: String)
## The hero has no hearts left.
signal player_died
## A boss was beaten.
signal boss_defeated(boss_id: StringName)

## Hearts at the start of a new game.
const START_MAX_HEALTH := 3

var max_health: int = START_MAX_HEALTH
var health: int = START_MAX_HEALTH
## Items the hero owns. Keys are item ids from src/core/items.gd.
var items: Dictionary[StringName, bool] = {}
## Things that happened once and must stay that way, such as an opened chest.
## Keys are the ids given to chests, crystals and bosses in the room scenes.
var flags: Dictionary[StringName, bool] = {}


## Forgets everything and starts over.
func new_game() -> void:
	max_health = START_MAX_HEALTH
	health = max_health
	items.clear()
	flags.clear()
	health_changed.emit(health, max_health)


func has_item(item_id: StringName) -> bool:
	return items.has(item_id)


func give_item(item_id: StringName) -> void:
	items[item_id] = true
	item_obtained.emit(item_id)
	show_message(Items.found_message(item_id))


func has_flag(flag_id: StringName) -> bool:
	return flags.has(flag_id)


func set_flag(flag_id: StringName) -> void:
	flags[flag_id] = true


func show_message(text: String) -> void:
	message_requested.emit(text)


func damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		player_died.emit()


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func restore_full_health() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func add_heart_container() -> void:
	max_health += 1
	health = max_health
	health_changed.emit(health, max_health)


func defeat_boss(boss_id: StringName) -> void:
	set_flag(boss_id)
	boss_defeated.emit(boss_id)
