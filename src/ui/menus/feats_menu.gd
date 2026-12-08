class_name FeatsMenu
extends CanvasLayer
## The FEATS page, opened from the pause menu: a medal for every feat
## (data/world/feats.json, src/core/feats.gd). An earned feat shows a gold
## medal; one not earned yet shows a dark one, with a bar for how far along
## it is when it counts something. Picking a medal shows the feat's name, how
## far along it is and how to earn it.
##
## The arrow keys (or a click) pick a medal; Esc, Enter or the pause button go
## back. Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

## The page was closed.
signal closed

const MEDALS: Texture2D = preload("res://assets/ui/menus/feat_medal.png")
const MEDAL_SIZE := Vector2(16, 20)
const COLUMNS := 8
## Where the first box is, and the space each box takes.
const ORIGIN := Vector2(18, 30)
const CELL := Vector2(36, 42)
## The gap between two boxes.
const GAP := 4.0
const BOX_COLOR := Color(0.14, 0.11, 0.22)
const DONE_BOX_COLOR := Color(0.24, 0.18, 0.1)
const EDGE_COLOR := Color(0.3, 0.26, 0.42)
const PICKED_COLOR := Color(1.0, 0.86, 0.45)
## The progress bar under a medal not earned yet.
const BAR_SIZE := Vector2(24, 2)
const BAR_BACK_COLOR := Color(0.06, 0.05, 0.1)
const BAR_COLOR := Color(0.55, 0.8, 1.0)

var _feats: Array[Dictionary] = []
var _picked: int = 0

@onready var _board: Node2D = $Board
@onready var _title: PixelText = $Title
@onready var _name: PixelText = $Name
@onready var _text: PixelText = $Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_feats = Feats.all()
	var done := Feats.count()
	_title.text = "FEATS   %d OF %d" % [done.x, done.y]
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


## Picks the medal of the feat with this number and shows the feat.
func pick(index: int) -> void:
	if _feats.is_empty():
		return
	_picked = clampi(index, 0, _feats.size() - 1)
	var feat := _feats[_picked]
	var status := "NOT YET"
	var now := Feats.progress(feat)
	if Feats.is_done(feat):
		status = "DONE!"
	elif now.y > 0:
		status = "%d OF %d" % [mini(now.x, now.y), now.y]
	_name.text = "%s   %s" % [str(feat.get("name", "")), status]
	_text.text = Journal.wrap(str(feat.get("text", "")))
	_board.queue_redraw()


## The name and text shown for the medal picked (the tests read them).
func shown_text() -> String:
	return _name.text + "\n" + _text.text


func _step(step: int) -> void:
	var next := _picked + step
	if next < 0 or next >= _feats.size():
		return
	Sound.play(&"menu_move", 0.0)
	pick(next)


func _box(index: int) -> Rect2:
	var spot := ORIGIN + Vector2(index % COLUMNS, floori(float(index) / COLUMNS)) * CELL
	return Rect2(spot, CELL - Vector2(GAP, GAP))


func _box_at(point: Vector2) -> int:
	for i: int in _feats.size():
		if _box(i).has_point(point):
			return i
	return -1


func _draw_board() -> void:
	for i: int in _feats.size():
		var box := _box(i)
		var done := Feats.is_done(_feats[i])
		_board.draw_rect(box, DONE_BOX_COLOR if done else BOX_COLOR)
		_board.draw_rect(box.grow(-0.5), PICKED_COLOR if i == _picked else EDGE_COLOR, false, 1.0)
		# Frame 0 of the picture is the gold medal, frame 1 the dark one.
		var frame := Rect2(Vector2(0 if done else MEDAL_SIZE.x, 0), MEDAL_SIZE)
		var spot := (box.position + Vector2((box.size.x - MEDAL_SIZE.x) / 2.0, 6)).round()
		_board.draw_texture_rect_region(MEDALS, Rect2(spot, MEDAL_SIZE), frame)
		var now := Feats.progress(_feats[i])
		if done or now.y <= 1:
			continue
		var bar := Rect2(
			(box.position + Vector2((box.size.x - BAR_SIZE.x) / 2.0, box.size.y - 7)).round(),
			BAR_SIZE
		)
		_board.draw_rect(bar, BAR_BACK_COLOR)
		var part := clampf(float(now.x) / now.y, 0.0, 1.0)
		if part > 0.0:
			_board.draw_rect(
				Rect2(bar.position, Vector2(ceilf(bar.size.x * part), bar.size.y)), BAR_COLOR
			)
