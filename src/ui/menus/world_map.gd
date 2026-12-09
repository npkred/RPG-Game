class_name WorldMap
extends CanvasLayer
## The map, opened from the pause menu: a box for every place the hero has
## been, lines for the ways between them, a ? for a way not taken yet, and a
## blinking frame round the place the hero is in now.
##
## Places with a waystone the hero has woken (src/entities/objects/waystone.gd)
## get a glowing mark: the arrow keys pick one and Enter (or a click on it)
## travels there, unless a boss is fighting in the room.
##
## A gold diamond marks the place where the main quest goes on, and a small
## dot each place where another quest the hero knows about goes on (the
## "where" of each step in data/world/journal.json). With the scout eye
## (found in the wreck after the end), a pink sparkle marks each place where a
## piece of heart or a secret is still hidden (the "where" of each hint).
##
## Pointing at a place with the mouse, or picking a waystone with the arrow
## keys, shows a tip (src/ui/menus/info_tip.gd) that tells what the marks on
## it mean: the quests that go on there, an awake or sleeping waystone, and
## how much is still hidden there.
##
## The places, where they sit and the ways between them are in
## data/world/world_map.json. Put every new room there too: the game tests
## check that each room is on the map. Esc, the pause button or a click away
## from the places goes back (Enter too, with no waystone to travel to). Laid
## out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The map was closed.
signal closed
## The player chose to travel to the waystone in this room.
signal travel_chosen(room_path: String)

const MAP_DATA := "res://data/world/world_map.json"
## Distance between two places on the map, and the size of a box.
const CELL := Vector2(84, 26)
const BOX := Vector2(68, 16)
## The middle of the map is drawn here.
const MAP_CENTRE := Vector2(160, 86)
const BOX_COLOR := Color(0.18, 0.12, 0.3)
const HERE_COLOR := Color(0.5, 0.2, 0.45)
const UNKNOWN_COLOR := Color(0.1, 0.08, 0.16)
const LINE_COLOR := Color(0.7, 0.66, 0.85)
const PORTAL_COLOR := Color(0.7, 0.45, 1.0)
const FRAME_COLOR := Color(1, 1, 1, 0.55)
const HERE_FRAME_COLOR := Color(1.0, 0.99, 0.3)
const NAME_COLOR := Color(0.9, 0.9, 1.0)
const STONE_COLOR := Waystone.GLOW_COLOR
const GOAL_COLOR := Color(1.0, 0.8, 0.2)
const SIDE_GOAL_COLOR := Color(0.85, 0.85, 1.0)
const HIDDEN_COLOR := Color(1.0, 0.55, 0.9)
const TIP_GOLD := Color(1.0, 0.82, 0.3)
const TIP_MUTED := Color(0.62, 0.58, 0.78)
const TRAVEL_HELP := "ARROWS: PICK A WAYSTONE  ENTER: GO  ESC: BACK"
const BOSS_HELP := "NO TRAVEL WHILE A BOSS FIGHTS  ESC: BACK"
const ESCAPE_HELP := "NO TRAVEL NOW: RUN FOR THE PORTAL!  ESC: BACK"

var _places: Dictionary[String, Dictionary] = {}
var _paths: Array[Dictionary] = []
## Place id -> "seen" (visited), "unknown" (shown as ?) or not in it at all.
var _shown: Dictionary[String, String] = {}
var _here: String = ""
var _origin: Vector2 = Vector2.ZERO
var _age: float = 0.0
## Places with an awake waystone, and the one picked for travel ("" when
## travel is not possible now).
var _targets: Array[String] = []
var _selected: String = ""
## Place id -> "main" or "side": the places marked as where a quest goes on.
var _goal_marks: Dictionary[String, String] = {}
## Place id -> how many things are still hidden there (only with the scout eye).
var _hidden: Dictionary[String, int] = {}
## The place the mouse points at ("" for none).
var _pointed: String = ""

@onready var _canvas: Node2D = $Canvas
@onready var _summary: PixelText = $Summary
@onready var _help: PixelText = $Help
@onready var _tip: InfoTip = $Tip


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
		"PLACES FOUND %d OF %d   TIME %s   %s"
		% [
			found,
			_places.size(),
			PlayStats.time_text(GameState.play_time),
			DayNight.part_of_day(),
		]
	)
	_find_targets()
	_find_goal_marks()
	_find_hidden_marks()
	_canvas.draw.connect(_draw_map)


func _process(delta: float) -> void:
	_age += delta
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event is InputEventMouse:
		var spot := (_canvas.make_input_local(event) as InputEventMouse).position
		point(spot)
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_click(spot)
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
	elif event.is_action_pressed(&"ui_accept"):
		if _selected != "":
			travel()
		else:
			close()
	elif _selected != "":
		for pair: Array in [
			[&"ui_left", Vector2.LEFT],
			[&"ui_right", Vector2.RIGHT],
			[&"ui_up", Vector2.UP],
			[&"ui_down", Vector2.DOWN]
		]:
			var action := StringName(pair[0])
			var move := StringName(str(action).replace("ui_", "move_"))
			if event.is_action_pressed(action, true) or event.is_action_pressed(move, true):
				_move_selection(pair[1] as Vector2)


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## The id of the place the hero is in now ("" when the room is not on the map).
func current_place() -> String:
	return _here


## The places the hero can travel to now: each has an awake waystone. Empty
## while a boss is fighting.
func travel_targets() -> Array[String]:
	return _targets if _selected != "" else ([] as Array[String])


## The place picked for travel ("" when travel is not possible now).
func selected_place() -> String:
	return _selected


## Picks a place to travel to, if its waystone is awake, and shows its tip.
func select(place_id: String) -> void:
	if _selected != "" and _targets.has(place_id) and place_id != _selected:
		_selected = place_id
		_pointed = ""
		Sound.play(&"menu_move", 0.0)
		_show_tip()


## The mouse points at this spot of the 320 x 180 grid: the place there, if
## any, shows its tip.
func point(spot: Vector2) -> void:
	var place := _place_under(spot)
	if place != _pointed:
		_pointed = place
		_show_tip()


## Where the box of a place is on the 320 x 180 grid.
func place_rect(place_id: String) -> Rect2:
	return Rect2(_centre_of(place_id) - BOX / 2.0, BOX)


## The words of the tip shown now ("" for none; the tests read them).
func tip_text() -> String:
	return _tip.shown_text()


## What the tip of a place says: its name, whether the hero is there, the
## quests that go on there, its waystone and how much is still hidden there.
func place_tip(place_id: String) -> Dictionary:
	if not _shown.has(place_id):
		return {}
	if is_unknown(place_id):
		return {"title": "???", "text": "A WAY YOU HAVE NOT TAKEN YET.", "color": TIP_MUTED}
	var parts := PackedStringArray()
	if place_id == _here:
		parts.append("YOU ARE HERE.")
	var quests := PackedStringArray()
	for entry: Dictionary in Journal.entries():
		if not entry.get("done", true) and str(entry.get("where", "")) == place_id:
			quests.append(str(entry.get("title", "")))
	if not quests.is_empty():
		parts.append("QUESTS GO ON HERE: %s." % ", ".join(quests))
	if _targets.has(place_id):
		parts.append("A WAYSTONE IS AWAKE HERE.")
	elif str(_places[place_id].get("waystone", "")) != "":
		parts.append("A WAYSTONE SLEEPS HERE: WALK UP TO IT TO WAKE IT.")
	if _hidden.has(place_id):
		parts.append("STILL HIDDEN HERE: %d." % _hidden[place_id])
	if parts.is_empty():
		parts.append("YOU HAVE BEEN HERE.")
	var travel_here := _selected != "" and _targets.has(place_id) and place_id != _here
	return {
		"title": str(_places[place_id].get("name", place_id)),
		"text": " ".join(parts),
		"hint": "CLICK OR ENTER: TRAVEL HERE" if travel_here else "",
		"color": TIP_GOLD,
	}


## Travels to the waystone of the picked place: asks for the room change and
## closes the map.
func travel() -> void:
	if _selected == "":
		return
	Sound.play(&"waystone_travel", 0.0)
	travel_chosen.emit(str(_places[_selected].get("room", "")))
	queue_free()


## The places marked as where a quest goes on: place id -> "main" (the main
## quest) or "side" (any other quest).
func goal_marks() -> Dictionary[String, String]:
	return _goal_marks.duplicate()


## The places marked as where something is still hidden: place id -> how
## many. Empty without the scout eye.
func hidden_marks() -> Dictionary[String, int]:
	return _hidden.duplicate()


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


# Lists the places with an awake waystone and picks the one nearest to the
# hero, unless a boss is fighting.
func _find_targets() -> void:
	for id: String in _places:
		var stone := StringName(str(_places[id].get("waystone", "")))
		if stone != &"" and GameState.has_flag(Waystone.flag_of(stone)) and is_shown(id):
			_targets.append(id)
	if _targets.is_empty():
		return
	if not Waystone.can_travel(get_tree()):
		_help.text = ESCAPE_HELP if ShipEscape.find(get_tree()) != null else BOSS_HELP
		return
	_help.text = TRAVEL_HELP
	var here := _cell_of(_here)
	_selected = _targets[0]
	for id: String in _targets:
		if _cell_of(id).distance_to(here) < _cell_of(_selected).distance_to(here):
			_selected = id


# With the scout eye: the places on the map that still hide something, and
# how many things in all (on the line at the bottom).
func _find_hidden_marks() -> void:
	if not GameState.has_item(Items.SCOUT_EYE):
		return
	var total := 0
	var hidden := Journal.hidden_places()
	for id: String in hidden:
		total += hidden[id]
		if _shown.has(id):
			_hidden[id] = hidden[id]
	_summary.text += "   HIDDEN %d" % total


# Picks the nearest waystone place in a direction on the map.
# Only places on the map get a mark; the main quest wins over the others.
func _find_goal_marks() -> void:
	var goals := Journal.goals()
	for quest: String in goals:
		var id := goals[quest]
		if not _shown.has(id):
			continue
		if quest == "main" or not _goal_marks.has(id):
			_goal_marks[id] = "main" if quest == "main" else "side"


# A click on a place with an awake waystone travels there; a click away from
# every place closes the map.
func _click(spot: Vector2) -> void:
	var place := _place_under(spot)
	if _selected != "" and _targets.has(place):
		select(place)
		travel()
	elif place == "":
		close()


func _show_tip() -> void:
	var place := _pointed if _pointed != "" else _selected
	if place == "" or not _shown.has(place):
		_tip.hide_tip()
		return
	_tip.show_tip(place_rect(place), place_tip(place))


func _move_selection(direction: Vector2) -> void:
	var from := _cell_of(_selected)
	var best := ""
	var best_score := INF
	for id: String in _targets:
		var offset := _cell_of(id) - from
		var ahead := offset.dot(direction)
		if id == _selected or ahead <= 0.0:
			continue
		# Straight ahead counts more than off to the side.
		var score := ahead + 2.0 * absf(offset.cross(direction))
		if score < best_score:
			best_score = score
			best = id
	if best != "":
		select(best)


# The place whose box holds a point of the canvas, or "".
func _place_under(point: Vector2) -> String:
	for id: String in _shown:
		if Rect2(_centre_of(id) - BOX / 2.0, BOX).has_point(point):
			return id
	return ""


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
	# A small glowing stone on each place with an awake waystone, and a frame
	# round the one picked for travel.
	var pulse := 0.5 + 0.5 * sin(_age * 6.0)
	for id: String in _goal_marks:
		var spot := _centre_of(id) + Vector2(BOX.x / 2.0 - 5.0, 0.0)
		if _goal_marks[id] == "main":
			var size := 3.0 + pulse
			var diamond := PackedVector2Array(
				[
					spot + Vector2(0, -size),
					spot + Vector2(size, 0),
					spot + Vector2(0, size),
					spot + Vector2(-size, 0),
				]
			)
			_canvas.draw_colored_polygon(diamond, GOAL_COLOR)
		else:
			_canvas.draw_rect(Rect2(spot - Vector2(1, 1), Vector2(2, 2)), SIDE_GOAL_COLOR)
	for id: String in _hidden:
		_draw_sparkle(_centre_of(id) + Vector2(BOX.x / 2.0 - 5.0, -BOX.y / 2.0), pulse)
	for id: String in _targets:
		var left := _centre_of(id) + Vector2(-BOX.x / 2.0 + 3.0, -3.0)
		_canvas.draw_rect(Rect2(left, Vector2(3, 6)), STONE_COLOR)
		if id == _selected:
			var box := Rect2(_centre_of(id) - BOX / 2.0, BOX).grow(2.0)
			_canvas.draw_rect(box, Color(STONE_COLOR, 0.5 + 0.5 * pulse), false, 1.0)


# A small twinkling four-pointed star.
func _draw_sparkle(spot: Vector2, pulse: float) -> void:
	var color := Color(HIDDEN_COLOR, 0.65 + 0.35 * pulse)
	_canvas.draw_rect(Rect2(spot + Vector2(-3, 0), Vector2(7, 1)), color)
	_canvas.draw_rect(Rect2(spot + Vector2(0, -3), Vector2(1, 7)), color)
	_canvas.draw_rect(Rect2(spot + Vector2(-1, -1), Vector2(3, 3)), HIDDEN_COLOR)
	_canvas.draw_rect(Rect2(spot, Vector2(1, 1)), Color.WHITE)


func _cell_of(id: String) -> Vector2:
	var place: Dictionary = _places.get(id, {})
	return Vector2(float(place.get("x", 0)), float(place.get("y", 0)))


func _centre_of(id: String) -> Vector2:
	return (_origin + _cell_of(id) * CELL).round()
