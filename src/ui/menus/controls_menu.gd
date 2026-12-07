class_name ControlsMenu
extends CanvasLayer
## The Controls menu: shows every button and lets the player change them.
## Opened with C on the title screen and in the pause menu.
##
## Arrow keys (or the mouse) choose a box, Enter (or a click) waits for the
## new key or mouse button, Delete clears a box, R puts every button back as
## it was at the start, Esc goes back. Changes are saved at once (see
## src/core/controls.gd).
## Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The menu was closed.
signal closed

const LABEL_X := 16.0
## Left edge of the three button boxes of each row.
const SLOT_X: Array[float] = [84.0, 156.0, 228.0]
const SLOT_SIZE := Vector2(70, 11)
const FIRST_ROW_Y := 34.0
const ROW_HEIGHT := 12.0
## Longest button name a box shows.
const MAX_NAME_LENGTH := 11
const HELP_LINES: Array[String] = [
	"ARROWS/MOUSE: CHOOSE  ENTER/CLICK: CHANGE",
	"DELETE: CLEAR   R: RESET ALL   ESC: BACK",
]
const CURSOR_COLOR := Color(0.96, 0.56, 0.82, 0.45)
const WAITING_COLOR := Color(1.0, 0.99, 0.25, 0.55)

var _row: int = 0
var _slot: int = 0
var _waiting: bool = false
var _start_waiting_on_release: bool = false
var _age: float = 0.0
var _labels: Array[PixelText] = []
var _slots: Array[PixelText] = []

@onready var _cursor: ColorRect = $Cursor
@onready var _rows: Node2D = $Rows
@onready var _status: PixelText = $Status
@onready var _help: PixelText = $Help


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_help.text = "\n".join(HELP_LINES)
	for row: int in Controls.ACTIONS.size():
		var y := FIRST_ROW_Y + row * ROW_HEIGHT
		_labels.append(_add_text(Vector2(LABEL_X, y)))
		for column: int in Controls.SLOTS:
			_slots.append(_add_text(Vector2(SLOT_X[column] + 2.0, y)))
	_status.text = ""
	_refresh()


func _process(delta: float) -> void:
	_age += delta
	if _waiting:
		var blink := fmod(_age, 0.6) < 0.4
		_slot_text(_row, _slot).text = "PRESS..." if blink else ""


func _input(event: InputEvent) -> void:
	# F11 / Alt+Enter still switch full screen (the Settings autoload).
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if _waiting:
		_input_while_waiting(event)
	else:
		_input_while_choosing(event)


## What one row shows, for example "SWORD: LEFT CLICK, J, X" (for the tests).
func row_text(action: StringName) -> String:
	var row := Controls.ACTIONS.find(action)
	if row < 0:
		return ""
	var names := PackedStringArray()
	for column: int in Controls.SLOTS:
		names.append(_slot_text(row, column).text)
	return "%s: %s" % [_labels[row].text, ", ".join(names)]


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


func _input_while_choosing(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_select_cell_under_mouse()
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed and _select_cell_under_mouse():
			_start_waiting_on_release = true
		elif not button.pressed and _start_waiting_on_release:
			_start_waiting_on_release = false
			_start_waiting()
		return
	if not event.is_pressed():
		return
	if event.is_action(&"ui_cancel"):
		close()
	elif event.is_action(&"ui_up"):
		_move_cursor(0, -1)
	elif event.is_action(&"ui_down"):
		_move_cursor(0, 1)
	elif event.is_action(&"ui_left"):
		_move_cursor(-1, 0)
	elif event.is_action(&"ui_right"):
		_move_cursor(1, 0)
	elif event.is_action(&"ui_accept") and not event.is_echo():
		_start_waiting()
	elif _is_key(event, [KEY_DELETE, KEY_BACKSPACE]):
		Controls.clear(Controls.ACTIONS[_row], _slot)
		Sound.play(&"menu_back", 0.0)
		_status.text = "CLEARED."
		_refresh()
	elif _is_key(event, [KEY_R]) and not event.is_echo():
		Controls.reset_to_defaults()
		Sound.play(&"menu_select", 0.0)
		_status.text = "EVERY BUTTON IS BACK AS AT THE START."
		_refresh()


func _input_while_waiting(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or not Controls.can_bind(event):
		return
	var action := Controls.ACTIONS[_row]
	# Esc cancels, except for PAUSE, which can be set to Esc.
	if _is_key(event, [KEY_ESCAPE]) and action != &"pause":
		Sound.play(&"menu_back", 0.0)
		_waiting = false
		_status.text = "NOTHING CHANGED."
		_refresh()
		return
	var taken_from := Controls.rebind(action, _slot, event)
	Sound.play(&"menu_select", 0.0)
	_waiting = false
	var name := Controls.event_name(event)
	if taken_from == &"":
		_status.text = "%s IS NOW %s." % [Controls.action_name(action), name]
	else:
		_status.text = (
			"%s IS NOW %s (TAKEN FROM %s)."
			% [Controls.action_name(action), name, Controls.action_name(taken_from)]
		)
	_refresh()


func _start_waiting() -> void:
	Sound.play(&"menu_select", 0.0)
	_waiting = true
	_age = 0.0
	var action_name := Controls.action_name(Controls.ACTIONS[_row])
	_status.text = "PRESS A KEY OR MOUSE BUTTON FOR %s." % action_name
	_refresh()


func _move_cursor(columns: int, rows: int) -> void:
	_row = wrapi(_row + rows, 0, Controls.ACTIONS.size())
	_slot = wrapi(_slot + columns, 0, Controls.SLOTS)
	Sound.play(&"menu_move", 0.0)
	_refresh()


# Returns true when the mouse is over a button box (and selects it).
func _select_cell_under_mouse() -> bool:
	var mouse := _rows.get_local_mouse_position()
	for row: int in Controls.ACTIONS.size():
		for column: int in Controls.SLOTS:
			if _cell_rect(row, column).has_point(mouse):
				if row != _row or column != _slot:
					_row = row
					_slot = column
					Sound.play(&"menu_move", 0.0)
					_refresh()
				return true
	return false


func _refresh() -> void:
	for row: int in Controls.ACTIONS.size():
		var action := Controls.ACTIONS[row]
		_labels[row].text = Controls.action_name(action)
		var events := Controls.pc_events(action)
		for column: int in Controls.SLOTS:
			var text := "-"
			if column < events.size():
				text = Controls.event_name(events[column]).left(MAX_NAME_LENGTH)
			_slot_text(row, column).text = text
	var cell := _cell_rect(_row, _slot)
	_cursor.position = cell.position
	_cursor.size = cell.size
	_cursor.color = WAITING_COLOR if _waiting else CURSOR_COLOR


func _cell_rect(row: int, column: int) -> Rect2:
	var y := FIRST_ROW_Y + row * ROW_HEIGHT
	return Rect2(Vector2(SLOT_X[column], y - 2.0), SLOT_SIZE)


func _slot_text(row: int, column: int) -> PixelText:
	return _slots[row * Controls.SLOTS + column]


func _add_text(at: Vector2) -> PixelText:
	var text := PixelText.new()
	text.position = at
	_rows.add_child(text)
	return text


func _is_key(event: InputEvent, keys: Array[Key]) -> bool:
	var key := event as InputEventKey
	return key != null and key.physical_keycode in keys
