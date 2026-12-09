class_name MenuList
extends Node2D
## A list of choices, one per line, for the title screen and the pause menu.
## Up and down (arrow keys, W/S, the gamepad, or the mouse) choose a line,
## Enter or a click picks it. Left and right change a line that shows a value,
## such as a volume.
##
## Fill it with add_item(), then hand it the menu's input events with
## handle_input(). Each line is centred on this node, unless it has a
## picture (set_icon()): then the picture stands at the left end of the bar
## and the words follow it.

## A line was picked (Enter, Space, the gamepad's A button or a click).
signal chosen(id: StringName)
## Left or right was pressed on a line that shows a value: step is -1 or 1.
signal adjusted(id: StringName, step: int)
## Another line was chosen (up, down, or the mouse).
signal highlighted(id: StringName)

## The usual distance from the top of one line to the next, in pixels.
const LINE_HEIGHT := 13.0
const COLOR := Color(0.85, 0.85, 0.95)
const SELECTED_COLOR := Color(1.0, 0.99, 0.25)
const BAR_COLOR := Color(0.96, 0.56, 0.82, 0.35)
## The bar behind the chosen line: how far above the middle of the line it
## starts, and how tall it is (the letters with their outline and shadow).
const BAR_TOP := 6.0
const BAR_HEIGHT := 11.0
## A line's picture: how far right of the left end of the bar, and the space
## it takes before the words.
const ICON_INSET := 3.0
const ICON_ROOM := 15.0
## Pictures of the lines not chosen are a little dimmer.
const ICON_DIM := Color(1, 1, 1, 0.6)

## Width of the bar behind the chosen line, in pixels.
@export var bar_width: float = 150.0
## Pixels from the top of one line to the next (less fits more lines).
@export var line_height: float = LINE_HEIGHT

## The line chosen now (0 = the top one).
var selected: int = 0

var _ids: Array[StringName] = []
var _labels: Array[String] = []
var _values: Array[String] = []
var _texts: Array[PixelText] = []
var _icons: Dictionary[StringName, Texture2D] = {}
var _pressed_line: int = -1


## Adds a line at the bottom. value: shown after the label ("MUSIC: 60%");
## leave it empty for a plain choice.
func add_item(id: StringName, label: String, value: String = "") -> void:
	var text := PixelText.new()
	text.centered = true
	text.position = Vector2(0, _ids.size() * line_height)
	add_child(text)
	_ids.append(id)
	_labels.append(label)
	_values.append(value)
	_texts.append(text)
	_refresh()


## Removes every line (the title screen swaps its lines this way).
func clear() -> void:
	for text: PixelText in _texts:
		text.free()
	_ids.clear()
	_icons.clear()
	_labels.clear()
	_values.clear()
	_texts.clear()
	selected = 0
	_pressed_line = -1
	queue_redraw()


## Changes the label of a line (the CHARACTER page shows ranks in them).
func set_label(id: StringName, label: String) -> void:
	var line := _ids.find(id)
	if line >= 0:
		_labels[line] = label
		_refresh()


## Gives a line a picture (10 x 10, like the icons in assets/ui/icons/).
func set_icon(id: StringName, icon: Texture2D) -> void:
	var line := _ids.find(id)
	if line < 0:
		return
	_icons[id] = icon
	_texts[line].centered = false
	_texts[line].position = Vector2(
		-bar_width / 2.0 + ICON_INSET + ICON_ROOM, line * line_height - 5.0
	)
	queue_redraw()


## Changes the value a line shows.
func set_value(id: StringName, value: String) -> void:
	var line := _ids.find(id)
	if line >= 0:
		_values[line] = value
		_refresh()


## The ids of the lines, top to bottom.
func ids() -> Array[StringName]:
	return _ids.duplicate()


## The id of the chosen line, or &"" when the list is empty.
func selected_id() -> StringName:
	return _ids[selected] if selected < _ids.size() else &""


func select(id: StringName) -> void:
	var line := _ids.find(id)
	if line >= 0:
		var moved := line != selected
		selected = line
		_refresh()
		if moved:
			highlighted.emit(id)


## What a line shows right now, for example "MUSIC: 60%".
func item_text(id: StringName) -> String:
	var line := _ids.find(id)
	return _texts[line].text if line >= 0 else ""


## Moves, picks or changes lines for a key, button or mouse event. Returns
## true when the event was used.
func handle_input(event: InputEvent) -> bool:
	if _ids.is_empty():
		return false
	if event is InputEventMouse:
		return _handle_mouse(event as InputEventMouse)
	if _pressed(event, [&"ui_up", &"move_up"], true):
		_move(-1)
	elif _pressed(event, [&"ui_down", &"move_down"], true):
		_move(1)
	elif _pressed(event, [&"ui_left", &"move_left"], true):
		_adjust(-1)
	elif _pressed(event, [&"ui_right", &"move_right"], true):
		_adjust(1)
	elif _pressed(event, [&"ui_accept"], false):
		_pick()
	else:
		return false
	return true


func _draw() -> void:
	if _ids.is_empty():
		return
	draw_rect(_line_rect(selected), BAR_COLOR)
	for line: int in _ids.size():
		var icon: Texture2D = _icons.get(_ids[line], null)
		if icon != null:
			var spot := Vector2(-bar_width / 2.0 + ICON_INSET, line * line_height - 5.0)
			draw_texture(icon, spot, Color.WHITE if line == selected else ICON_DIM)


func _handle_mouse(event: InputEventMouse) -> bool:
	var line := _line_under_mouse()
	if event is InputEventMouseMotion:
		if line >= 0 and line != selected:
			selected = line
			Sound.play(&"menu_move", 0.0)
			_refresh()
			highlighted.emit(_ids[line])
		return line >= 0
	var button := event as InputEventMouseButton
	if button == null or line < 0:
		return false
	match button.button_index:
		MOUSE_BUTTON_LEFT:
			if button.pressed:
				_pressed_line = line
			elif line == _pressed_line:
				_pressed_line = -1
				selected = line
				# A click on a value line: its left half lowers it, its right
				# half raises it.
				if _values[line] != "":
					_adjust(-1 if get_local_mouse_position().x < 0.0 else 1)
				else:
					_pick()
		MOUSE_BUTTON_WHEEL_UP:
			if button.pressed:
				_adjust(1)
		MOUSE_BUTTON_WHEEL_DOWN:
			if button.pressed:
				_adjust(-1)
	return true


func _move(step: int) -> void:
	selected = wrapi(selected + step, 0, _ids.size())
	Sound.play(&"menu_move", 0.0)
	_refresh()
	highlighted.emit(_ids[selected])


func _adjust(step: int) -> void:
	if _values[selected] == "":
		return
	adjusted.emit(_ids[selected], step)


func _pick() -> void:
	Sound.play(&"menu_select", 0.0)
	chosen.emit(_ids[selected])


func _refresh() -> void:
	for line: int in _ids.size():
		var text := _labels[line]
		if _values[line] != "":
			var value := _values[line]
			if line == selected:
				value = "< %s >" % value
			text = "%s: %s" % [text, value]
		_texts[line].text = text
		_texts[line].color = SELECTED_COLOR if line == selected else COLOR
	queue_redraw()


func _line_rect(line: int) -> Rect2:
	return Rect2(-bar_width / 2.0, line * line_height - BAR_TOP, bar_width, BAR_HEIGHT)


func _line_under_mouse() -> int:
	var mouse := get_local_mouse_position()
	for line: int in _ids.size():
		var rect := _line_rect(line)
		# The whole line height, so there is no gap between two lines.
		rect.size.y = line_height
		if rect.has_point(mouse):
			return line
	return -1


func _pressed(event: InputEvent, actions: Array[StringName], allow_echo: bool) -> bool:
	for action: StringName in actions:
		if InputMap.has_action(action) and event.is_action_pressed(action, allow_echo):
			return true
	return false
