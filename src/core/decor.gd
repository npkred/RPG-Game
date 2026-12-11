class_name Decor
extends RefCounted
## The furniture of the hero's home, the Cozy Cottage: the pieces the hero
## owns, and where each one stands. Kept in the saved game: GameState calls
## reset(), save_into() and load_from().
##
## Every piece there is, with its name, price, size and picture, is in
## data/world/furniture.json. Juniper sells them at Hearth & Home, the
## furniture shop on Market Row (src/ui/home/furniture_catalog.gd); a bought
## piece goes into the hero's furniture bag (owned). At the planning desk in
## the cottage (src/ui/home/decorate_mode.gd) the hero places pieces from the
## bag in the room, picks them up again and moves them about; the room itself
## (src/entities/objects/home_decor.gd) says where a piece may go.
##
## There are three kinds of piece: FLOOR pieces stand on the floor, RUG
## pieces lie under everything and are walked over, and WALL pieces hang on
## the wall. A new game starts with the furniture of "starter" in the JSON
## already in the cottage.

const DATA_FILE := "res://data/world/furniture.json"
const SHEET: Texture2D = preload("res://assets/sprites/objects/furniture.png")
const ICONS: Texture2D = preload("res://assets/ui/menus/furniture_icons.png")
## The size of one picture in ICONS, and how many there are in a row.
const ICON_SIZE := 24
const ICON_COLUMNS := 16
## The size of one cell of the room, in pixels.
const CELL := 32
const FLOOR := &"floor"
const RUG := &"rug"
const WALL := &"wall"
const KINDS: Array[StringName] = [FLOOR, RUG, WALL]
## The most of one piece the bag holds.
const MAX_OWNED := 99

## Pieces in the furniture bag (bought, or picked up, and not placed): id ->
## how many.
static var owned: Dictionary[StringName, int] = {}
## What stands in the cottage, in the order it was placed: each one is
## {"id": the piece, "cell": its top-left cell (Vector2i)}.
static var placed: Array[Dictionary] = []

static var _pieces: Array[Dictionary] = []
static var _index: Dictionary[StringName, int] = {}
static var _starter: Array[Dictionary] = []


## An empty bag and the starting furniture in the cottage (a new game).
static func reset() -> void:
	owned.clear()
	placed.clear()
	pieces()
	for spot: Dictionary in _starter:
		placed.append(spot.duplicate())


## Writes the bag and the furniture of the cottage into a save file.
static func save_into(file: ConfigFile) -> void:
	file.set_value("decor", "owned", owned.duplicate())
	var spots: Array = []
	for spot: Dictionary in placed:
		var cell: Vector2i = spot["cell"]
		spots.append([str(spot["id"]), cell.x, cell.y])
	file.set_value("decor", "placed", spots)


## Reads the bag and the furniture of the cottage from a save file. A game
## saved before there was furniture gets the starting furniture.
static func load_from(file: ConfigFile) -> void:
	reset()
	if not file.has_section("decor"):
		return
	owned.clear()
	placed.clear()
	var bag: Variant = file.get_value("decor", "owned", {})
	if bag is Dictionary:
		for id: Variant in bag as Dictionary:
			var amount: Variant = (bag as Dictionary)[id]
			if amount is int and int(amount) > 0 and _index.has(StringName(str(id))):
				owned[StringName(str(id))] = mini(int(amount), MAX_OWNED)
	var spots: Variant = file.get_value("decor", "placed", [])
	if not spots is Array:
		return
	for spot: Variant in spots as Array:
		if not spot is Array or (spot as Array).size() != 3:
			continue
		var parts := spot as Array
		var id := StringName(str(parts[0]))
		if _index.has(id) and parts[1] is int and parts[2] is int:
			placed.append({"id": id, "cell": Vector2i(int(parts[1]), int(parts[2]))})


## Every piece of data/world/furniture.json, in order (read once).
static func pieces() -> Array[Dictionary]:
	if _pieces.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE))
		if not parsed is Dictionary:
			push_warning("Decor: could not read %s." % DATA_FILE)
			return _pieces
		var data := parsed as Dictionary
		for entry: Variant in data.get("pieces", []) as Array:
			if entry is Dictionary:
				_index[StringName(str((entry as Dictionary).get("id", "")))] = _pieces.size()
				_pieces.append(entry as Dictionary)
		for spot: Variant in data.get("starter", []) as Array:
			if spot is Dictionary:
				var cell: Array = (spot as Dictionary).get("cell", [0, 0])
				var id := StringName(str((spot as Dictionary).get("id", "")))
				_starter.append({"id": id, "cell": Vector2i(int(cell[0]), int(cell[1]))})
	return _pieces


## The entry of data/world/furniture.json for this piece, or {}.
static func piece(id: StringName) -> Dictionary:
	pieces()
	return _pieces[_index[id]] if _index.has(id) else {}


## What kind of piece it is: FLOOR, RUG or WALL.
static func kind_of(id: StringName) -> StringName:
	return StringName(str(piece(id).get("kind", FLOOR)))


## How many cells it covers, wide and deep.
static func size_of(id: StringName) -> Vector2i:
	var size: Array = piece(id).get("size", [1, 1])
	return Vector2i(int(size[0]), int(size[1]))


## True if the hero cannot walk through it (only floor pieces can be solid).
static func is_solid(id: StringName) -> bool:
	return kind_of(id) == FLOOR and bool(piece(id).get("solid", true))


## How many pictures it has (2 for pieces that move: the second lies just
## right of the first on the sheet).
static func frames_of(id: StringName) -> int:
	return int(piece(id).get("frames", 1))


## Where picture number frame (0 or 1) of the piece is on SHEET.
static func region_of(id: StringName, frame: int = 0) -> Rect2:
	var region: Array = piece(id).get("region", [0, 0, CELL, CELL])
	var size := Vector2(float(region[2]), float(region[3]))
	return Rect2(Vector2(float(region[0]) + size.x * frame, float(region[1])), size)


## The small picture of the piece (ICON_SIZE square), for lists and tips.
static func icon(id: StringName) -> AtlasTexture:
	pieces()
	var index: int = _index.get(id, 0)
	var picture := AtlasTexture.new()
	picture.atlas = ICONS
	var spot := Vector2(index % ICON_COLUMNS, floorf(index / float(ICON_COLUMNS))) * ICON_SIZE
	picture.region = Rect2(spot, Vector2(ICON_SIZE, ICON_SIZE))
	return picture


## How many of the piece are in the bag.
static func count_owned(id: StringName) -> int:
	return int(owned.get(id, 0))


## The pieces in the bag, in the order of the JSON.
static func owned_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Dictionary in pieces():
		var id := StringName(str(entry.get("id", "")))
		if count_owned(id) > 0:
			ids.append(id)
	return ids


## Buys one of the piece: pays its price and puts it in the bag. Returns
## false (and pays nothing) without the coins, or with a full bag.
static func buy(id: StringName) -> bool:
	if piece(id).is_empty() or count_owned(id) >= MAX_OWNED:
		return false
	if not GameState.spend_coins(int(piece(id).get("price", 0))):
		return false
	owned[id] = count_owned(id) + 1
	return true


## Takes one of the piece out of the bag and puts it at cell (its top-left
## cell). Returns false if the bag has none. Where it may go is the room's
## business (HomeDecor.check()).
static func place(id: StringName, cell: Vector2i) -> bool:
	if count_owned(id) <= 0:
		return false
	owned[id] = count_owned(id) - 1
	if owned[id] <= 0:
		owned.erase(id)
	placed.append({"id": id, "cell": cell})
	return true


## Picks up the piece number index of placed and puts it back in the bag.
## Returns its id, or &"" if there is no such piece.
static func take_back(index: int) -> StringName:
	if index < 0 or index >= placed.size():
		return &""
	var id: StringName = placed[index]["id"]
	placed.remove_at(index)
	owned[id] = mini(count_owned(id) + 1, MAX_OWNED)
	return id


## The number in placed of the piece of one of these kinds that covers the
## cell (the last placed, if more than one), or -1.
static func index_at(cell: Vector2i, kinds: Array[StringName] = KINDS) -> int:
	for i: int in range(placed.size() - 1, -1, -1):
		var id: StringName = placed[i]["id"]
		if kinds.has(kind_of(id)) and cells_of(id, placed[i]["cell"]).has(cell):
			return i
	return -1


## The cells a piece covers when its top-left cell is cell.
static func cells_of(id: StringName, cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var size := size_of(id)
	for y: int in size.y:
		for x: int in size.x:
			cells.append(cell + Vector2i(x, y))
	return cells
