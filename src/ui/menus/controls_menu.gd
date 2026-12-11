class_name ControlsMenu
extends CanvasLayer
## The Controls menu: shows every button and lets the player change them.
## Opened with C on the title screen and in the pause menu.
##
## Each row has a picture, the action's name, three boxes for its keys or
## mouse buttons, and a drawing of its gamepad button (which stays as it
## is). The two lines under the rows tell what the chosen action does and
## which gamepad button does it. Arrow keys (or the mouse) choose a box,
## Enter (or a click) waits for the new key or mouse button, Delete clears a
## box, R puts every button back as it was at the start, Esc goes back.
## Changes are saved at once (see src/core/controls.gd).
## Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The menu was closed.
signal closed

## Each action's row: its picture (in ICON_FOLDER), what it does, how its
## gamepad button is drawn (an arm of the D-pad, a face button A, B, X or
## Y, RB, LB, BACK or START) and that button's name.
const ROWS: Dictionary[StringName, Array] = {
	&"move_up": ["icon_ctl_up", "WALK UP.", "up", "D-PAD OR LEFT STICK"],
	&"move_down": ["icon_ctl_down", "WALK DOWN.", "down", "D-PAD OR LEFT STICK"],
	&"move_left": ["icon_ctl_left", "WALK LEFT.", "left", "D-PAD OR LEFT STICK"],
	&"move_right": ["icon_ctl_right", "WALK RIGHT.", "right", "D-PAD OR LEFT STICK"],
	&"jump":
	[
		"icon_ctl_jump",
		"GOES ON IN TALKS AND GAMES. OUT AND ABOUT: DASH.",
		"A",
		"A (THE BOTTOM BUTTON)",
	],
	&"dash":
	[
		"icon_ctl_dash",
		"A QUICK DODGE: NOTHING CAN HURT YOU. USES STAMINA.",
		"RB",
		"RIGHT SHOULDER (R1 / RB)",
	],
	&"attack":
	[
		"icon_sword",
		"SWING THE SWORD (HOLD: SPIN). ALSO TALK AND FISH.",
		"X",
		"X (THE LEFT BUTTON)",
	],
	&"shoot": ["icon_bow", "SHOOT AN ARROW AT THE CROSSHAIR.", "B", "B (THE RIGHT BUTTON)"],
	&"bomb": ["icon_bombs", "SET DOWN A BOMB, ONCE YOU HAVE SOME.", "Y", "Y (THE TOP BUTTON)"],
	&"grapple":
	[
		"icon_grapple",
		"THROW THE GRAPPLE: IT PULLS YOU TO A POST.",
		"LB",
		"LEFT SHOULDER (L1 / LB)",
	],
	&"bag":
	[
		"icon_tab_items",
		"OPEN THE HERO SCREEN: ITEMS, QUESTS AND MORE.",
		"BACK",
		"BACK / SELECT",
	],
	&"pause": ["icon_ctl_pause", "PAUSE THE GAME AND OPEN THE PAUSE MENU.", "START", "START"],
}
const ICON_FOLDER := "res://assets/ui/icons/"
const ICON_X := 6.0
const LABEL_X := 19.0
## Left edge of the three button boxes of each row, and the gamepad column.
const SLOT_X: Array[float] = [82.0, 152.0, 222.0]
const SLOT_SIZE := Vector2(66, 11)
const PAD_X := 293.0
const PAD_WIDTH := 22.0
## The band behind the chosen row.
const BAND_LEFT := 3.0
const BAND_WIDTH := 314.0
const FIRST_ROW_Y := 26.0
const ROW_HEIGHT := 11.0
const HELP := "CLICK/ENTER: CHANGE  DEL: CLEAR  R: RESET ALL  ESC: BACK"
const BAND_COLOR := Color(0.96, 0.56, 0.82, 0.16)
const CURSOR_COLOR := Color(0.96, 0.56, 0.82, 0.55)
const WAITING_COLOR := Color(1.0, 0.99, 0.25, 0.6)
const BOX_COLOR := Color(0.13, 0.1, 0.22)
const EMPTY_BOX := Color(0.09, 0.07, 0.15)
const EDGE_COLOR := Color(0.36, 0.3, 0.52)
const DARK_EDGE := Color(0.03, 0.02, 0.07)
const LABEL_COLOR := Color(0.92, 0.9, 1.0)
const CHOSEN_COLOR := Color(1.0, 0.86, 0.45)
const EMPTY_TEXT := Color(0.45, 0.42, 0.58)
const PAD_GREY := Color(0.55, 0.52, 0.66)
const PAD_LIT := Color(1.0, 0.95, 0.7)
const PAD_DARK := Color(0.1, 0.08, 0.16)
## The colours of the face buttons.
const FACE_COLORS: Dictionary[String, Color] = {
	"A": Color(0.45, 0.9, 0.45),
	"B": Color(1.0, 0.42, 0.4),
	"X": Color(0.45, 0.66, 1.0),
	"Y": Color(1.0, 0.86, 0.3),
}

var _row: int = 0
var _slot: int = 0
var _waiting: bool = false
var _start_waiting_on_release: bool = false
var _age: float = 0.0
var _labels: Array[PixelText] = []
var _slots: Array[PixelText] = []
var _icons: Array[Texture2D] = []

@onready var _rows: Node2D = $Rows
@onready var _status: PixelText = $Status
@onready var _pad: PixelText = $Pad
@onready var _help: PixelText = $Help


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_help.text = HELP
	for row: int in Controls.ACTIONS.size():
		var action := Controls.ACTIONS[row]
		var y := FIRST_ROW_Y + row * ROW_HEIGHT
		_icons.append(load(ICON_FOLDER + str(_row_info(action)[0]) + ".png") as Texture2D)
		_labels.append(_add_text(Vector2(LABEL_X, y)))
		for column: int in Controls.SLOTS:
			_slots.append(_add_text(Vector2(SLOT_X[column] + 3.0, y)))
		_add_pad_words(row)
	_rows.draw.connect(_draw_rows)
	_refresh()
	_tell_about_row()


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


## The two lines under the rows (for the tests): what the chosen action does
## (or what just changed), then its gamepad button.
func about_text() -> String:
	return _status.text + "\n" + _pad.text


## The words for one action under the rows: what it does, then its gamepad
## button, for example "WALK UP." and "GAMEPAD: D-PAD OR LEFT STICK".
static func describe_action(action: StringName) -> PackedStringArray:
	var info := _row_info(action)
	return PackedStringArray([str(info[1]), "GAMEPAD: " + str(info[3])])


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


static func _row_info(action: StringName) -> Array:
	return ROWS.get(action, ["icon_menu_controls", "", "", "-"])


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
		_pad.text = describe_action(action)[1]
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
	_pad.text = describe_action(action)[1]
	_refresh()


func _start_waiting() -> void:
	Sound.play(&"menu_select", 0.0)
	_waiting = true
	_age = 0.0
	var action := Controls.ACTIONS[_row]
	_status.text = "PRESS A KEY OR MOUSE BUTTON FOR %s." % Controls.action_name(action)
	_pad.text = "ESC: KEEP IT AS IT IS" if action != &"pause" else ""
	_refresh()


func _move_cursor(columns: int, rows: int) -> void:
	_row = wrapi(_row + rows, 0, Controls.ACTIONS.size())
	_slot = wrapi(_slot + columns, 0, Controls.SLOTS)
	Sound.play(&"menu_move", 0.0)
	_refresh()
	_tell_about_row()


# The mouse over a row chooses it, and over a button box that box too.
# Returns true when the mouse is over a button box.
func _select_cell_under_mouse() -> bool:
	var mouse := _rows.get_local_mouse_position()
	for row: int in Controls.ACTIONS.size():
		if not _band_rect(row).has_point(mouse):
			continue
		var column := _slot
		for i: int in Controls.SLOTS:
			if _cell_rect(row, i).has_point(mouse):
				column = i
		if row != _row or column != _slot:
			var new_row := row != _row
			_row = row
			_slot = column
			Sound.play(&"menu_move", 0.0)
			_refresh()
			if new_row:
				_tell_about_row()
		return _cell_rect(row, column).has_point(mouse)
	return false


# The two lines under the rows tell about the chosen action.
func _tell_about_row() -> void:
	var words := describe_action(Controls.ACTIONS[_row])
	_status.text = words[0]
	_pad.text = words[1]


func _refresh() -> void:
	for row: int in Controls.ACTIONS.size():
		var action := Controls.ACTIONS[row]
		_labels[row].text = Controls.action_name(action)
		_labels[row].color = CHOSEN_COLOR if row == _row else LABEL_COLOR
		var events := Controls.pc_events(action)
		for column: int in Controls.SLOTS:
			var label := _slot_text(row, column)
			label.text = "-"
			label.color = EMPTY_TEXT
			if column < events.size():
				label.text = _fit(Controls.event_name(events[column]))
				label.color = LABEL_COLOR
	_rows.queue_redraw()


# A button's name, made short enough for its box.
func _fit(name: String) -> String:
	var probe := _slot_text(0, 0)
	var before := probe.text
	var shown := name
	probe.text = shown
	if probe.get_text_size().x > SLOT_SIZE.x - 5.0:
		shown = Controls.SHORT_NAMES.get(name, name)
	probe.text = shown
	while shown.length() > 1 and probe.get_text_size().x > SLOT_SIZE.x - 5.0:
		shown = shown.left(-1)
		probe.text = shown
	probe.text = before
	return shown


func _band_rect(row: int) -> Rect2:
	var y := FIRST_ROW_Y + row * ROW_HEIGHT
	return Rect2(BAND_LEFT, y - 2.0, BAND_WIDTH, ROW_HEIGHT)


func _cell_rect(row: int, column: int) -> Rect2:
	var y := FIRST_ROW_Y + row * ROW_HEIGHT
	return Rect2(Vector2(SLOT_X[column], y - 2.0), SLOT_SIZE - Vector2(0, 1))


func _slot_text(row: int, column: int) -> PixelText:
	return _slots[row * Controls.SLOTS + column]


func _add_text(at: Vector2) -> PixelText:
	var text := PixelText.new()
	text.position = at
	_rows.add_child(text)
	return text


# The letters on a gamepad button that has some (A, B, X, Y, RB and LB).
func _add_pad_words(row: int) -> void:
	var look := str(_row_info(Controls.ACTIONS[row])[2])
	if not FACE_COLORS.has(look) and look not in ["RB", "LB"]:
		return
	var label := _add_text(_pad_centre(row) + Vector2(0, 0.5))
	label.centered = true
	label.text = look
	label.color = FACE_COLORS.get(look, PAD_LIT)


func _pad_centre(row: int) -> Vector2:
	var y := FIRST_ROW_Y + row * ROW_HEIGHT
	return Vector2(PAD_X + PAD_WIDTH / 2.0, y - 2.0 + ROW_HEIGHT / 2.0).floor()


func _is_key(event: InputEvent, keys: Array[Key]) -> bool:
	var key := event as InputEventKey
	return key != null and key.physical_keycode in keys


func _draw_rows() -> void:
	_rows.draw_rect(_band_rect(_row), BAND_COLOR)
	for row: int in Controls.ACTIONS.size():
		var y := FIRST_ROW_Y + row * ROW_HEIGHT
		_rows.draw_texture(_icons[row], Vector2(ICON_X, y - 2.0))
		for column: int in Controls.SLOTS:
			var box := _cell_rect(row, column)
			var empty := _slot_text(row, column).text == "-"
			var fill := EMPTY_BOX if empty else BOX_COLOR
			if row == _row and column == _slot:
				fill = WAITING_COLOR if _waiting else CURSOR_COLOR
			_rows.draw_rect(box, fill)
			_rows.draw_rect(box.grow(-0.5), EDGE_COLOR.darkened(0.4 if empty else 0.0), false, 1.0)
		_draw_pad_button(row)


# The action's gamepad button: an arm of the D-pad lit, a round face
# button, a shoulder button, or the BACK or START button.
func _draw_pad_button(row: int) -> void:
	var look := str(_row_info(Controls.ACTIONS[row])[2])
	var centre := _pad_centre(row)
	if FACE_COLORS.has(look):
		_rows.draw_circle(centre + Vector2(0.5, 0.5), 5.0, FACE_COLORS[look].darkened(0.35))
		_rows.draw_circle(centre + Vector2(0.5, 0.5), 4.0, PAD_DARK)
	elif look in ["RB", "LB"]:
		var bumper := Rect2(centre - Vector2(8, 4), Vector2(18, 10))
		_rows.draw_rect(bumper, PAD_GREY.darkened(0.2))
		_rows.draw_rect(bumper.grow(-1.0), PAD_DARK)
	elif look == "BACK" or look == "START":
		_draw_small_button(centre, look == "START")
	else:
		_draw_d_pad(centre, look)


func _draw_d_pad(centre: Vector2, arm: String) -> void:
	var corner := centre - Vector2(4, 4)
	var across := Rect2(corner + Vector2(0, 3), Vector2(9, 3))
	var down := Rect2(corner + Vector2(3, 0), Vector2(3, 9))
	_rows.draw_rect(across.grow(1.0), DARK_EDGE)
	_rows.draw_rect(down.grow(1.0), DARK_EDGE)
	_rows.draw_rect(across, PAD_GREY.darkened(0.3))
	_rows.draw_rect(down, PAD_GREY.darkened(0.3))
	var lit: Dictionary[String, Vector2] = {
		"up": Vector2(3, 0), "down": Vector2(3, 6), "left": Vector2(0, 3), "right": Vector2(6, 3)
	}
	_rows.draw_rect(Rect2(corner + lit.get(arm, Vector2(3, 3)), Vector2(3, 3)), PAD_LIT)


# A small rounded button: START shows three lines, BACK two little boxes.
func _draw_small_button(centre: Vector2, start: bool) -> void:
	var pill := Rect2(centre - Vector2(6, 3), Vector2(13, 7))
	_rows.draw_rect(pill.grow(1.0), DARK_EDGE)
	_rows.draw_rect(pill, PAD_GREY)
	if start:
		for line: int in 3:
			_rows.draw_rect(
				Rect2(pill.position + Vector2(3, 1 + line * 2), Vector2(7, 1)), PAD_DARK
			)
	else:
		_rows.draw_rect(Rect2(pill.position + Vector2(3, 1), Vector2(4, 3)), PAD_DARK, false, 1.0)
		_rows.draw_rect(Rect2(pill.position + Vector2(6, 3), Vector2(4, 3)), PAD_DARK, false, 1.0)
