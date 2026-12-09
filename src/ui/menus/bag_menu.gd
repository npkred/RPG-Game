class_name BagMenu
extends CanvasLayer
## The BAG screen, opened with the bag button (Tab) while playing: the fish
## the hero carries (src/core/fish_bag.gd) and the fish log. There is a box
## for every kind of fish in data/items/fish.json: a kind caught at least
## once shows its picture and how many are in the bag; one never caught is
## only a dark shape. Picking a box tells what that fish is worth and where
## it bites (for one never caught, only where it bites). The line at the
## bottom adds it all up: the coins, what the whole catch is worth, and the
## kinds caught. The box of the catch of the day (FishBag.catch_of_the_day())
## shows what it sells for today: 3X.
##
## The arrow keys (or a click) pick a box; the bag button, Esc, Enter or the
## pause button close the screen. Laid out on a 320 x 180 grid and drawn
## twice as big, like the HUD.

## The screen was closed.
signal closed

const FISH_PICTURES: Texture2D = preload("res://assets/ui/menus/fishing_fish.png")
## The most boxes in a row (three rows fit above the text).
const COLUMNS := 7
## Where the first box is, and the space each box takes.
const ORIGIN := Vector2(15, 30)
const CELL := Vector2(42, 30)
## The gap between two boxes.
const GAP := 4.0
## The size of one fish picture.
const PICTURE_SIZE := Vector2(32, 16)
const BOX_COLOR := Color(0.1, 0.16, 0.24)
const EDGE_COLOR := Color(0.26, 0.38, 0.5)
const PICKED_COLOR := Color(1.0, 0.86, 0.45)
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.85)
const COUNT_COLOR := Color(1.0, 0.95, 0.7)
const DAY_COLOR := Color(1.0, 0.78, 0.2)

var _fish: Array[Dictionary] = []
var _picked: int = 0

@onready var _board: Node2D = $Board
@onready var _name: PixelText = $Name
@onready var _text: PixelText = $Text
@onready var _totals: PixelText = $Totals
@onready var _help: PixelText = $Help


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fish = FishBag.all_fish()
	for i: int in _fish.size():
		var amount := FishBag.count(_id(i))
		if amount > 0:
			_add_count(i, amount)
		if _id(i) == FishBag.catch_of_the_day():
			_add_day_badge(i)
	var kinds := caught_kinds()
	_totals.text = (
		"COINS %d   THE CATCH IS WORTH %d   FISH LOG %d OF %d"
		% [GameState.coins, FishBag.worth(), kinds.x, kinds.y]
	)
	_help.text = "ARROWS: PICK   %s OR ESC: CLOSE" % Controls.describe_short(&"bag", 1)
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
		_step_to(_picked - COLUMNS)
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"move_down", true):
		_step_to(_picked + COLUMNS)
	elif (
		event.is_action_pressed(&"bag")
		or event.is_action_pressed(&"pause")
		or event.is_action_pressed(&"ui_cancel")
		or event.is_action_pressed(&"ui_accept")
	):
		close()


## How many kinds of fish have been caught (x) out of how many there are (y).
static func caught_kinds() -> Vector2i:
	var count := Vector2i.ZERO
	for entry: Dictionary in FishBag.all_fish():
		count.y += 1
		if FishingGame.has_caught(str(entry.get("id", ""))):
			count.x += 1
	return count


func close() -> void:
	if is_queued_for_deletion():
		return
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## Picks the box with this number and tells what is known about its fish.
func pick(index: int) -> void:
	if _fish.is_empty():
		return
	_picked = clampi(index, 0, _fish.size() - 1)
	var fish := _fish[_picked]
	var id := _id(_picked)
	var waters := "BITES IN: " + FishBag.waters_text(fish)
	if not FishingGame.has_caught(str(id)):
		_name.text = "???"
		_text.text = "NOT CAUGHT YET.\n" + waters
	else:
		var amount := FishBag.count(id)
		var value := FishBag.price_of(id)
		_name.text = str(fish.get("name", "")) + ("   %d IN THE BAG" % amount if amount > 0 else "")
		var worth := "NOT WORTH KEEPING: TOSSED BACK."
		if value > 0:
			worth = "WORTH %d %s EACH." % [value, "COIN" if value == 1 else "COINS"]
			if amount > 1:
				worth += " ALL %d: %d COINS." % [amount, amount * value]
		if id == FishBag.catch_of_the_day():
			worth = "CATCH OF THE DAY! %d COINS EACH TODAY." % value
		_text.text = worth + "\n" + waters
	_board.queue_redraw()


## The id of the fish whose box is picked.
func picked_id() -> StringName:
	return _id(_picked) if _picked < _fish.size() else &""


## The text shown for the box picked and the totals (the tests read them).
func shown_text() -> String:
	return "%s\n%s\n%s" % [_name.text, _text.text, _totals.text]


func _id(index: int) -> StringName:
	return StringName(str(_fish[index].get("id", "")))


func _step_to(index: int) -> void:
	if index < 0 or index >= _fish.size() or index == _picked:
		return
	Sound.play(&"menu_move", 0.0)
	pick(index)


func _box(index: int) -> Rect2:
	var spot := ORIGIN + Vector2(index % COLUMNS, floorf(index / float(COLUMNS))) * CELL
	return Rect2(spot, CELL - Vector2(GAP, GAP))


func _box_at(point: Vector2) -> int:
	for i: int in _fish.size():
		if _box(i).has_point(point):
			return i
	return -1


# How many are in the bag, in the corner of a box.
func _add_count(index: int, amount: int) -> void:
	var text := PixelText.new()
	text.text = "X%d" % amount
	text.color = COUNT_COLOR
	_board.add_child(text)
	var box := _box(index)
	text.position = box.end - text.get_text_size() - Vector2(2, 1)


# The badge in the corner of the catch of the day's box: what it sells for.
func _add_day_badge(index: int) -> void:
	var text := PixelText.new()
	text.name = "DayBadge"
	text.text = "%dX" % FishBag.DAY_BONUS
	text.color = DAY_COLOR
	_board.add_child(text)
	text.position = _box(index).position + Vector2(3, 2)


func _draw_board() -> void:
	for i: int in _fish.size():
		var box := _box(i)
		_board.draw_rect(box, BOX_COLOR)
		_board.draw_rect(box.grow(-0.5), PICKED_COLOR if i == _picked else EDGE_COLOR, false, 1.0)
		var picture := Rect2(Vector2(i * PICTURE_SIZE.x, 0), PICTURE_SIZE)
		var spot := (box.position + Vector2((box.size.x - PICTURE_SIZE.x) / 2.0, 2.0)).round()
		var known := FishingGame.has_caught(str(_id(i)))
		_board.draw_texture_rect_region(
			FISH_PICTURES,
			Rect2(spot, PICTURE_SIZE),
			picture,
			Color.WHITE if known else SHADOW_COLOR
		)
