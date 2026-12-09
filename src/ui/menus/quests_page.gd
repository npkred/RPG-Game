class_name QuestsPage
extends ScreenPage
## The QUESTS page of the HERO screen: a row for every quest the hero has
## heard of (src/core/journal.gd, from data/world/journal.json), the
## unfinished ones first, then the bounty on the board, then the finished
## ones. A row shows a picture (a crown for the main quest, a note for a side
## quest, a skull for the bounty, a green tick once done), the quest's name,
## a dot for each step (green once done, gold for the step now) and the place
## on the map where it goes on. The tip of a row tells what to do next.
##
## Nine rows fit. With more, moving the focus past the last row, the mouse
## wheel over the list, or the little arrows at the right scroll it. Below
## the list three boxes count the pieces of heart, the secrets and the quests
## done, each with a tip of its own.

const MAIN_ICON: Texture2D = preload("res://assets/ui/icons/icon_quest_main.png")
const SIDE_ICON: Texture2D = preload("res://assets/ui/icons/icon_quest_side.png")
const DONE_ICON: Texture2D = preload("res://assets/ui/icons/icon_quest_done.png")
const BOUNTY_ICON: Texture2D = preload("res://assets/ui/icons/icon_skull.png")
const PLACE_ICON: Texture2D = preload("res://assets/ui/icons/icon_menu_map.png")
const PIECE_ICON: Texture2D = preload("res://assets/ui/icons/icon_heart_piece.png")
const SECRET_ICON: Texture2D = preload("res://assets/ui/icons/icon_secret.png")
## The rows: the first one's top left, the size of one, the space each takes
## and how many fit.
const ROW_ORIGIN := Vector2(8, 26)
const ROW_SIZE := Vector2(292, 12)
const ROW_STEP := 13.0
const ROWS_SHOWN := 9
## Where the parts of a row start, from its left edge.
const TITLE_X := 16.0
const DOTS_X := 146.0
const PLACE_X := 212.0
## A step's dot and the space it takes.
const DOT := 4.0
const DOT_STEP := 5.0
## The two little arrows that scroll the list.
const UP_ARROW := Rect2(303, 26, 11, 12)
const DOWN_ARROW := Rect2(303, 130, 11, 12)
## The three counts under the list: the first box and the step to the next.
const FIRST_COUNT := Rect2(11, 149, 94, 14)
const COUNT_STEP := 102.0
const COUNTS: Array[StringName] = [&"pieces", &"secrets", &"quests"]
const OPEN_COLOR := Color(1.0, 0.86, 0.45)
const DONE_COLOR := Color(0.55, 0.8, 0.6)
const DONE_TEXT := Color(0.6, 0.62, 0.72)
const LATER_DOT := Color(0.2, 0.17, 0.32)

var _entries: Array[Dictionary] = []
## The name on the map of each place, by its id.
var _place_names: Dictionary[String, String] = {}
## The row at the top of the list.
var _first: int = 0
var _row_labels: Array[PixelText] = []
var _count_texts: Array[PixelText] = []


func _ready() -> void:
	for place: Dictionary in WorldMap.load_data().get("places", []):
		_place_names[str(place.get("id", ""))] = str(place.get("name", ""))
	for i: int in COUNTS.size():
		var box := _count_rect(i)
		_count_texts.append(_add_text(box.position + Vector2(15, 3), TEXT_COLOR))
	refresh()


func spot_count() -> int:
	return _entries.size() + COUNTS.size() + 2


func spot_rect(index: int) -> Rect2:
	var rows := _entries.size()
	if index < rows:
		return Rect2(ROW_ORIGIN + Vector2(0, (index - _first) * ROW_STEP), ROW_SIZE)
	if index < rows + COUNTS.size():
		return _count_rect(index - rows)
	if index == rows + COUNTS.size():
		return UP_ARROW if _first > 0 else Rect2()
	return DOWN_ARROW if _first + ROWS_SHOWN < rows else Rect2()


func spot_id(index: int) -> StringName:
	var rows := _entries.size()
	if index < 0 or index >= spot_count():
		return &""
	if index < rows:
		return StringName(str(_entries[index]["id"]))
	if index < rows + COUNTS.size():
		return COUNTS[index - rows]
	return &"up" if index == rows + COUNTS.size() else &"down"


func tip(index: int) -> Dictionary:
	var rows := _entries.size()
	if index < 0 or index >= spot_count():
		return {}
	if index < rows:
		return _row_tip(_entries[index])
	if index < rows + COUNTS.size():
		return _count_tip(COUNTS[index - rows])
	var up := index == rows + COUNTS.size()
	var more := _first if up else rows - _first - ROWS_SHOWN
	return {
		"title": "MORE QUESTS",
		"text": "%d MORE %s." % [more, "ABOVE" if up else "BELOW"],
		"hint": "CLICK: SCROLL %s" % ("UP" if up else "DOWN"),
		"color": GOLD,
	}


## A click (or Enter) on one of the little arrows scrolls the list.
func use(index: int) -> bool:
	var arrows := _entries.size() + COUNTS.size()
	if index == arrows:
		return scroll(-1)
	if index == arrows + 1:
		return scroll(1)
	return false


func refresh() -> void:
	_entries = Journal.entries()
	_first = clampi(_first, 0, maxi(_entries.size() - ROWS_SHOWN, 0))
	var pieces := Journal.count("heart_pieces")
	var secrets := Journal.count("secrets")
	var quests := Journal.count_quests()
	_count_texts[0].text = "PIECES %d/%d" % [pieces.x, pieces.y]
	_count_texts[1].text = "SECRETS %d/%d" % [secrets.x, secrets.y]
	_count_texts[2].text = "QUESTS %d/%d" % [quests.x, quests.y]
	_lay_out()


## The counts (the tests read them): "PIECES OF HEART 1 OF 16   SECRETS 1 OF
## 7   QUESTS DONE 0 OF 22".
func shown_text() -> String:
	var pieces := Journal.count("heart_pieces")
	var secrets := Journal.count("secrets")
	var quests := Journal.count_quests()
	return (
		"PIECES OF HEART %d OF %d   SECRETS %d OF %d   QUESTS DONE %d OF %d"
		% [pieces.x, pieces.y, secrets.x, secrets.y, quests.x, quests.y]
	)


## The names of the quests in the rows shown now, top to bottom.
func shown_titles() -> PackedStringArray:
	var titles := PackedStringArray()
	for entry: Dictionary in _entries.slice(_first, _first + ROWS_SHOWN):
		titles.append(str(entry["title"]))
	return titles


## Every quest the page lists, as Journal.entries() gives them.
func get_entries() -> Array[Dictionary]:
	return _entries


## Puts the focus on a spot and scrolls the list so that a row in focus is
## shown.
func set_focus(index: int) -> void:
	super(index)
	if focused < _entries.size():
		_first = clampi(_first, maxi(focused - ROWS_SHOWN + 1, 0), focused)
		_lay_out()


## The spot under a point, or -1: only the rows shown count.
func spot_at(point: Vector2) -> int:
	for i: int in spot_count():
		if (i >= _entries.size() or _is_shown(i)) and spot_rect(i).has_point(point):
			return i
	return -1


## Up and down go from row to row (scrolling the list when needed), down
## from the last row to the counts, up from the counts to the last row shown.
func step_from(index: int, direction: Vector2) -> int:
	var rows := _entries.size()
	var counts_end := rows + COUNTS.size()
	var to := -1
	if index < rows:
		if direction == Vector2.UP:
			to = index - 1
		elif direction == Vector2.DOWN:
			to = index + 1 if index + 1 < rows else rows + 1
	elif index >= counts_end:
		# One of the little arrows: left goes back to the list.
		if direction == Vector2.LEFT:
			to = _first if index == counts_end else _last_shown()
	elif direction == Vector2.UP:
		to = _last_shown()
	elif direction == Vector2.LEFT and index > rows:
		to = index - 1
	elif direction == Vector2.RIGHT and index + 1 < counts_end:
		to = index + 1
	return to


## Moves the list one row up (step -1) or down (step 1). Returns false when
## all the rows fit, so there is nothing to scroll.
func scroll(step: int) -> bool:
	var rows := _entries.size()
	if rows <= ROWS_SHOWN:
		return false
	var first := clampi(_first + step, 0, rows - ROWS_SHOWN)
	if first == _first:
		return true
	_first = first
	Sound.play(&"menu_move", 0.0)
	if focused < rows:
		focused = clampi(focused, _first, _last_shown())
	elif not spot_rect(focused).has_area():
		# The arrow in focus went away: the row next to it gets the focus.
		focused = _first if focused == rows + COUNTS.size() else _last_shown()
	_lay_out()
	return true


func _is_shown(index: int) -> bool:
	return index >= _first and index < _first + ROWS_SHOWN


func _last_shown() -> int:
	return mini(_first + ROWS_SHOWN, _entries.size()) - 1


func _count_rect(index: int) -> Rect2:
	var box := FIRST_COUNT
	box.position.x += index * COUNT_STEP
	return box


func _icon_of(entry: Dictionary) -> Texture2D:
	if entry["done"]:
		return DONE_ICON
	match str(entry["id"]):
		"main":
			return MAIN_ICON
		"bounty":
			return BOUNTY_ICON
	return SIDE_ICON


func _place_of(entry: Dictionary) -> String:
	return str(_place_names.get(str(entry.get("where", "")), ""))


func _row_tip(entry: Dictionary) -> Dictionary:
	var done: bool = entry["done"]
	var words := str(entry["text"])
	var steps := int(entry.get("steps", 0))
	if not done and steps > 1:
		words += " STEP %d OF %d." % [int(entry["step"]) + 1, steps]
	if not done and _place_of(entry) != "":
		words += " WHERE: %s." % _place_of(entry)
	return {
		"icon": _icon_of(entry),
		"title": str(entry["title"]) + ("   DONE!" if done else ""),
		"text": words,
		"color": DONE_COLOR if done else OPEN_COLOR,
	}


func _count_tip(count: StringName) -> Dictionary:
	match count:
		&"pieces":
			var pieces := Journal.count("heart_pieces")
			return {
				"icon": PIECE_ICON,
				"title": "PIECES OF HEART   %d OF %d" % [pieces.x, pieces.y],
				"text": "EVERY FOUR PIECES YOU FIND MAKE A NEW HEART. ORLA THE SEER SELLS HINTS.",
				"color": GOLD,
			}
		&"secrets":
			var secrets := Journal.count("secrets")
			return {
				"icon": SECRET_ICON,
				"title": "SECRETS   %d OF %d" % [secrets.x, secrets.y],
				"text": "HIDDEN PLACES YOU HAVE FOUND. ORLA THE SEER SELLS HINTS TO THESE TOO.",
				"color": GOLD,
			}
	var quests := Journal.count_quests()
	return {
		"icon": DONE_ICON,
		"title": "QUESTS DONE   %d OF %d" % [quests.x, quests.y],
		"text": "A QUEST SHOWS UP HERE ONCE YOU HEAR OF IT. TALK TO EVERYONE!",
		"color": GOLD,
	}


# The words of the rows shown: their names and places.
func _lay_out() -> void:
	for label: PixelText in _row_labels:
		label.free()
	_row_labels.clear()
	for i: int in range(_first, _last_shown() + 1):
		var entry := _entries[i]
		var box := spot_rect(i)
		var done: bool = entry["done"]
		var title := _add_text(box.position + Vector2(TITLE_X, 2), OPEN_COLOR, str(entry["title"]))
		_row_labels.append(title)
		var place := "DONE" if done else _place_of(entry)
		var where := _add_text(box.position + Vector2(PLACE_X + 13, 2), TEXT_COLOR, place)
		_row_labels.append(where)
		if done:
			title.color = DONE_COLOR
			where.color = DONE_COLOR
	queue_redraw()


func _draw() -> void:
	for i: int in range(_first, _last_shown() + 1):
		var entry := _entries[i]
		var box := spot_rect(i)
		var done: bool = entry["done"]
		draw_rect(box.grow(1.0), DARK_EDGE)
		draw_rect(box, BOX_COLOR.darkened(0.3) if done else BOX_COLOR)
		draw_rect(box.grow(-0.5), EDGE_COLOR.darkened(0.3 if done else 0.0), false, 1.0)
		draw_texture(_icon_of(entry), box.position + Vector2(3, 1))
		_draw_dots(box, entry)
		if not done and _place_of(entry) != "":
			draw_texture(PLACE_ICON, box.position + Vector2(PLACE_X, 1))
	for arrow: int in [0, 1]:
		var box := spot_rect(_entries.size() + COUNTS.size() + arrow)
		if box.has_area():
			_draw_scroll_arrow(box, arrow == 0)
	for i: int in COUNTS.size():
		var box := _count_rect(i)
		_draw_frame(box, PANEL_COLOR, EDGE_COLOR.darkened(0.2))
		var icons: Array[Texture2D] = [PIECE_ICON, SECRET_ICON, DONE_ICON]
		draw_texture(icons[i], box.position + Vector2(3, 2))


# A dot for each step: green once done, gold for the step now, dark for
# the steps still to come.
func _draw_dots(box: Rect2, entry: Dictionary) -> void:
	var steps := int(entry.get("steps", 0))
	var done_steps := int(entry.get("step", 0))
	for s: int in steps:
		var dot := Rect2(box.position + Vector2(DOTS_X + s * DOT_STEP, 4), Vector2(DOT, DOT))
		var color := LATER_DOT
		if s < done_steps:
			color = GOOD_COLOR
		elif s == done_steps:
			color = GOLD
		draw_rect(dot.grow(1.0), DARK_EDGE)
		draw_rect(dot, color)


# A little box with a triangle pointing up or down.
func _draw_scroll_arrow(box: Rect2, up: bool) -> void:
	_draw_frame(box, PANEL_COLOR, EDGE_COLOR)
	var middle := box.get_center().round()
	var tip_y := middle.y - 2.0 if up else middle.y + 2.0
	var base_y := middle.y + 2.0 if up else middle.y - 2.0
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(middle.x, tip_y),
				Vector2(middle.x - 3.5, base_y),
				Vector2(middle.x + 3.5, base_y),
			]
		),
		GOLD
	)
