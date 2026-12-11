class_name DecorateMode
extends TableGame
## Decorating the hero's home, opened at the planning desk in the cottage
## (src/entities/objects/plan_desk.tscn). The world waits; a frame on the
## room shows the cell the hero points at, with the chosen piece of the
## furniture bag on it: green where it fits, red where it does not.
##
## Arrows (or the mouse) move the frame, Q / E (or the mouse wheel) choose a
## piece of the bag, the sword button (or a click) puts the piece down, or,
## on a piece already in the room, picks that piece up to move it. The bomb
## button (or a right click) puts the piece under the frame back in the bag.
## Esc ends, and the game is saved. The bar of the bag, with what the button
## does, sits at the bottom of the screen, or at the top while the frame is
## in the bottom half of the room.
##
## The room's HomeDecor (src/entities/objects/home_decor.gd) says where a
## piece may go; Decor (src/core/decor.gd) keeps the bag and the layout.

## How many pieces of the bag the bar shows at once.
const SLOTS := 9
const SLOT_SIZE := 26
const PANEL_HEIGHT := 52
const PANEL_COLOR := Color(0.08, 0.05, 0.1, 0.9)
const SLOT_COLOR := Color(0.24, 0.18, 0.22)
const PICKED_COLOR := Color(1.0, 0.85, 0.35)
const FITS_COLOR := Color(0.5, 1.0, 0.55, 0.8)
const BLOCKED_COLOR := Color(1.0, 0.4, 0.35, 0.8)
const PICK_UP_COLOR := Color(1.0, 0.92, 0.45)
const INFO_COLOR := Color(1.0, 0.98, 0.85)
const HELP_COLOR := Color(0.72, 0.68, 0.78)
const WARN_COLOR := Color(1.0, 0.55, 0.45)

## The cell the frame is on.
var cursor: Vector2i = Vector2i.ZERO
## The piece of the bag that the button puts down, or &"" (an empty bag).
var selected: StringName = &""

var _decor: HomeDecor = null
var _marker: Node2D = null
var _canvas: Node2D = null
var _info: PixelText = null
var _help: PixelText = null
var _counts: Array[PixelText] = []
var _first: int = 0
var _top: bool = false
var _warning: String = ""
var _warning_time: float = 0.0


func _ready() -> void:
	_decor = get_tree().get_first_node_in_group(HomeDecor.GROUP) as HomeDecor
	_build()
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if _decor != null and hero != null:
		cursor = _decor.cell_at(hero.global_position + Vector2(0, -8))
	move_cursor(cursor)
	choose(0)
	Sound.play(&"menu_select", 0.0)


func _process(delta: float) -> void:
	_warning_time = maxf(_warning_time - delta, 0.0)
	_show()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if _is_leave(event):
		stop()
	elif event is InputEventMouseMotion:
		_on_mouse_moved()
	elif event is InputEventMouseButton:
		_on_click(event as InputEventMouseButton)
	elif not _on_key(event) and not _on_move(event):
		if event.is_action_pressed(&"bomb"):
			put_away()
		elif _is_press(event) and not event.is_echo():
			press()


## Moves the frame to cell (kept inside the room: the floor and the wall
## above it).
func move_cursor(cell: Vector2i) -> void:
	if _decor == null:
		return
	var area := _decor.area
	cell.x = clampi(cell.x, area.position.x, area.end.x - 1)
	cell.y = clampi(cell.y, area.position.y - 1, area.end.y - 1)
	if cell != cursor:
		Sound.play(&"menu_move", 0.0)
	cursor = cell
	_top = cursor.y >= area.position.y + area.size.y / 2.0
	_marker.queue_redraw()


## Chooses the next piece of the bag (step 1), the one before (-1), or makes
## sure a piece of the bag is chosen (0).
func choose(step: int) -> void:
	var ids := Decor.owned_ids()
	if ids.is_empty():
		selected = &""
		return
	var at := maxi(ids.find(selected), 0) if step == 0 else ids.find(selected) + step
	selected = ids[posmod(at, ids.size())]
	if step != 0:
		Sound.play(&"menu_move", 0.0)
	_scroll_to(ids.find(selected))


## What the sword button does now, in words ("PLACE: SOFA", "PICK UP:
## BARREL"), or why it does nothing.
func what_press_does() -> String:
	if _decor == null:
		return ""
	if selected != &"" and _decor.check(selected, cursor) == "":
		return "PLACE: %s (%d IN THE BAG)" % [_name(selected), Decor.count_owned(selected)]
	var here := _decor.piece_at(cursor)
	if here != &"":
		return "PICK UP: " + _name(here)
	if selected == &"":
		return "THE FURNITURE BAG IS EMPTY."
	return _decor.check(selected, cursor)


## Presses the sword button: puts the chosen piece down where it fits, or
## picks up the piece under the frame. Returns true if something happened.
func press() -> bool:
	if _decor == null:
		return false
	if selected != &"" and _decor.place(selected, cursor):
		Sound.play(&"block_lock", 0.0)
		choose(0)
		_marker.queue_redraw()
		return true
	var picked := _decor.pick_up(cursor)
	if picked != &"":
		Sound.play(&"block_push", 0.0)
		selected = picked
		choose(0)
		_marker.queue_redraw()
		return true
	_warn(what_press_does())
	return false


## Puts the piece under the frame back in the bag. Returns true if there
## was one.
func put_away() -> bool:
	if _decor == null or _decor.pick_up(cursor) == &"":
		_warn("NOTHING TO PUT AWAY HERE.")
		return false
	Sound.play(&"chest_open", 0.0)
	choose(0)
	_marker.queue_redraw()
	return true


## Ends decorating and saves the game.
func stop() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_marker):
		_marker.queue_free()
	GameState.save_game()
	super.stop()


## The texts on the screen, for the tests.
func shown_text() -> String:
	return "%s\n%s" % [_info.text, _help.text]


func _on_click(click: InputEventMouseButton) -> void:
	if not click.pressed:
		return
	match click.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			choose(-1)
		MOUSE_BUTTON_WHEEL_DOWN:
			choose(1)
		MOUSE_BUTTON_RIGHT:
			put_away()
		MOUSE_BUTTON_LEFT:
			var point := _canvas.get_local_mouse_position()
			if not _panel_rect().has_point(point):
				press()
				return
			var ids := Decor.owned_ids()
			for i: int in SLOTS:
				if _slot_rect(i).has_point(point) and _first + i < ids.size():
					selected = ids[_first + i]
					Sound.play(&"menu_move", 0.0)


func _on_mouse_moved() -> void:
	if _decor != null and not _panel_rect().has_point(_canvas.get_local_mouse_position()):
		move_cursor(_decor.cell_at(_marker.get_global_mouse_position()))


# Q / E (or the shoulder buttons) choose, X, Backspace or Delete put away.
# Returns true if the event was one of them.
func _on_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var step := 0
	if key != null and key.pressed and not key.echo:
		if key.keycode in [KEY_X, KEY_BACKSPACE, KEY_DELETE]:
			put_away()
			return true
		step = -1 if key.keycode == KEY_Q else (1 if key.keycode == KEY_E else 0)
	elif pad != null and pad.pressed:
		if pad.button_index == JOY_BUTTON_LEFT_SHOULDER:
			step = -1
		elif pad.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			step = 1
	if step != 0:
		choose(step)
	return step != 0


# The move buttons move the frame. Returns true if the event was one.
func _on_move(event: InputEvent) -> bool:
	for step: Array in [
		[&"move_left", Vector2i.LEFT],
		[&"move_right", Vector2i.RIGHT],
		[&"move_up", Vector2i.UP],
		[&"move_down", Vector2i.DOWN],
	]:
		if event.is_action_pressed(step[0], true):
			move_cursor(cursor + (step[1] as Vector2i))
			return true
	return false


func _warn(text: String) -> void:
	_warning = text
	_warning_time = 1.6
	Sound.play(&"locked", 0.0)


func _scroll_to(index: int) -> void:
	if index < _first:
		_first = index
	elif index >= _first + SLOTS:
		_first = index - SLOTS + 1


func _name(id: StringName) -> String:
	return str(Decor.piece(id).get("name", id))


func _panel_rect() -> Rect2:
	return Rect2(0, 0 if _top else 180 - PANEL_HEIGHT, 320, PANEL_HEIGHT)


func _slot_rect(i: int) -> Rect2:
	var panel := _panel_rect()
	return Rect2(
		Vector2(160 - SLOTS * (SLOT_SIZE + 2) / 2.0 + i * (SLOT_SIZE + 2), panel.position.y + 24),
		Vector2(SLOT_SIZE, SLOT_SIZE)
	)


func _show() -> void:
	var panel := _panel_rect()
	_info.position.y = panel.position.y + 7
	_help.position.y = panel.position.y + 16
	if _warning_time > 0.0:
		_info.text = _warning
		_info.color = WARN_COLOR
	else:
		_info.text = what_press_does()
		_info.color = INFO_COLOR
	var ids := Decor.owned_ids()
	for i: int in SLOTS:
		var label := _counts[i]
		var box := _slot_rect(i)
		label.position = box.position + Vector2(SLOT_SIZE - 2, SLOT_SIZE - 9)
		var id: StringName = ids[_first + i] if _first + i < ids.size() else &""
		label.text = "%d" % Decor.count_owned(id) if Decor.count_owned(id) > 1 else ""
	_canvas.queue_redraw()


func _build() -> void:
	_canvas = Node2D.new()
	add_child(_canvas)
	_canvas.draw.connect(_draw_panel)
	_info = _text(Vector2(160, 0), INFO_COLOR)
	var keys := "%s: PLACE / PICK UP   %s: PUT AWAY   Q / E: CHOOSE   ESC: DONE"
	_help = _text(Vector2(160, 0), HELP_COLOR)
	_help.text = keys % [Controls.short_name(&"attack"), Controls.short_name(&"bomb")]
	for i: int in SLOTS:
		var label := _text(Vector2.ZERO, Color.WHITE)
		label.centered = false
		_counts.append(label)
	if _decor != null:
		_marker = Node2D.new()
		_marker.z_index = 100
		_marker.draw.connect(_draw_marker)
		_decor.add_child(_marker)


func _text(at: Vector2, color: Color) -> PixelText:
	var label := PixelText.new()
	label.position = at
	label.color = color
	label.centered = true
	label.z_index = 1
	_canvas.add_child(label)
	return label


func _draw_panel() -> void:
	var panel := _panel_rect()
	_canvas.draw_rect(panel, PANEL_COLOR)
	_canvas.draw_rect(
		Rect2(panel.position.x, panel.end.y - 1 if _top else panel.position.y, 320, 1), PICKED_COLOR
	)
	var ids := Decor.owned_ids()
	for i: int in SLOTS:
		var box := _slot_rect(i)
		var id: StringName = ids[_first + i] if _first + i < ids.size() else &""
		_canvas.draw_rect(box.grow(1), PICKED_COLOR if id == selected and id != &"" else SLOT_COLOR)
		_canvas.draw_rect(box, Color(0.14, 0.1, 0.14))
		if id != &"":
			_canvas.draw_texture(Decor.icon(id), box.position + Vector2(1, 1))
	var arrow_y := _slot_rect(0).get_center().y
	if _first > 0:
		var left := PackedVector2Array([Vector2(26, arrow_y - 5), Vector2(26, arrow_y + 5)])
		left.append(Vector2(21, arrow_y))
		_canvas.draw_colored_polygon(left, PICKED_COLOR)
	if _first + SLOTS < ids.size():
		var right := PackedVector2Array([Vector2(294, arrow_y - 5), Vector2(294, arrow_y + 5)])
		right.append(Vector2(299, arrow_y))
		_canvas.draw_colored_polygon(right, PICKED_COLOR)


# Drawn on the room itself: the frame, and the chosen piece on it.
func _draw_marker() -> void:
	if _decor == null:
		return
	var cell := Vector2(cursor) * Decor.CELL
	var size := Vector2.ONE * Decor.CELL
	var here := _decor.piece_at(cursor)
	if selected != &"" and (_decor.check(selected, cursor) == "" or here == &""):
		var fits := _decor.check(selected, cursor) == ""
		size = Vector2(Decor.size_of(selected)) * Decor.CELL
		var region := Decor.region_of(selected)
		var spot := _decor.spot_of(selected, cursor)
		var picture := Rect2(spot - Vector2(region.size.x / 2.0, region.size.y), region.size)
		var tint := Color(1, 1, 1, 0.75) if fits else Color(1, 0.45, 0.45, 0.6)
		_marker.draw_texture_rect_region(Decor.SHEET, picture, region, tint)
		_marker.draw_rect(Rect2(cell, size), FITS_COLOR if fits else BLOCKED_COLOR, false, 2.0)
	elif here != &"":
		var index := _decor.index_at(cursor)
		var top_left: Vector2i = Decor.placed[index]["cell"] if index >= 0 else cursor
		size = Vector2(Decor.size_of(here)) * Decor.CELL
		_marker.draw_rect(Rect2(Vector2(top_left) * Decor.CELL, size), PICK_UP_COLOR, false, 2.0)
	else:
		_marker.draw_rect(Rect2(cell, size), BLOCKED_COLOR, false, 2.0)
