class_name Home
extends RefCounted
## The hero's home, the Cozy Cottage in Meadow Village: what lies in its
## storage chest (src/entities/objects/storage_chest.gd). Kept in the saved
## game: GameState calls reset(), save_into() and load_from().
##
## The chest keeps the counted things the hero carries: potions, bombs, alien
## scrap and fish of every kind. Storing moves them out of the bag into the
## chest; taking moves them back, up to what the bag can hold.

## The kinds the chest holds besides fish (fish are kept by their own ids,
## from data/items/fish.json).
const POTIONS := &"potions"
const BOMBS := &"bombs"
const SCRAP := &"scrap"
const GOODS: Array[StringName] = [POTIONS, BOMBS, SCRAP]
## The most of one kind the chest holds.
const MAX_STORED := 999
const SCRAP_ICON: Texture2D = preload("res://assets/ui/hud/hud_scrap.png")
const FISH_PICTURES: Texture2D = preload("res://assets/ui/menus/fishing_fish.png")
const FISH_PICTURE_SIZE := Vector2(32, 16)

## What lies in the storage chest: kind (see GOODS, or a fish id) -> how many.
static var stored: Dictionary[StringName, int] = {}


## Empties the chest (a new game).
static func reset() -> void:
	stored.clear()


## Writes what the home holds into a save file.
static func save_into(file: ConfigFile) -> void:
	file.set_value("home", "stored", stored.duplicate())


## Reads what the home holds from a save file (after reset()).
static func load_from(file: ConfigFile) -> void:
	reset()
	var saved: Variant = file.get_value("home", "stored", {})
	if not saved is Dictionary:
		return
	for kind: Variant in saved as Dictionary:
		var amount: Variant = (saved as Dictionary)[kind]
		if amount is int and int(amount) > 0 and is_storable(StringName(str(kind))):
			stored[StringName(str(kind))] = mini(int(amount), MAX_STORED)


## True if the chest can hold this kind: one of GOODS or a fish.
static func is_storable(kind: StringName) -> bool:
	return GOODS.has(kind) or not FishBag.fish_data(kind).is_empty()


## The kinds to show at the chest, in order: the goods, then every fish there
## is in the bag or in the chest.
static func kinds() -> Array[StringName]:
	var list: Array[StringName] = GOODS.duplicate()
	for entry: Dictionary in FishBag.all_fish():
		var fish := StringName(str(entry.get("id", "")))
		if in_bag(fish) > 0 or in_chest(fish) > 0:
			list.append(fish)
	return list


## How many of this kind are in the chest.
static func in_chest(kind: StringName) -> int:
	return int(stored.get(kind, 0))


## How many of this kind the hero carries.
static func in_bag(kind: StringName) -> int:
	match kind:
		POTIONS:
			return GameState.potions
		BOMBS:
			return GameState.bombs
		SCRAP:
			return GameState.scrap
	return int(GameState.catches.get(kind, 0))


## The most of this kind the bag holds.
static func bag_limit(kind: StringName) -> int:
	match kind:
		POTIONS:
			return MAX_STORED
		BOMBS:
			return (
				GameState.BAG_BOMBS if GameState.has_item(Items.BOMB_BAG) else GameState.MAX_BOMBS
			)
		SCRAP:
			return GameState.MAX_SCRAP
	return FishBag.MAX_PER_KIND


## Moves up to amount of this kind from the bag into the chest. Returns how
## many were moved.
static func store(kind: StringName, amount: int) -> int:
	var moved := mini(mini(amount, in_bag(kind)), MAX_STORED - in_chest(kind))
	if moved <= 0:
		return 0
	_set_bag(kind, in_bag(kind) - moved)
	stored[kind] = in_chest(kind) + moved
	return moved


## Moves up to amount of this kind from the chest into the bag, as far as the
## bag has room. Returns how many were moved.
static func take(kind: StringName, amount: int) -> int:
	var moved := mini(mini(amount, in_chest(kind)), bag_limit(kind) - in_bag(kind))
	if moved <= 0:
		return 0
	_set_bag(kind, in_bag(kind) + moved)
	stored[kind] = in_chest(kind) - moved
	if stored[kind] <= 0:
		stored.erase(kind)
	return moved


## What this kind is called at the chest.
static func name_of(kind: StringName) -> String:
	match kind:
		POTIONS:
			return "POTIONS"
		BOMBS:
			return "BOMBS"
		SCRAP:
			return "ALIEN SCRAP"
	return str(FishBag.fish_data(kind).get("name", kind)).to_upper()


## The picture of this kind: an icon for the goods, the fish's own picture
## (32 x 16) for a fish.
static func picture_of(kind: StringName) -> Texture2D:
	match kind:
		POTIONS:
			return Items.icon(Items.POTION)
		BOMBS:
			return Items.icon(Items.BOMBS)
		SCRAP:
			return SCRAP_ICON
	var index := 0
	for entry: Dictionary in FishBag.all_fish():
		if StringName(str(entry.get("id", ""))) == kind:
			var picture := AtlasTexture.new()
			picture.atlas = FISH_PICTURES
			picture.region = Rect2(Vector2(index * FISH_PICTURE_SIZE.x, 0), FISH_PICTURE_SIZE)
			return picture
		index += 1
	return null


static func _set_bag(kind: StringName, amount: int) -> void:
	match kind:
		POTIONS:
			GameState.potions = amount
		BOMBS:
			GameState.bombs = amount
		SCRAP:
			GameState.scrap = amount
		_:
			if amount > 0:
				GameState.catches[kind] = amount
			else:
				GameState.catches.erase(kind)
	GameState.counters_changed.emit()
