class_name WorldMap
extends CanvasLayer
## The map, opened from the pause menu: a box for every place the hero has
## been, lines for the ways between them, a ? for a way not taken yet, and a
## blinking frame round the place the hero is in now.
##
## The places, where they sit and the ways between them are in
## data/world/world_map.json. Put every new room there too: the game tests
## check that each room is on the map. Esc, Enter, the pause button or a click
## goes back. Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The map was closed.
signal closed

const MAP_DATA := "res://data/world/world_map.json"
## Distance between two places on the map, and the size of a box.
const CELL := Vector2(84, 30)
const BOX := Vector2(68, 16)
## The middle of the map is drawn here.
const MAP_CENTRE := Vector2(160, 88)
const BOX_COLOR := Color(0.18, 0.12, 0.3)
const HERE_COLOR := Color(0.5, 0.2, 0.45)
const UNKNOWN_COLOR := Color(0.1, 0.08, 0.16)
const LINE_COLOR := Color(0.7, 0.66, 0.85)
const PORTAL_COLOR := Color(0.7, 0.45, 1.0)
const FRAME_COLOR := Color(1, 1, 1, 0.55)
const HERE_FRAME_COLOR := Color(1.0, 0.99, 0.3)
const NAME_COLOR := Color(0.9, 0.9, 1.0)

var _places: Dictionary[String, Dictionary] = {}
var _paths: Array[Dictionary] = []
## Place id -> "seen" (visited), "unknown" (shown as ?) or not in it at all.
var _shown: Dictionary[String, String] = {}
var _here: String = ""
var _origin: Vector2 = Vector2.ZERO
var _age: float = 0.0

@onready var _canvas: Node2D = $Canvas
@onready var _summary: PixelText = $Summary


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var data := load_data()
	for place: Dictionary in data.get("places", []):
		_places[str(place.get("id", ""))] = place
	for path: Dictionary in data.get("paths", []):
		_paths.append(path)
	_here = place_of(RoomManager.current_room_path)
	_work_out_what_is_shown()
	_place_map()
	_add_names()
	var found := 0
	for id: String in _shown:
		if _shown[id] == "seen":
			found += 1
	_summary.text = (
		"PLACES FOUND %d OF %d   TIME %s"
		% [found, _places.size(), PlayStats.time_text(GameState.play_time)]
	)
	_canvas.draw.connect(_draw_map)


func _process(delta: float) -> void:
	_age += delta
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var click := event as InputEventMouseButton
	var clicked := click != null and click.pressed
	if clicked or event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
	elif event.is_action_pressed(&"ui_accept"):
		close()


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## The id of the place the hero is in now ("" when the room is not on the map).
func current_place() -> String:
	return _here


## True when the map shows the place as visited.
func is_shown(place_id: String) -> bool:
	return _shown.get(place_id, "") == "seen"


## True when the map shows the place as a ? (a way not taken yet).
func is_unknown(place_id: String) -> bool:
	return _shown.get(place_id, "") == "unknown"


## The flag GameState keeps once the hero has been in a room.
static func visited_flag(room_path: String) -> StringName:
	return StringName("visited_" + room_path.get_file().get_basename())


## The map data from data/world/world_map.json, or {} when it cannot be read.
static func load_data() -> Dictionary:
	var json := load(MAP_DATA) as JSON
	if json == null or not json.data is Dictionary:
		push_error("WorldMap: cannot read " + MAP_DATA)
		return {}
	return json.data as Dictionary


## The id of the place a room belongs to: its own, or the one it is inside.
## "" when the room is not on the map.
static func place_of(room_path: String) -> String:
	var data := load_data()
	for place: Dictionary in data.get("places", []):
		if str(place.get("room", "")) == room_path:
			return str(place.get("id", ""))
	var inside: Dictionary = data.get("inside", {})
	return str(inside.get(room_path, ""))


func _work_out_what_is_shown() -> void:
	var inside: Dictionary = load_data().get("inside", {})
	for id: String in _places:
		if GameState.has_flag(visited_flag(str(_places[id].get("room", "")))):
			_shown[id] = "seen"
	# A house counts as a visit to the place it is in.
	for room_path: String in inside:
		if GameState.has_flag(visited_flag(room_path)):
			_shown[str(inside[room_path])] = "seen"
	if _here != "":
		_shown[_here] = "seen"
	# A ? next to a visited place, along a path that is not a portal, unless
	# the place is a secret.
	for path: Dictionary in _paths:
		if path.get("portal", false):
			continue
		var a := str(path.get("a", ""))
		var b := str(path.get("b", ""))
		for pair: Array in [[a, b], [b, a]]:
			var from := str(pair[0])
			var to := str(pair[1])
			if _shown.get(from, "") == "seen" and not _shown.has(to) and _places.has(to):
				if not _places[to].get("secret", false):
					_shown[to] = "unknown"


# Centres the shown part of the map in the middle of the screen.
func _place_map() -> void:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for id: String in _shown:
		var cell := _cell_of(id)
		low = low.min(cell)
		high = high.max(cell)
	if low.x == INF:
		low = Vector2.ZERO
		high = Vector2.ZERO
	_origin = MAP_CENTRE - (low + high) / 2.0 * CELL


func _add_names() -> void:
	for id: String in _shown:
		var label := PixelText.new()
		label.centered = true
		label.color = NAME_COLOR
		label.text = str(_places[id].get("name", id)) if is_shown(id) else "?"
		label.position = _centre_of(id) + Vector2(0, 1)
		_canvas.add_child(label)


func _draw_map() -> void:
	for path: Dictionary in _paths:
		var a := str(path.get("a", ""))
		var b := str(path.get("b", ""))
		if not _shown.has(a) or not _shown.has(b):
			continue
		var portal: bool = path.get("portal", false)
		if portal and not (is_shown(a) and is_shown(b)):
			continue
		var color := PORTAL_COLOR if portal else LINE_COLOR
		if is_unknown(a) or is_unknown(b):
			color = Color(color, 0.45)
		_canvas.draw_line(_centre_of(a), _centre_of(b), color, 2.0)
	for id: String in _shown:
		var box := Rect2(_centre_of(id) - BOX / 2.0, BOX)
		var fill := BOX_COLOR if is_shown(id) else UNKNOWN_COLOR
		if id == _here:
			fill = HERE_COLOR
		_canvas.draw_rect(box, fill)
		var frame := FRAME_COLOR
		if id == _here and fmod(_age, 0.8) < 0.5:
			frame = HERE_FRAME_COLOR
		_canvas.draw_rect(box, frame, false, 1.0)


func _cell_of(id: String) -> Vector2:
	var place: Dictionary = _places.get(id, {})
	return Vector2(float(place.get("x", 0)), float(place.get("y", 0)))


func _centre_of(id: String) -> Vector2:
	return (_origin + _cell_of(id) * CELL).round()
