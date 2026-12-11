class_name Farm
extends RefCounted
## Hydra's farm, behind the cottage (src/world/overworld/farm_top.tscn). The
## field there (src/entities/objects/farm_field.gd) is grass until the hero
## works it: facing a patch and pressing the sword button tills it, plants a
## seed, waters it, and picks the crop once it is ready. A watered crop grows
## one day each midnight (sleeping in the cottage bed gets there sooner);
## rain waters the whole field. Picked crops are carried until the hero drops
## them in the shipping bin (src/entities/objects/shipping_bin.gd), which pays
## their worth in coins. Seeds come from the seed stand, five to a packet.
## What each crop is: data/items/crops.json.
##
## Sprinklers (sold at the seed stand, one after another) water the 5 x 5
## patches round them every morning. Everything here is kept in the saved
## game.

## What the sword button does to a patch, shown over it.
const TILL := &"till"
const PLANT := &"plant"
const WATER := &"water"
const HARVEST := &"harvest"
const NO_SEEDS := &"no_seeds"
## The item id of a sprinkler (a ShopItem at the seed stand).
const SPRINKLER := &"sprinkler"
## The end of a seed's item id: &"turnip_seeds" are turnip seeds.
const SEED_END := "_seeds"
## The most seeds or crops of one kind the hero can carry.
const MAX_PER_KIND := 99
## The sprinklers: the flag that is set when one is bought, and its patch
## in the field of farm_top.tscn.
const SPRINKLERS: Dictionary[StringName, Vector2i] = {
	&"farm_sprinkler_1": Vector2i(10, 6),
	&"farm_sprinkler_2": Vector2i(21, 6),
	&"farm_sprinkler_3": Vector2i(10, 11),
	&"farm_sprinkler_4": Vector2i(21, 11),
}
## How many patches a sprinkler reaches each way.
const SPRINKLER_REACH := 2
const CROPS_FILE := "res://data/items/crops.json"

## Every worked patch: its cell, then {"crop": a crop id or &"" for bare
## soil, "age": watered days grown, "wet": watered today}.
static var plots: Dictionary[Vector2i, Dictionary] = {}
## Seeds carried, by crop id.
static var seeds: Dictionary[StringName, int] = {}
## Picked crops carried, by crop id, until they are shipped.
static var basket: Dictionary[StringName, int] = {}
## How many crops have been shipped in all.
static var shipped: int = 0
## The kind of seed planted first (the last kind bought).
static var chosen: StringName = &""
## The day (DayNight.day()) the farm was last brought up to date.
static var last_day: int = 0

static var _crops: Array[Dictionary] = []


## A new game: a field of grass, nothing carried.
static func reset() -> void:
	plots.clear()
	seeds.clear()
	basket.clear()
	shipped = 0
	chosen = &""
	last_day = 0


## Every crop of data/items/crops.json, in order (read once).
static func all_crops() -> Array[Dictionary]:
	if _crops.is_empty():
		var text := FileAccess.get_file_as_string(CROPS_FILE)
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary and (parsed as Dictionary).get("crops") is Array:
			for entry: Variant in (parsed as Dictionary)["crops"] as Array:
				if entry is Dictionary:
					_crops.append(entry as Dictionary)
	return _crops


## The entry of data/items/crops.json for this crop id, or {}.
static func crop_data(crop: StringName) -> Dictionary:
	for entry: Dictionary in all_crops():
		if StringName(str(entry.get("id", ""))) == crop:
			return entry
	return {}


## The crop whose seeds have this item id (&"turnip_seeds" -> &"turnip"), or
## &"" when it is not a seed.
static func crop_of_seed(item_id: StringName) -> StringName:
	var text := str(item_id)
	if not text.ends_with(SEED_END):
		return &""
	var crop := StringName(text.trim_suffix(SEED_END))
	return crop if not crop_data(crop).is_empty() else &""


## Gives the hero seeds or a sprinkler (bought at the seed stand; a sprinkler
## is kept as the flag its ShopItem sets when sold). False when item_id is
## neither.
static func give(item_id: StringName, amount: int) -> bool:
	if item_id == SPRINKLER:
		return true
	var crop := crop_of_seed(item_id)
	if crop == &"":
		return false
	seeds[crop] = mini(int(seeds.get(crop, 0)) + amount, MAX_PER_KIND)
	chosen = crop
	return true


## The seed the next PLANT uses: the chosen kind while any is left, else the
## first kind the hero has. &"" when the hero has no seeds.
static func seed_to_plant() -> StringName:
	if int(seeds.get(chosen, 0)) > 0:
		return chosen
	for entry: Dictionary in all_crops():
		var crop := StringName(str(entry.get("id", "")))
		if int(seeds.get(crop, 0)) > 0:
			return crop
	return &""


## Brings the farm up to today: each midnight since it was last looked at,
## every watered crop grows a day and the soil dries; then the sprinklers
## water their patches. True if anything changed.
static func catch_up() -> bool:
	var today := DayNight.day()
	if last_day >= today:
		return false
	while last_day < today:
		last_day += 1
		_new_day()
	return true


## How far the crop on a patch has grown: -1 no crop, 0 seeds, 1 a sprout,
## 2 a young plant, 3 ready to pick.
static func stage(cell: Vector2i) -> int:
	var plot: Dictionary = plots.get(cell, {})
	var crop := StringName(str(plot.get("crop", "")))
	if crop == &"":
		return -1
	var days := maxi(int(crop_data(crop).get("days", 1)), 1)
	var age := int(plot.get("age", 0))
	if age >= days:
		return 3
	if age <= 0:
		return 0
	return 1 if age * 2 < days else 2


## What the sword button would do to this patch: TILL, PLANT, WATER,
## HARVEST, NO_SEEDS (bare soil, but no seeds), or &"" (nothing: a growing
## crop that is watered already, or a sprinkler).
static func action_at(cell: Vector2i) -> StringName:
	if sprinkler_at(cell):
		return &""
	if not plots.has(cell):
		return TILL
	var growth := stage(cell)
	if growth < 0:
		return PLANT if seed_to_plant() != &"" else NO_SEEDS
	if growth == 3:
		return HARVEST
	return &"" if bool(plots[cell].get("wet", false)) else WATER


## Does what action_at() says to the patch and returns it (&"" for nothing).
## A picked crop goes into the basket.
static func work(cell: Vector2i) -> StringName:
	var action := action_at(cell)
	match action:
		TILL:
			plots[cell] = {"crop": &"", "age": 0, "wet": Weather.is_raining()}
		PLANT:
			var crop := seed_to_plant()
			seeds[crop] = int(seeds[crop]) - 1
			if int(seeds[crop]) <= 0:
				seeds.erase(crop)
			plots[cell]["crop"] = crop
			plots[cell]["age"] = 0
		WATER:
			plots[cell]["wet"] = true
		HARVEST:
			_pick(cell)
	return action


## Waters every worked patch (rain). True if any was dry.
static func water_all() -> bool:
	var changed := false
	for cell: Vector2i in plots:
		if not bool(plots[cell].get("wet", false)):
			plots[cell]["wet"] = true
			changed = true
	return changed


## True if a bought sprinkler stands on this patch.
static func sprinkler_at(cell: Vector2i) -> bool:
	for flag: StringName in SPRINKLERS:
		if SPRINKLERS[flag] == cell and GameState.has_flag(flag):
			return true
	return false


## How many crops the hero carries.
static func basket_count() -> int:
	var count := 0
	for crop: StringName in basket:
		count += int(basket[crop])
	return count


## Sells every carried crop: adds their worth to the coins and returns it.
static func ship_all() -> int:
	var worth := 0
	for crop: StringName in basket:
		worth += int(basket[crop]) * int(crop_data(crop).get("coins", 0))
	shipped += basket_count()
	basket.clear()
	GameState.add_coins(worth)
	return worth


## Writes the farm into a save file.
static func save_into(file: ConfigFile) -> void:
	var saved := {}
	for cell: Vector2i in plots:
		var plot: Dictionary = plots[cell]
		saved["%d,%d" % [cell.x, cell.y]] = [
			str(plot.get("crop", "")), int(plot.get("age", 0)), bool(plot.get("wet", false))
		]
	file.set_value("farm", "plots", saved)
	file.set_value("farm", "seeds", _plain(seeds))
	file.set_value("farm", "basket", _plain(basket))
	file.set_value("farm", "shipped", shipped)
	file.set_value("farm", "chosen", str(chosen))
	file.set_value("farm", "day", last_day)


## Reads the farm from a save file (an older save without one: bare grass,
## brought up to the day it was saved on).
static func load_from(file: ConfigFile) -> void:
	reset()
	last_day = DayNight.day()
	var day: Variant = file.get_value("farm", "day", last_day)
	if day is int:
		last_day = mini(int(day), last_day)
	var saved: Variant = file.get_value("farm", "plots", {})
	if saved is Dictionary:
		for key: Variant in saved as Dictionary:
			_load_plot(str(key), (saved as Dictionary)[key])
	_load_counts(file.get_value("farm", "seeds", {}), seeds)
	_load_counts(file.get_value("farm", "basket", {}), basket)
	var count: Variant = file.get_value("farm", "shipped", 0)
	shipped = maxi(int(count), 0) if count is int else 0
	var kind := StringName(str(file.get_value("farm", "chosen", "")))
	chosen = kind if not crop_data(kind).is_empty() else &""


static func _new_day() -> void:
	for cell: Vector2i in plots:
		var plot: Dictionary = plots[cell]
		var crop := StringName(str(plot.get("crop", "")))
		if crop != &"" and bool(plot.get("wet", false)):
			var days := int(crop_data(crop).get("days", 1))
			plot["age"] = mini(int(plot.get("age", 0)) + 1, days)
		plot["wet"] = false
	for flag: StringName in SPRINKLERS:
		if not GameState.has_flag(flag):
			continue
		var centre := SPRINKLERS[flag]
		for cell: Vector2i in plots:
			var reach := (cell - centre).abs()
			if maxi(reach.x, reach.y) <= SPRINKLER_REACH:
				plots[cell]["wet"] = true


# Picks the crop on a patch: it goes into the basket, and the patch is bare
# soil again, or (a crop that grows back) a young plant.
static func _pick(cell: Vector2i) -> void:
	var plot: Dictionary = plots[cell]
	var crop := StringName(str(plot.get("crop", "")))
	basket[crop] = mini(int(basket.get(crop, 0)) + 1, MAX_PER_KIND)
	var data := crop_data(crop)
	var regrow := int(data.get("regrow", 0))
	if regrow > 0:
		plot["age"] = maxi(int(data.get("days", 1)) - regrow, 1)
	else:
		plot["crop"] = &""
		plot["age"] = 0


static func _load_plot(key: String, value: Variant) -> void:
	var parts := key.split(",")
	if parts.size() != 2 or not value is Array or (value as Array).size() != 3:
		return
	var crop := StringName(str((value as Array)[0]))
	if crop != &"" and crop_data(crop).is_empty():
		crop = &""
	var age: Variant = (value as Array)[1]
	var cell := Vector2i(parts[0].to_int(), parts[1].to_int())
	plots[cell] = {
		"crop": crop,
		"age": clampi(int(age), 0, 99) if age is int else 0,
		"wet": bool((value as Array)[2]),
	}


static func _load_counts(saved: Variant, into: Dictionary[StringName, int]) -> void:
	if not saved is Dictionary:
		return
	for kind: Variant in saved as Dictionary:
		var amount: Variant = (saved as Dictionary)[kind]
		var crop := StringName(str(kind))
		if amount is int and int(amount) > 0 and not crop_data(crop).is_empty():
			into[crop] = mini(int(amount), MAX_PER_KIND)


static func _plain(counts: Dictionary[StringName, int]) -> Dictionary:
	var plain := {}
	for kind: StringName in counts:
		plain[str(kind)] = counts[kind]
	return plain
