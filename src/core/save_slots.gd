class_name SaveSlots
extends RefCounted
## Three adventures can be saved side by side, one in each save slot. The
## title screen lists them when CONTINUE or NEW GAME is picked. Slot 1 is
## the file a saved game used before there were slots (save_game.cfg in
## Godot's user:// folder), so an old save shows up there; slots 2 and 3 are
## save_game_2.cfg and save_game_3.cfg. GameState saves into the slot that
## use() picked last.

## How many save slots there are.
const COUNT := 3
## Shown after a slot whose adventure has been won.
const WON_MARK := "  *"
## Shown after the slot's number for an adventure played in Hero Mode.
const HERO_MARK := " (HERO)"

## The start of every slot's file name for the player's own saves.
const DEFAULT_BASE := "user://save_game"

## The start of every slot's file name (the tests use their own).
static var base: String = DEFAULT_BASE


## The save file of a slot (1 to COUNT).
static func path_of(slot: int) -> String:
	if slot <= 1:
		return base + ".cfg"
	return "%s_%d.cfg" % [base, slot]


## Plays in a slot from now on: GameState saves and loads there.
static func use(slot: int) -> void:
	GameState.save_path = path_of(clampi(slot, 1, COUNT))


## True when the slot holds a saved adventure.
static func is_used(slot: int) -> bool:
	return FileAccess.file_exists(path_of(slot))


## True when any slot holds a saved adventure.
static func any_used() -> bool:
	for slot: int in range(1, COUNT + 1):
		if is_used(slot):
			return true
	return false


## The slot saved most recently (1 when none is used).
static func latest() -> int:
	var newest := 1
	var newest_time := -1
	for slot: int in range(1, COUNT + 1):
		if is_used(slot):
			var time := FileAccess.get_modified_time(path_of(slot))
			if time > newest_time:
				newest = slot
				newest_time = time
	return newest


## True when the slot holds an adventure that has been won.
static func is_won(slot: int) -> bool:
	return String(ShipEscape.ESCAPED_FLAG) in _flags_of(slot)


## The line the title shows for a slot: "SLOT 1: LEVEL 7, 2:15, VILLAGE",
## with a star once the adventure is won and "(HERO)" for one played in Hero
## Mode, or "SLOT 2: EMPTY".
static func describe(slot: int) -> String:
	var file := ConfigFile.new()
	if not is_used(slot) or file.load(path_of(slot)) != OK:
		return "SLOT %d: EMPTY" % slot
	var level: Variant = file.get_value("level", "level", 1)
	var seconds: Variant = file.get_value("stats", "play_time", 0)
	var place := WorldMap.place_of(str(file.get_value("game", "room", "")))
	var flags := _flags_of(slot)
	var text := (
		"SLOT %d%s: LEVEL %d, %s"
		% [
			slot,
			HERO_MARK if String(HeroMode.FLAG) in flags else "",
			level as int if level is int else 1,
			PlayStats.time_text(seconds as int if seconds is int else 0),
		]
	)
	if place != "":
		text += ", " + _place_name(place)
	if String(ShipEscape.ESCAPED_FLAG) in flags:
		text += WON_MARK
	return text


# The saved flags of the adventure in a slot (none for an empty slot).
static func _flags_of(slot: int) -> PackedStringArray:
	var file := ConfigFile.new()
	if not is_used(slot) or file.load(path_of(slot)) != OK:
		return PackedStringArray()
	var done: Variant = file.get_value("world", "done", PackedStringArray())
	return done as PackedStringArray if done is PackedStringArray else PackedStringArray()


# The name the map gives a place ("VILLAGE").
static func _place_name(id: String) -> String:
	for place: Dictionary in WorldMap.load_data().get("places", []):
		if str(place.get("id", "")) == id:
			return str(place.get("name", id))
	return id.to_upper()
