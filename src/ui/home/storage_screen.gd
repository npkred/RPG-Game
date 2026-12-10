class_name StorageScreen
extends CanvasLayer
## The screen of the storage chest in the hero's home
## (src/entities/objects/storage_chest.gd). It lists what the chest can hold
## (src/core/home.gd): potions, bombs, alien scrap and every fish there is in
## the bag or in the chest, with how many are in the BAG and in the CHEST.
## The world waits while it is open.
##
## Up and down choose a row (the list scrolls when it is longer than the
## box). Right stores one of the chosen kind, left takes one back; the sword
## button stores all of it and the jump button takes all of it (as much as
## the bag holds). A click on a row chooses it, a click on its < or > takes
## or stores one, and the mouse wheel scrolls. The cancel button (Esc)
## closes the chest. Laid out on a 320 x 180 grid and drawn twice as big,
## like the HUD.

## The chest was closed: the game goes on.
signal finished

## Rows shown at once, and where the first one is.
const ROWS := 6
const FIRST_ROW := Vector2(22, 34)
const ROW_HEIGHT := 17.0
const ROW_WIDTH := 276.0
## Where the pictures, names, counts and arrows sit in a row (x).
const PICTURE_X := 38.0
const NAME_X := 60.0
const BAG_X := 196.0
const TAKE_X := 216.0
const STORE_X := 236.0
const CHEST_X := 266.0
const ARROW_SIZE := Vector2(14, 11)
## Seconds after opening before a button press counts.
const START_DELAY := 0.25
const ROW_COLOR := Color(0.14, 0.1, 0.2, 1)
const PICKED_COLOR := Color(0.36, 0.24, 0.46, 1)
const NAME_COLOR := Color(1, 0.95, 0.85)
const COUNT_COLOR := Color(1, 0.99, 0.6)
const EMPTY_COLOR := Color(0.45, 0.42, 0.55)
const ARROW_COLOR := Color(0.32, 0.2, 0.4, 1)

## The kinds listed, in order (Home.kinds() when the screen opened).
var kinds: Array[StringName] = []
## The row chosen now (an index into kinds) and the first row shown.
var picked: int = 0
var first: int = 0

var _calm: float = 0.0
var _rows: Array[ColorRect] = []
var _pictures: Array[Sprite2D] = []
var _names: Array[PixelText] = []
var _bags: Array[PixelText] = []
var _chests: Array[PixelText] = []

@onready var _box: Node2D = $Box
@onready var _hint: PixelText = $Box/Hint
@onready var _more_up: PixelText = $Box/MoreUp
@onready var _more_down: PixelText = $Box/MoreDown
@onready var _take: ColorRect = $Box/Take
@onready var _store: ColorRect = $Box/Store


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_calm = START_DELAY
	kinds = Home.kinds()
	for i: int in ROWS:
		var top := FIRST_ROW + Vector2(0, i * ROW_HEIGHT)
		var row := ColorRect.new()
		row.position = top
		row.size = Vector2(ROW_WIDTH, ROW_HEIGHT - 1)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(row)
		_box.move_child(row, $Box/Inner.get_index() + 1)
		_rows.append(row)
		var picture := Sprite2D.new()
		picture.position = Vector2(PICTURE_X, top.y + ROW_HEIGHT / 2.0 - 0.5)
		_box.add_child(picture)
		_pictures.append(picture)
		_names.append(_add_text(Vector2(NAME_X, top.y + 4), NAME_COLOR, false))
		_bags.append(_add_text(Vector2(BAG_X, top.y + 9), COUNT_COLOR, true))
		_chests.append(_add_text(Vector2(CHEST_X, top.y + 9), COUNT_COLOR, true))
	_box.move_child(_take, -1)
	_box.move_child(_store, -1)
	var attack := _key_name(&"attack")
	var jump := _key_name(&"jump")
	_hint.text = (
		"RIGHT: STORE ONE   LEFT: TAKE ONE   UP/DOWN: CHOOSE\n"
		+ "%s: STORE ALL   %s: TAKE ALL   ESC: CLOSE" % [attack, jump]
	)
	_show()


func _process(delta: float) -> void:
	_calm = maxf(_calm - delta, 0.0)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		close()
		return
	if _calm > 0.0:
		return
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed:
			_click(click.button_index, _box.get_local_mouse_position())
		return
	# Holding a key down repeats only the moves and the one-by-one buttons.
	if event.is_action_pressed(&"move_up", true) or event.is_action_pressed(&"ui_up", true):
		pick(picked - 1)
	elif event.is_action_pressed(&"move_down", true) or event.is_action_pressed(&"ui_down", true):
		pick(picked + 1)
	elif event.is_action_pressed(&"move_right", true) or event.is_action_pressed(&"ui_right", true):
		store(1)
	elif event.is_action_pressed(&"move_left", true) or event.is_action_pressed(&"ui_left", true):
		take(1)
	elif event.is_echo():
		return
	elif event.is_action_pressed(&"attack") or event.is_action_pressed(&"ui_accept"):
		store(Home.MAX_STORED)
	elif event.is_action_pressed(&"jump"):
		take(Home.MAX_STORED)


## The kind on the chosen row, or &"" when there is none.
func picked_kind() -> StringName:
	return kinds[picked] if picked >= 0 and picked < kinds.size() else &""


## Chooses a row (kept inside the list) and scrolls to show it.
func pick(index: int) -> void:
	if kinds.is_empty():
		return
	var before := picked
	picked = clampi(index, 0, kinds.size() - 1)
	if picked < first:
		first = picked
	elif picked >= first + ROWS:
		first = picked - ROWS + 1
	if picked != before:
		Sound.play(&"menu_move", 0.05)
	_show()


## Moves up to amount of the chosen kind from the bag into the chest.
func store(amount: int) -> int:
	var moved := Home.store(picked_kind(), amount)
	Sound.play(&"item_get" if moved > 0 else &"locked", 0.05)
	_show()
	return moved


## Moves up to amount of the chosen kind from the chest into the bag.
func take(amount: int) -> int:
	var moved := Home.take(picked_kind(), amount)
	Sound.play(&"coin" if moved > 0 else &"locked", 0.05)
	_show()
	return moved


## Closes the chest.
func close() -> void:
	if is_queued_for_deletion():
		return
	Sound.play(&"menu_back", 0.0)
	finished.emit()
	queue_free()


## The text of every row shown now, one row a line (the tests read it).
func shown_text() -> String:
	var lines := PackedStringArray()
	for i: int in ROWS:
		if _names[i].visible:
			lines.append("%s %s %s" % [_names[i].text, _bags[i].text, _chests[i].text])
	return "\n".join(lines)


# The first key (not a mouse button) that does this action: a click in the
# box chooses a row instead.
static func _key_name(action: StringName) -> String:
	for event: InputEvent in Controls.pc_events(action):
		if event is InputEventKey:
			var full := Controls.event_name(event)
			return str(Controls.SHORT_NAMES.get(full, full))
	return Controls.describe_short(action, 1)


# A centered text is centered up and down too: at a row's middle.
func _add_text(at: Vector2, color: Color, centered: bool) -> PixelText:
	var text := PixelText.new()
	text.position = at
	text.color = color
	text.centered = centered
	_box.add_child(text)
	return text


func _click(button: MouseButton, point: Vector2) -> void:
	if button == MOUSE_BUTTON_WHEEL_UP:
		_scroll(-1)
		return
	if button == MOUSE_BUTTON_WHEEL_DOWN:
		_scroll(1)
		return
	if button != MOUSE_BUTTON_LEFT:
		return
	if _take.visible and _take.get_rect().has_point(point):
		take(1)
		return
	if _store.visible and _store.get_rect().has_point(point):
		store(1)
		return
	for i: int in ROWS:
		if _rows[i].visible and _rows[i].get_rect().has_point(point):
			pick(first + i)
			return


func _scroll(step: int) -> void:
	first = clampi(first + step, 0, maxi(kinds.size() - ROWS, 0))
	picked = clampi(picked, first, first + ROWS - 1)
	_show()


func _show() -> void:
	for i: int in ROWS:
		var index := first + i
		var here := index < kinds.size()
		_rows[i].visible = here
		_pictures[i].visible = here
		_names[i].visible = here
		_bags[i].visible = here
		_chests[i].visible = here
		if not here:
			continue
		var kind := kinds[index]
		_rows[i].color = PICKED_COLOR if index == picked else ROW_COLOR
		_pictures[i].texture = Home.picture_of(kind)
		_names[i].text = Home.name_of(kind)
		var bag := Home.in_bag(kind)
		var chest := Home.in_chest(kind)
		_bags[i].text = str(bag)
		_bags[i].color = COUNT_COLOR if bag > 0 else EMPTY_COLOR
		_chests[i].text = str(chest)
		_chests[i].color = COUNT_COLOR if chest > 0 else EMPTY_COLOR
	var shown := picked - first
	var row_top := FIRST_ROW.y + shown * ROW_HEIGHT + (ROW_HEIGHT - 1 - ARROW_SIZE.y) / 2.0
	_take.visible = not kinds.is_empty()
	_store.visible = not kinds.is_empty()
	_take.position = Vector2(TAKE_X - ARROW_SIZE.x / 2.0, row_top)
	_store.position = Vector2(STORE_X - ARROW_SIZE.x / 2.0, row_top)
	var kind := picked_kind()
	_take.color = ARROW_COLOR if Home.in_chest(kind) > 0 else ROW_COLOR
	_store.color = ARROW_COLOR if Home.in_bag(kind) > 0 else ROW_COLOR
	_more_up.visible = first > 0
	_more_down.visible = first + ROWS < kinds.size()
