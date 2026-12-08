class_name FishBag
extends RefCounted
## The catch the hero carries. A fish landed with the rod goes into the bag
## (GameState.catches, kept in the saved game) until it is sold to someone
## who buys fish (a villager with Buys Catch on, such as Maren on the Sunny
## Shore). The BAG screen (Tab, src/ui/menus/bag_menu.gd) shows the catch
## and what it is worth. What each fish is worth: data/items/fish.json.

## The most fish of one kind the bag holds.
const MAX_PER_KIND := 99
## What each kind of water is called on the BAG screen.
const WATER_NAMES: Dictionary[String, String] = {
	"fresh": "PONDS AND RIVERS",
	"sea": "THE SEA",
	"alien": "ALIEN POOLS",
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


## What one fish of this kind sells for.
static func value_of(fish_id: StringName) -> int:
	return int(fish_data(fish_id).get("coins", 0))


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
		coins += count(fish_id) * value_of(fish_id)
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
		var value := value_of(fish_id)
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
