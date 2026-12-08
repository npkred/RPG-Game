class_name FeatBanner
extends Node2D
## The banner that comes down from the top of the screen when a feat is
## earned (src/core/feats.gd): a gold medal, FEAT DONE! and the feat's name.
## Feats earned together come one after another. The HUD adds it; laid out
## on the HUD's 320 x 180 grid, under the room name, or under the message box
## while that sits at the top.

const MEDAL: Texture2D = preload("res://assets/ui/menus/feat_medal.png")
const MEDAL_SIZE := Vector2(16, 20)
const IN_TIME := 0.3
const STAY_TIME := 2.6
const OUT_TIME := 0.3
## Where the top of the banner stops, and where while a message is at the top.
const TOP := 40.0
const TOP_UNDER_MESSAGE := 84.0
const SIZE := Vector2(150, 28)
const BOX_COLOR := Color(0.1, 0.07, 0.16, 0.94)
const EDGE_COLOR := Color(1.0, 0.82, 0.3)

var _queue: PackedStringArray = PackedStringArray()
var _time: float = -1.0
var _title: PixelText = null
var _name: PixelText = null


func _ready() -> void:
	visible = false
	position = Vector2(160, -SIZE.y)
	_title = _add_text(Vector2(10, 5), EDGE_COLOR)
	_title.text = "FEAT DONE!"
	_name = _add_text(Vector2(10, 16), Color(1.0, 0.97, 0.9))


func _process(delta: float) -> void:
	if _time < 0.0:
		return
	_time += delta
	if _time >= IN_TIME + STAY_TIME + OUT_TIME:
		_next()
		return
	var down := minf(_time / IN_TIME, 1.0)
	if _time > IN_TIME + STAY_TIME:
		down = 1.0 - (_time - IN_TIME - STAY_TIME) / OUT_TIME
	var hud := get_parent() as Hud
	var top := TOP_UNDER_MESSAGE if hud != null and hud.is_message_at_top() else TOP
	position.y = roundf(lerpf(-SIZE.y - 2.0, top, ease(down, 0.4)))


## Shows the banner for a feat, after any banner showing now.
func show_feat(feat_name: String) -> void:
	_queue.append(feat_name)
	if _time < 0.0:
		_next()


## The name of the feat on the banner now ("" while none shows).
func shown_name() -> String:
	return _name.text if visible else ""


func _next() -> void:
	if _queue.is_empty():
		_time = -1.0
		visible = false
		return
	_name.text = _queue[0]
	_queue.remove_at(0)
	_time = 0.0
	visible = true
	Sound.play(&"heart", 0.0)


func _add_text(spot: Vector2, colour: Color) -> PixelText:
	var words := PixelText.new()
	words.centered = true
	words.color = colour
	words.position = spot
	add_child(words)
	return words


func _draw() -> void:
	var box := Rect2(Vector2(-SIZE.x / 2.0, 0.0), SIZE)
	draw_rect(box, BOX_COLOR)
	draw_rect(box.grow(-0.5), EDGE_COLOR, false, 1.0)
	var spot := Vector2(box.position.x + 7.0, 4.0)
	draw_texture_rect_region(MEDAL, Rect2(spot, MEDAL_SIZE), Rect2(Vector2.ZERO, MEDAL_SIZE))
