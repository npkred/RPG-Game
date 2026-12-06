extends Node
## Remembers the current adventure: hearts, items, coins, keys, potions and
## everything already done (opened chests and doors, broken crystals, defeated
## bosses).
##
## This script is an autoload, so every other script can use it by its name,
## GameState (Project > Project Settings > Globals lists it).

## The hero's hearts changed (damage, healing or a new heart container).
signal health_changed(health: int, max_health: int)
## The hero picked up an item from a chest.
signal item_obtained(item_id: StringName)
## The number of coins, keys or potions changed.
signal counters_changed
## A potion was drunk because the last heart was lost.
signal potion_used
## Something wants a message box on screen.
signal message_requested(text: String)
## The hero has no hearts left.
signal player_died
## A boss was beaten.
signal boss_defeated(boss_id: StringName)

## Hearts at the start of a new game.
const START_MAX_HEALTH := 3
## The most coins the hero can carry.
const MAX_COINS := 999

var max_health: int = START_MAX_HEALTH
var health: int = START_MAX_HEALTH
## Items the hero owns. Keys are item ids from src/core/items.gd.
var items: Dictionary[StringName, bool] = {}
## Things that happened once and must stay that way, such as an opened chest.
## Keys are the ids given to chests, crystals and bosses in the room scenes.
var flags: Dictionary[StringName, bool] = {}
var coins: int = 0
var keys: int = 0
var potions: int = 0


## Forgets everything and starts over.
func new_game() -> void:
	max_health = START_MAX_HEALTH
	health = max_health
	items.clear()
	flags.clear()
	coins = 0
	keys = 0
	potions = 0
	health_changed.emit(health, max_health)
	counters_changed.emit()


func has_item(item_id: StringName) -> bool:
	return items.has(item_id)


## Gives an item found in a chest and shows its message. amount: how many,
## for counted items (coins, keys, potions). announce: off = no message.
func give_item(item_id: StringName, amount: int = 1, announce: bool = true) -> void:
	match item_id:
		Items.COINS:
			add_coins(amount)
		Items.KEY:
			keys += amount
			counters_changed.emit()
		Items.POTION:
			potions += amount
			counters_changed.emit()
		Items.HEART_CONTAINER:
			add_heart_container()
		_:
			items[item_id] = true
	item_obtained.emit(item_id)
	if announce:
		show_message(Items.found_message(item_id, amount))


func add_coins(amount: int) -> void:
	coins = clampi(coins + amount, 0, MAX_COINS)
	counters_changed.emit()


## Pays with coins. Returns false (and pays nothing) if there are not enough.
func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	counters_changed.emit()
	return true


## Uses up one key. Returns false if the hero has none.
func use_key() -> bool:
	if keys <= 0:
		return false
	keys -= 1
	counters_changed.emit()
	return true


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
	if health == 0 and potions > 0:
		# A potion saves the hero: it is drunk by itself and fills every heart.
		potions -= 1
		health = max_health
		counters_changed.emit()
		potion_used.emit()
		show_message("YOU DRANK A POTION!\nYOUR HEARTS ARE FULL AGAIN.")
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
