class_name BestiaryMenu
extends CanvasLayer
## The CREATURES page, opened from the pause menu: a box for every kind of
## enemy (data/world/bestiary.json). A kind the hero has not beaten yet shows
## only as a dark shape; once one is beaten its picture, its name, how many
## were beaten and a few words about it are shown.
##
## The arrow keys (or a click) pick a box; Esc, Enter or the pause button go
## back. Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The page was closed.
signal closed

const COLUMNS := 7
## Where the first box is, and the space each box takes.
const ORIGIN := Vector2(22, 24)
const CELL := Vector2(40, 34)
## The gap between two boxes.
const GAP := 4.0
const BOX_COLOR := Color(0.14, 0.11, 0.22)
const EDGE_COLOR := Color(0.3, 0.26, 0.42)
const PICKED_COLOR := Color(1.0, 0.86, 0.45)
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.85)
const UNKNOWN_TEXT := "BEAT ONE TO LEARN ABOUT IT."

var _creatures: Array[Dictionary] = []
var _pictures: Array[AtlasTexture] = []
var _picked: int = 0

@onready var _board: Node2D = $Board
@onready var _title: PixelText = $Title
@onready var _name: PixelText = $Name
@onready var _text: PixelText = $Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_creatures = Bestiary.creatures()
	for creature: Dictionary in _creatures:
		_pictures.append(Bestiary.picture(creature))
	var met := Bestiary.count()
	_title.text = "CREATURES   %d OF %d" % [met.x, met.y]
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
		_step(-1)
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"move_right", true):
		_step(1)
	elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"move_up", true):
		_step(-COLUMNS)
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"move_down", true):
		_step(COLUMNS)
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
	elif event.is_action_pressed(&"ui_accept"):
		close()


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## Picks the box of the creature with this number and shows what is known
## about it.
func pick(index: int) -> void:
	if _creatures.is_empty():
		return
	_picked = clampi(index, 0, _creatures.size() - 1)
	var creature := _creatures[_picked]
	var beaten := Bestiary.defeated(StringName(str(creature.get("id", ""))))
	if beaten > 0:
		_name.text = "%s   BEATEN %d" % [str(creature.get("name", "")), beaten]
		_text.text = Journal.wrap(str(creature.get("text", "")))
	else:
		_name.text = "???"
		_text.text = UNKNOWN_TEXT
	_board.queue_redraw()


## The name and text shown for the box picked (the tests read them).
func shown_text() -> String:
	return _name.text + "\n" + _text.text


func _step(step: int) -> void:
	var next := _picked + step
	if next < 0 or next >= _creatures.size():
		return
	Sound.play(&"menu_move", 0.0)
	pick(next)


func _box(index: int) -> Rect2:
	var spot := ORIGIN + Vector2(index % COLUMNS, floori(float(index) / COLUMNS)) * CELL
	return Rect2(spot, CELL - Vector2(GAP, GAP))


func _box_at(point: Vector2) -> int:
	for i: int in _creatures.size():
		if _box(i).has_point(point):
			return i
	return -1


func _draw_board() -> void:
	for i: int in _creatures.size():
		var box := _box(i)
		_board.draw_rect(box, BOX_COLOR)
		_board.draw_rect(box.grow(-0.5), PICKED_COLOR if i == _picked else EDGE_COLOR, false, 1.0)
		var picture := _pictures[i]
		if picture == null:
			continue
		# Half size is one real pixel per picture pixel (the page is drawn
		# twice as big); the biggest bosses are shown at a quarter.
		var size := picture.get_size()
		var room := box.size - Vector2(4, 4)
		var zoom := 0.5 if size.x * 0.5 <= room.x and size.y * 0.5 <= room.y else 0.25
		var shown := size * zoom
		var spot := (box.position + (box.size - shown) / 2.0).round()
		var id := StringName(str(_creatures[i].get("id", "")))
		var tint := Color.WHITE if Bestiary.defeated(id) > 0 else SHADOW_COLOR
		_board.draw_texture_rect(picture, Rect2(spot, shown), false, tint)
