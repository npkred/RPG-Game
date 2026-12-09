class_name ItemsPage
extends ScreenPage
## The ITEMS page of the HERO screen: a box with its picture for every item
## the hero can keep (data/world/items.json). An item not found yet shows
## only as a dark shape with a "?", and its tip tells where to look for it;
## a found one tells its name and what it does. Coins, keys, potions, bombs
## and pieces of heart are always shown, with how many the hero has.

const DATA := "res://data/world/items.json"
## The most boxes in a row.
const COLUMNS := 9
## Where the first box is, the space each box takes and the gap between two.
const ORIGIN := Vector2(18, 32)
const CELL := Vector2(32, 30)
const GAP := 5.0
## Items that are counted rather than kept: always shown, with a number.
const COUNTED: Array[StringName] = [
	Items.COINS, Items.KEY, Items.POTION, Items.BOMBS, Items.HEART_PIECE
]

# Each item: "id", "name", "text", "where", and "cell" (its column and row).
var _items: Array[Dictionary] = []
var _pictures: Array[Texture2D] = []
var _counts: Array[PixelText] = []
var _found: PixelText = null


func _ready() -> void:
	_items = items()
	for i: int in _items.size():
		_pictures.append(Items.icon(_id(i)))
		_counts.append(_add_text(Vector2.ZERO, COUNT_COLOR))
	_found = _add_text(Vector2(160, 132), MUTED)
	_found.centered = true
	refresh()


## Every item of the data, row after row, each a Dictionary with "id",
## "name", "text", "where" and "cell" (Vector2i: its column and row).
static func items() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var data := _data()
	var row := 0
	for line: Variant in data.get("rows", []):
		if not line is Array:
			continue
		var column := 0
		for entry: Variant in line as Array:
			if entry is Dictionary and column < COLUMNS:
				var item := (entry as Dictionary).duplicate()
				item["cell"] = Vector2i(column, row)
				list.append(item)
				column += 1
		row += 1
	return list


## The item of the data with this id, or an empty Dictionary.
static func item(item_id: StringName) -> Dictionary:
	for entry: Dictionary in items():
		if StringName(str(entry.get("id", ""))) == item_id:
			return entry
	return {}


## The upgrade cards of the data (see data/world/items.json).
static func upgrades() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for entry: Variant in _data().get("upgrades", []):
		if entry is Dictionary:
			list.append(entry as Dictionary)
	return list


## How many of the items the hero keeps have been found (x) out of how many
## there are (y). Coins, keys and the other counted items are left out.
static func found_count() -> Vector2i:
	var count := Vector2i.ZERO
	for entry: Dictionary in items():
		var id := StringName(str(entry.get("id", "")))
		if id in COUNTED:
			continue
		count.y += 1
		if GameState.has_item(id):
			count.x += 1
	return count


## What the tip says about an item: its name and words once found (the
## later ones once it was made better), or where to look for it.
static func item_tip(entry: Dictionary, known: bool, picture: Texture2D) -> Dictionary:
	var later := entry.has("later_if") and Journal.has_happened(str(entry["later_if"]))
	var prefix := "later_" if later else ""
	if not known:
		var where := str(entry.get("where", ""))
		var words := UNKNOWN_TEXT + (" WHERE TO LOOK: " + where if where != "" else "")
		return {
			"icon": picture,
			"icon_tint": UNKNOWN_TINT,
			"title": UNKNOWN_TITLE,
			"text": words,
			"color": MUTED,
		}
	return {
		"icon": picture,
		"title": str(entry.get(prefix + "name", "")),
		"text": Controls.fill_in(str(entry.get(prefix + "text", ""))),
		"color": GOLD,
	}


func spot_count() -> int:
	return _items.size()


func spot_rect(index: int) -> Rect2:
	var spot := ORIGIN + Vector2(_cell(index)) * CELL
	return Rect2(spot, CELL - Vector2(GAP, GAP))


func spot_id(index: int) -> StringName:
	return _id(index) if index >= 0 and index < _items.size() else &""


func tip(index: int) -> Dictionary:
	if index < 0 or index >= _items.size():
		return {}
	var id := _id(index)
	var shown := item_tip(_items[index], _is_known(id), _pictures[index])
	if id in COUNTED:
		shown["title"] = str(shown["title"]) + _count_words(id)
	return shown


func refresh() -> void:
	for i: int in _items.size():
		var id := _id(i)
		var label := _counts[i]
		label.text = str(_count_of(id)) if id in COUNTED else ""
		var box := spot_rect(i)
		label.position = box.end - label.get_text_size() - Vector2(1, 0)
	var found := found_count()
	_found.text = "ITEMS FOUND: %d OF %d" % [found.x, found.y]
	queue_redraw()


func shown_text() -> String:
	return _found.text


func _id(index: int) -> StringName:
	return StringName(str(_items[index].get("id", "")))


func _cell(index: int) -> Vector2i:
	return _items[index].get("cell", Vector2i.ZERO)


func _is_known(id: StringName) -> bool:
	return id in COUNTED or GameState.has_item(id)


# How many the hero has of a counted item.
func _count_of(id: StringName) -> int:
	match id:
		Items.COINS:
			return GameState.coins
		Items.KEY:
			return GameState.keys
		Items.POTION:
			return GameState.potions
		Items.BOMBS:
			return GameState.bombs
		Items.HEART_PIECE:
			return GameState.heart_pieces
	return 0


# What follows the name of a counted item ("   12 OF 20" for bombs).
func _count_words(id: StringName) -> String:
	var count := _count_of(id)
	if id == Items.BOMBS:
		var most := (
			GameState.BAG_BOMBS if GameState.has_item(Items.BOMB_BAG) else GameState.MAX_BOMBS
		)
		return "   %d OF %d" % [count, most]
	if id == Items.HEART_PIECE:
		return "   %d OF %d" % [count, GameState.PIECES_PER_HEART]
	return "   %d" % count


static func _data() -> Dictionary:
	var json := load(DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("ItemsPage: cannot read " + DATA)
		return {}
	return json.data as Dictionary


func _draw() -> void:
	for i: int in _items.size():
		_draw_picture_box(spot_rect(i), _pictures[i], _is_known(_id(i)))
