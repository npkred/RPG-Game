class_name FishBag
extends RefCounted
## The catch the hero carries. A fish landed with the rod goes into the bag
## (GameState.catches, kept in the saved game) until it is sold to someone
## who buys fish (a villager with Buys Catch on, such as Maren on the Sunny
## Shore). The FISH page of the HERO screen (Tab, src/ui/menus/fish_page.gd)
## shows the catch and what it is worth. What each fish is worth: data/items/fish.json.
##
## Each day (DayNight.day()) one kind of fish is the catch of the day: it
## sells for DAY_BONUS times its worth. Never junk, and never a fish that
## needs others caught first (the golden carp, the starfin).

## The most fish of one kind the bag holds.
const MAX_PER_KIND := 99
## The catch of the day sells for this many times its worth.
const DAY_BONUS := 3
## What each kind of water is called in the tips of the FISH page.
const WATER_NAMES: Dictionary[String, String] = {
	"fresh": "PONDS AND RIVERS",
	"sea": "THE SEA",
	"lagoon": "WARM LAGOONS",
	"reef": "CORAL REEFS",
	"deep": "DEEP WATER OFF A DOCK",
}

static var _fish: Array[Dictionary] = []


## Every fish of data/items/fish.json, in order (read once).
static func all_fish() -> Array[Dictionary]:
	if _fish.is_empty():
		_fish = FishingGame.load_fish()
	return _fish


## The entry of data/items/fish.json for this id, or {} when there is none.
static func fish_data(fish_id: StringName) -> Dictionary:
	for entry: Dictionary in all_fish():
		if StringName(str(entry.get("id", ""))) == fish_id:
			return entry
	return {}


## What one fish of this kind is worth (data/items/fish.json).
static func value_of(fish_id: StringName) -> int:
	return int(fish_data(fish_id).get("coins", 0))


## What one fish of this kind sells for today: DAY_BONUS times its worth if
## it is the catch of the day.
static func price_of(fish_id: StringName) -> int:
	var bonus := DAY_BONUS if fish_id == catch_of_the_day() else 1
	return value_of(fish_id) * bonus


## The kind of fish that sells for DAY_BONUS times its worth today. A new one
## every day, going through them all.
static func catch_of_the_day() -> StringName:
	var kinds: Array[StringName] = []
	for entry: Dictionary in all_fish():
		if int(entry.get("coins", 0)) > 0 and not entry.has("needs"):
			kinds.append(StringName(str(entry.get("id", ""))))
	if kinds.is_empty():
		return &""
	return kinds[posmod(DayNight.day() * 5 + 2, kinds.size())]


## What a buyer of fish says about the catch of the day.
static func day_line() -> String:
	var fish := fish_data(catch_of_the_day())
	if fish.is_empty():
		return ""
	return (
		"TODAY'S CATCH OF THE DAY IS THE %s: I PAY THREE TIMES ITS WORTH FOR EVERY ONE!"
		% str(fish.get("name", ""))
	)


## How many fish of this kind are in the bag.
static func count(fish_id: StringName) -> int:
	return GameState.catches.get(fish_id, 0)


## Puts a fish in the bag. Returns false (and keeps nothing) when the fish is
## not worth keeping or the bag holds as many of its kind as it can.
static func add(fish_id: StringName) -> bool:
	if value_of(fish_id) <= 0 or count(fish_id) >= MAX_PER_KIND:
		return false
	GameState.catches[fish_id] = count(fish_id) + 1
	GameState.counters_changed.emit()
	return true


## How many fish are in the bag, of every kind.
static func total() -> int:
	var fish := 0
	for amount: int in GameState.catches.values():
		fish += amount
	return fish


## What the whole catch would sell for.
static func worth() -> int:
	var coins := 0
	for fish_id: StringName in GameState.catches:
		coins += count(fish_id) * price_of(fish_id)
	return coins


## The waters a fish bites in, as words ("PONDS AND RIVERS, THE SEA").
static func waters_text(fish: Dictionary) -> String:
	var names := PackedStringArray()
	for water: Variant in fish.get("waters", []):
		names.append(WATER_NAMES.get(str(water), str(water).to_upper()))
	return ", ".join(names)


## Sells the catch: every fish whose coins still fit in the purse. Returns
## what the buyer says: the sale, or that there is nothing to sell. The
## lines are empty when the bag is empty.
static func sell_all() -> PackedStringArray:
	var sold := 0
	var coins := 0
	for entry: Dictionary in all_fish():
		var fish_id := StringName(str(entry.get("id", "")))
		var value := price_of(fish_id)
		while count(fish_id) > 0 and GameState.coins + coins + value <= GameState.MAX_COINS:
			GameState.catches[fish_id] = count(fish_id) - 1
			sold += 1
			coins += value
		if count(fish_id) <= 0:
			GameState.catches.erase(fish_id)
	if sold == 0:
		if total() > 0:
			return PackedStringArray(["YOUR PURSE IS TOO FULL TO TAKE ANY MORE COINS!"])
		return PackedStringArray()
	GameState.add_coins(coins)
	Sound.play(&"coin", 0.0)
	var lines := PackedStringArray(
		["%d FISH! A FINE CATCH. HERE ARE %d COINS FOR THEM." % [sold, coins]]
	)
	if total() > 0:
		lines.append("YOUR PURSE IS FULL, SO KEEP THE REST FOR NOW.")
	return lines
