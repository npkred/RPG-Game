extends Node
## Remembers the current adventure: hearts, pieces of heart, items, coins, keys,
## potions, bombs, scrap, everything already done (opened chests and doors, broken
## crystals, defeated bosses), the time played and the number of foes defeated.
## What the hero keeps at home (the storage chest) is kept by Home
## (src/core/home.gd), its furniture by Decor (src/core/decor.gd), Hydra's
## outfit by Outfits (src/core/outfits.gd); all are saved in the same file.
## The hero's level and stats are kept by HeroStats (src/autoload/
## hero_stats.gd) and saved in the same file.
##
## save_game() writes all of it, with the room the hero entered last, into
## user://save_game.cfg; load_game() reads it back (CONTINUE on the title
## screen). The Game saves by itself on entering a room and on finding
## something. Delete the file to forget the saved adventure.
##
## This script is an autoload, so every other script can use it by its name,
## GameState (Project > Project Settings > Globals lists it).

## The hero's hearts changed (damage, healing or a new heart container).
signal health_changed(health: int, max_health: int)
## The hero picked up an item from a chest.
signal item_obtained(item_id: StringName)
## The number of coins, keys, potions or bombs changed.
signal counters_changed
## A potion was drunk because the last heart was lost.
signal potion_used
## Something wants a message box on screen.
signal message_requested(text: String)
## A villager starts a conversation (the Game shows it in the dialogue box,
## with the speaker's portrait when there is one).
signal dialogue_requested(speaker: String, lines: PackedStringArray, portrait: Texture2D)
## The hero has no hearts left.
signal player_died
## A boss was beaten.
signal boss_defeated(boss_id: StringName)
## Hydra put on another outfit (src/core/outfits.gd).
signal outfit_changed

## Hearts at the start of a new game.
const START_MAX_HEALTH := 3
## The most coins the hero can carry.
const MAX_COINS := 99999
## The most bombs the hero can carry, and with the big bomb bag.
const MAX_BOMBS := 20
const BAG_BOMBS := 40
## Pieces of heart that make one more heart.
const PIECES_PER_HEART := 4
## The most scrap the hero can carry.
const MAX_SCRAP := 99
const DEFAULT_SAVE_PATH := "user://save_game.cfg"
## Written into the save file, so a later version of the game can tell old
## saves apart.
const SAVE_VERSION := 1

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
var bombs: int = 0
## Pieces of heart towards the next heart (0 to PIECES_PER_HEART - 1).
var heart_pieces: int = 0
## Scrap: beaten foes drop it (src/entities/pickups/scrap_pickup.gd), and
## Hedda the smith asks for it with her coins (src/entities/objects/
## shop_item.gd).
var scrap: int = 0
## The steel plates of the hero's mail still in place (src/core/armor.gd).
## Not saved: they are all back in place when a game is loaded.
var armor_plates: int = 0
## Seconds played in this adventure (the Game counts them, not while paused).
var play_time: float = 0.0
## Seconds the clock of the day was moved on by sleeping (the cottage bed,
## src/entities/objects/bed.gd). The time of day counts them as well as the
## time played (src/core/day_night.gd); the time played does not.
var time_slept: float = 0.0
## Enemies and bosses defeated in this adventure.
var foes_defeated: int = 0
## How many enemies of each kind were defeated, by kind (the file name of the
## enemy's scene, see src/core/bestiary.gd). The CREATURES page shows them.
var defeated: Dictionary[StringName, int] = {}
## The bounty board (src/core/bounties.gd): for each bounty put up, by its id,
## how many of its kind of creature had been beaten when it went up.
var bounty_marks: Dictionary[StringName, int] = {}
## Elite creatures beaten (src/entities/enemies/enemy.gd), for the feats.
var elites_defeated: int = 0
## The fish in the hero's bag: how many of each kind (src/core/fish_bag.gd).
var catches: Dictionary[StringName, int] = {}
## Where the adventure is saved. The game tests use a file of their own.
var save_path: String = DEFAULT_SAVE_PATH


## Forgets everything and starts over.
func new_game() -> void:
	max_health = START_MAX_HEALTH
	health = max_health
	items.clear()
	flags.clear()
	coins = 0
	keys = 0
	potions = 0
	bombs = 0
	heart_pieces = 0
	scrap = 0
	armor_plates = 0
	play_time = 0.0
	time_slept = 0.0
	foes_defeated = 0
	defeated.clear()
	bounty_marks.clear()
	elites_defeated = 0
	catches.clear()
	Home.reset()
	Decor.reset()
	Farm.reset()
	Outfits.reset()
	HeroStats.reset()
	health_changed.emit(health, max_health)
	counters_changed.emit()


func has_item(item_id: StringName) -> bool:
	return items.has(item_id)


## Gives an item found in a chest and shows its message. amount: how many,
## for counted items (coins, keys, potions, bombs, pieces of heart). announce:
## off = no message.
func give_item(item_id: StringName, amount: int = 1, announce: bool = true) -> void:
	if Farm.give(item_id, amount):
		item_obtained.emit(item_id)
		return
	match item_id:
		Items.COINS:
			add_coins(amount)
		Items.KEY:
			keys += amount
			counters_changed.emit()
		Items.POTION:
			potions += amount
			counters_changed.emit()
		Items.BOMBS:
			bombs = mini(bombs + amount, _bomb_limit())
			counters_changed.emit()
		Items.BOMB_BAG:
			items[item_id] = true
			bombs = mini(bombs + Items.BOMB_BAG_FILL, _bomb_limit())
			counters_changed.emit()
		Items.HEART_CONTAINER:
			add_heart_container()
		Items.MEAL:
			restore_full_health()
		Items.MAIL:
			# New mail (or mail tempered by Hedda): every plate in place.
			items[item_id] = true
			Armor.fill()
		Items.HEART_PIECE:
			heart_pieces += amount
			while heart_pieces >= PIECES_PER_HEART:
				heart_pieces -= PIECES_PER_HEART
				add_heart_container()
			counters_changed.emit()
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


## Uses up one bomb. Returns false if the hero has none.
func use_bomb() -> bool:
	if bombs <= 0:
		return false
	bombs -= 1
	counters_changed.emit()
	return true


func has_flag(flag_id: StringName) -> bool:
	return flags.has(flag_id)


func set_flag(flag_id: StringName) -> void:
	flags[flag_id] = true


func show_message(text: String) -> void:
	message_requested.emit(text)


## Shows a conversation in the dialogue box, one line at a time, while the
## world waits. portrait: the speaker's portrait (three 96 x 96 frames: mouth
## shut, talking, blinking), or null for none.
func start_dialogue(speaker: String, lines: PackedStringArray, portrait: Texture2D = null) -> void:
	dialogue_requested.emit(speaker, lines, portrait)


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
	armor_plates = Armor.max_plates()
	health_changed.emit(health, max_health)


func add_heart_container() -> void:
	max_health += 1
	health = max_health
	health_changed.emit(health, max_health)


## A boss fell. One with no Boss Id (a boss in the Champion's Trial, which can
## be fought again) is not remembered and says nothing.
func defeat_boss(boss_id: StringName) -> void:
	if boss_id == &"":
		return
	set_flag(boss_id)
	boss_defeated.emit(boss_id)


## True when there is a saved adventure to continue.
func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Saves the adventure (hearts, items, coins, keys, potions, bombs, scrap, the fish in the
## bag, everything done,
## the time played, the foes defeated and of which kinds, the bounties put up,
## and the room and entry point the hero used last) into save_path.
func save_game() -> void:
	var file := ConfigFile.new()
	file.set_value("game", "version", SAVE_VERSION)
	file.set_value("game", "room", RoomManager.current_room_path)
	file.set_value("game", "entry", String(RoomManager.current_entry))
	file.set_value("hero", "max_health", max_health)
	file.set_value("hero", "coins", coins)
	file.set_value("hero", "keys", keys)
	file.set_value("hero", "potions", potions)
	file.set_value("hero", "bombs", bombs)
	file.set_value("hero", "heart_pieces", heart_pieces)
	file.set_value("hero", "scrap", scrap)
	file.set_value("hero", "items", PackedStringArray(items.keys()))
	file.set_value("hero", "catches", catches)
	file.set_value("world", "done", PackedStringArray(flags.keys()))
	file.set_value("stats", "play_time", floori(play_time))
	file.set_value("stats", "time_slept", floori(time_slept))
	file.set_value("stats", "foes_defeated", foes_defeated)
	file.set_value("stats", "defeated", defeated)
	file.set_value("stats", "bounty_marks", bounty_marks)
	file.set_value("stats", "elites_defeated", elites_defeated)
	Home.save_into(file)
	Decor.save_into(file)
	Farm.save_into(file)
	Outfits.save_into(file)
	HeroStats.save_into(file)
	var error := file.save(save_path)
	if error != OK:
		push_warning("GameState: could not save the game (%s)." % error_string(error))


## Loads the saved adventure, with every heart full. Returns false, and
## changes nothing, when there is no save or it cannot be read.
func load_game() -> bool:
	var file := ConfigFile.new()
	if file.load(save_path) != OK:
		return false
	var room: Variant = file.get_value("game", "room", "")
	if not room is String or not ResourceLoader.exists(room as String):
		return false
	new_game()
	max_health = maxi(
		_number(file.get_value("hero", "max_health", START_MAX_HEALTH), START_MAX_HEALTH), 1
	)
	health = max_health
	coins = clampi(_number(file.get_value("hero", "coins", 0), 0), 0, MAX_COINS)
	keys = maxi(_number(file.get_value("hero", "keys", 0), 0), 0)
	potions = maxi(_number(file.get_value("hero", "potions", 0), 0), 0)
	var pieces := _number(file.get_value("hero", "heart_pieces", 0), 0)
	heart_pieces = clampi(pieces, 0, PIECES_PER_HEART - 1)
	scrap = clampi(_number(file.get_value("hero", "scrap", 0), 0), 0, MAX_SCRAP)
	for item: String in _names(file.get_value("hero", "items", [])):
		items[StringName(item)] = true
	# After the items: the big bomb bag holds more.
	bombs = clampi(_number(file.get_value("hero", "bombs", 0), 0), 0, _bomb_limit())
	for flag: String in _names(file.get_value("world", "done", [])):
		flags[StringName(flag)] = true
	# After the items and flags: the mail and whether it was tempered.
	armor_plates = Armor.max_plates()
	play_time = maxi(_number(file.get_value("stats", "play_time", 0), 0), 0)
	time_slept = maxi(_number(file.get_value("stats", "time_slept", 0), 0), 0)
	foes_defeated = maxi(_number(file.get_value("stats", "foes_defeated", 0), 0), 0)
	elites_defeated = maxi(_number(file.get_value("stats", "elites_defeated", 0), 0), 0)
	var kinds: Variant = file.get_value("stats", "defeated", {})
	if kinds is Dictionary:
		for kind: Variant in kinds as Dictionary:
			defeated[StringName(str(kind))] = maxi(_number((kinds as Dictionary)[kind], 0), 0)
	var marks: Variant = file.get_value("stats", "bounty_marks", {})
	if marks is Dictionary:
		for bounty: Variant in marks as Dictionary:
			var mark := maxi(_number((marks as Dictionary)[bounty], 0), 0)
			bounty_marks[StringName(str(bounty))] = mark
	var caught: Variant = file.get_value("hero", "catches", {})
	if caught is Dictionary:
		for fish: Variant in caught as Dictionary:
			var amount := clampi(_number((caught as Dictionary)[fish], 0), 0, FishBag.MAX_PER_KIND)
			if amount > 0:
				catches[StringName(str(fish))] = amount
	Home.load_from(file)
	Decor.load_from(file)
	Farm.load_from(file)
	Outfits.load_from(file)
	HeroStats.load_from(file)
	RoomManager.current_room_path = room as String
	RoomManager.current_entry = StringName(str(file.get_value("game", "entry", "")))
	health_changed.emit(health, max_health)
	counters_changed.emit()
	return true


## Forgets the saved adventure.
func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(save_path)


# A whole number from the save file, or fallback when it holds something else.
func _number(value: Variant, fallback: int) -> int:
	return value as int if value is int else fallback


# A list of names from the save file (empty when it holds something else).
func _names(value: Variant) -> PackedStringArray:
	return value as PackedStringArray if value is PackedStringArray else PackedStringArray()


# The most bombs the hero can carry now.
func _bomb_limit() -> int:
	return BAG_BOMBS if has_item(Items.BOMB_BAG) else MAX_BOMBS
