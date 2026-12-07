class_name JournalMenu
extends CanvasLayer
## The QUESTS page, opened from the pause menu: what to do next in the
## adventure and in every side quest the hero has heard of, with finished
## quests ticked off at the end, and how many pieces of heart and secrets
## were found.
##
## The quests and their steps are in data/world/journal.json. Up and down (or
## the mouse wheel) scroll when the list is longer than the page; Esc, Enter,
## the pause button or a click goes back. Laid out on a 320 x 180 grid and
## drawn twice as big, like the HUD.

## The page was closed.
signal closed

## The quests are listed between these two heights.
const TOP := 26.0
const BOTTOM := 150.0
const LEFT := 8.0
## The title and text of a quest start this much to the right of its box.
const INDENT := 24.0
## Space between two quests.
const GAP := 4.0
const OPEN_COLOR := Color(1.0, 0.86, 0.45)
const DONE_COLOR := Color(0.55, 0.8, 0.6)
const TEXT_COLOR := Color(0.9, 0.9, 1.0)
const DONE_TEXT_COLOR := Color(0.6, 0.62, 0.72)
const ARROW_COLOR := Color(1, 1, 1, 0.7)

var _entries: Array[Dictionary] = []
## The quest at the top of the page, and the one after the last on it.
var _first: int = 0
var _end: int = 0

@onready var _list: Node2D = $List
@onready var _summary: PixelText = $Summary


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_entries = Journal.entries()
	var pieces := Journal.count("heart_pieces")
	var secrets := Journal.count("secrets")
	_summary.text = (
		"PIECES OF HEART %d OF %d   SECRETS %d OF %d" % [pieces.x, pieces.y, secrets.x, secrets.y]
	)
	_list.draw.connect(_draw_arrows)
	_lay_out()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var click := event as InputEventMouseButton
	if click != null:
		if not click.pressed:
			return
		match click.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				scroll(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				scroll(1)
			_:
				close()
	elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"move_up", true):
		scroll(-1)
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"move_down", true):
		scroll(1)
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
	elif event.is_action_pressed(&"ui_accept"):
		close()


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## Moves the list one quest up (step -1) or down (step 1), if there is more.
func scroll(step: int) -> void:
	var first := _first
	if step < 0 and _first > 0:
		first -= 1
	elif step > 0 and _end < _entries.size():
		first += 1
	if first != _first:
		_first = first
		Sound.play(&"menu_move", 0.0)
		_lay_out()


## The titles of the quests on the page now, top to bottom.
func shown_titles() -> PackedStringArray:
	var titles := PackedStringArray()
	for entry: Dictionary in _entries.slice(_first, _end):
		titles.append(str(entry["title"]))
	return titles


## Every quest in the journal, as Journal.entries() gives them.
func get_entries() -> Array[Dictionary]:
	return _entries


func _lay_out() -> void:
	for child: Node in _list.get_children():
		child.free()
	var y := TOP
	_end = _first
	while _end < _entries.size():
		var entry := _entries[_end]
		var text := Journal.wrap(str(entry["text"]))
		var height := PixelText.LINE_HEIGHT * (1 + text.count("\n") + 1)
		# Always show at least one quest, even a very long one.
		if y + height > BOTTOM and _end > _first:
			break
		var done: bool = entry["done"]
		_add_text("[X]" if done else "[ ]", Vector2(LEFT, y), DONE_COLOR)
		var title := str(entry["title"])
		_add_text(title, Vector2(LEFT + INDENT, y), DONE_COLOR if done else OPEN_COLOR)
		var where := Vector2(LEFT + INDENT, y + PixelText.LINE_HEIGHT)
		_add_text(text, where, DONE_TEXT_COLOR if done else TEXT_COLOR)
		y += height + GAP
		_end += 1
	_list.queue_redraw()


func _add_text(text: String, where: Vector2, color: Color) -> void:
	var label := PixelText.new()
	label.text = text
	label.position = where
	label.color = color
	_list.add_child(label)


# Small arrows at the right edge when there are more quests above or below.
func _draw_arrows() -> void:
	var x := 314.0
	if _first > 0:
		_list.draw_colored_polygon(
			PackedVector2Array(
				[Vector2(x, TOP - 6), Vector2(x - 4, TOP - 1), Vector2(x + 4, TOP - 1)]
			),
			ARROW_COLOR
		)
	if _end < _entries.size():
		_list.draw_colored_polygon(
			PackedVector2Array(
				[Vector2(x, BOTTOM + 5), Vector2(x - 4, BOTTOM), Vector2(x + 4, BOTTOM)]
			),
			ARROW_COLOR
		)
