class_name ItemsMenu
extends CanvasLayer
## The ITEMS page, opened from the pause menu: a box with its picture for
## every item the hero can keep (data/world/items.json). An item not found
## yet shows only as a dark shape; a found one shows its name and what it
## does. Coins, keys, potions, bombs and pieces of heart are always shown,
## with how many the hero has.
##
## The arrow keys (or a click) pick a box; Esc, Enter or the pause button go
## back. Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The page was closed.
signal closed

const DATA := "res://data/world/items.json"
## The most boxes in a row.
const COLUMNS := 9
## Where the first box is, and the space each box takes.
const ORIGIN := Vector2(18, 28)
const CELL := Vector2(32, 28)
## The gap between two boxes.
const GAP := 4.0
## The pictures are shown this many times as big as in the HUD (which is
## drawn twice as big, like this page).
const ZOOM := 2.0
const BOX_COLOR := Color(0.14, 0.11, 0.22)
const EDGE_COLOR := Color(0.3, 0.26, 0.42)
const PICKED_COLOR := Color(1.0, 0.86, 0.45)
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.85)
const COUNT_COLOR := Color(1.0, 0.95, 0.7)
const UNKNOWN_TEXT := "NOT FOUND YET."
## Items that are counted rather than kept: always shown, with a number.
const COUNTED: Array[StringName] = [
	Items.COINS, Items.KEY, Items.POTION, Items.BOMBS, Items.HEART_PIECE
]

# Each item: "id", "name", "text", and "cell" (its column and row).
var _items: Array[Dictionary] = []
var _pictures: Array[Texture2D] = []
var _picked: int = 0

@onready var _board: Node2D = $Board
@onready var _title: PixelText = $Title
@onready var _name: PixelText = $Name
@onready var _text: PixelText = $Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_items = items()
	var found := found_count()
	_title.text = "ITEMS   %d OF %d" % [found.x, found.y]
	for i: int in _items.size():
		var id := _id(i)
		_pictures.append(Items.icon(id))
		if id in COUNTED:
			_add_count(i, _count_of(id))
	_board.draw.connect(_draw_board)
	pick(0)


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var box := _box_at(_board.get_local_mouse_position())
			if box >= 0:
				pick(box)
			else:
				close()
	elif event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"move_left", true):
		_step_to(_picked - 1)
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"move_right", true):
		_step_to(_picked + 1)
	elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"move_up", true):
		_step_to(_in_row(_cell(_picked).y - 1))
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"move_down", true):
		_step_to(_in_row(_cell(_picked).y + 1))
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
	elif event.is_action_pressed(&"ui_accept"):
		close()


## Every item of the data, row after row, each a Dictionary with "id",
## "name", "text" and "cell" (Vector2i: its column and row on the page).
static func items() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var json := load(DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("ItemsMenu: cannot read " + DATA)
		return list
	var row := 0
	for line: Variant in (json.data as Dictionary).get("rows", []):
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


## How many of the items the hero keeps have been found (x) out of how many
## there are (y). Coins, keys and the other counted items are left out.
static func found_count() -> Vector2i:
	var count := Vector2i.ZERO
	for item: Dictionary in items():
		var id := StringName(str(item.get("id", "")))
		if id in COUNTED:
			continue
		count.y += 1
		if GameState.has_item(id):
			count.x += 1
	return count


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## Picks the box with this number and shows what is known about its item.
func pick(index: int) -> void:
	if _items.is_empty():
		return
	_picked = clampi(index, 0, _items.size() - 1)
	var id := _id(_picked)
	var item := _items[_picked]
	if _is_known(id):
		# Upgraded since (the Starmetal Edge, starmetal mail): its later words.
		var later := item.has("later_if") and Journal.has_happened(str(item["later_if"]))
		var prefix := "later_" if later else ""
		_name.text = str(item.get(prefix + "name", "")) + _count_words(id)
		_text.text = Journal.wrap(Controls.fill_in(str(item.get(prefix + "text", ""))))
	else:
		_name.text = "???"
		_text.text = UNKNOWN_TEXT
	_board.queue_redraw()


## Picks the box of an item by its id (nothing happens for an id not listed).
func pick_item(item_id: StringName) -> void:
	for i: int in _items.size():
		if _id(i) == item_id:
			pick(i)
			return


## The id of the item whose box is picked.
func picked_id() -> StringName:
	return _id(_picked) if _picked < _items.size() else &""


## The name and text shown for the box picked (the tests read them).
func shown_text() -> String:
	return _name.text + "\n" + _text.text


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
	if not id in COUNTED:
		return ""
	var count := _count_of(id)
	if id == Items.BOMBS:
		var most := (
			GameState.BAG_BOMBS if GameState.has_item(Items.BOMB_BAG) else GameState.MAX_BOMBS
		)
		return "   %d OF %d" % [count, most]
	if id == Items.HEART_PIECE:
		return "   %d OF %d" % [count, GameState.PIECES_PER_HEART]
	return "   %d" % count


# The item in a row nearest the picked one's column, or -1 when there is no
# such row.
func _in_row(row: int) -> int:
	var best := -1
	for i: int in _items.size():
		var cell := _cell(i)
		if cell.y == row and (best < 0 or cell.x <= _cell(_picked).x):
			best = i
	return best


func _step_to(index: int) -> void:
	if index < 0 or index >= _items.size() or index == _picked:
		return
	Sound.play(&"menu_move", 0.0)
	pick(index)


func _box(index: int) -> Rect2:
	var spot := ORIGIN + Vector2(_cell(index)) * CELL
	return Rect2(spot, CELL - Vector2(GAP, GAP))


func _box_at(point: Vector2) -> int:
	for i: int in _items.size():
		if _box(i).has_point(point):
			return i
	return -1


# The number in the corner of a counted item's box.
func _add_count(index: int, count: int) -> void:
	var text := PixelText.new()
	text.text = str(count)
	text.color = COUNT_COLOR
	_board.add_child(text)
	var box := _box(index)
	text.position = box.end - text.get_text_size() - Vector2(2, 1)


func _draw_board() -> void:
	for i: int in _items.size():
		var box := _box(i)
		_board.draw_rect(box, BOX_COLOR)
		_board.draw_rect(box.grow(-0.5), PICKED_COLOR if i == _picked else EDGE_COLOR, false, 1.0)
		var id := _id(i)
		var picture := _pictures[i]
		if picture == null:
			continue
		var shown := picture.get_size() * ZOOM
		var spot := (box.position + (box.size - shown) / 2.0).round()
		var tint := Color.WHITE if _is_known(id) else SHADOW_COLOR
		_board.draw_texture_rect(picture, Rect2(spot, shown), false, tint)
