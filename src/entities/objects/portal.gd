class_name Portal
extends RoomExit
## A swirling alien portal: a room exit with a picture. Walking into it takes
## the hero to Target Room, like any exit. With Appears After set (the id of a
## boss, chest or door), it stays hidden and shut until that has happened, and
## then opens with a flash. With Gone After set, it is gone for good once
## that has happened (the lair's portal, once the mothership has fallen).
##
## With Needs Items set (the three Kingstones in the Alien Lair), an open
## portal burns red with alien light until the hero carries every one of
## them: it throws the hero back and shows Locked Message. Once they are all
## carried, its light turns gold and it lets the hero through.
##
## The swirl is drawn by this script; change its colours below.

## Colours of a portal that still burns, and of one the Needs Items made safe.
const BURN_OUTER := Color(0.85, 0.12, 0.3)
const BURN_INNER := Color(1.0, 0.5, 0.25)
const GOLD_OUTER := Color(1.0, 0.72, 0.2)
const GOLD_INNER := Color(1.0, 0.97, 0.7)
## Seconds between two throws, and between two locked messages.
const THROW_GAP := 0.5
const MESSAGE_GAP := 4.0

## Empty: always open. Otherwise the id it waits for, such as &"horned_brute".
@export var appears_after: StringName = &""
## Empty: never. Otherwise the id after which the portal is gone for good.
@export var gone_after: StringName = &""
@export var outer_color: Color = Color(0.55, 0.25, 0.85)
@export var inner_color: Color = Color(0.45, 1.0, 0.75)
## Item ids the hero must all carry to go through. Empty: anyone can.
@export var needs_items: Array[StringName] = []
## Shown when the portal throws back a hero without the Needs Items.
@export_multiline var locked_message: String = ""

var _age: float = 0.0
var _open: bool = false
var _grow: float = 0.0
var _throw_timer: float = 0.0
var _message_timer: float = 0.0


func _ready() -> void:
	super._ready()
	_open = (appears_after == &"" or GameState.has_flag(appears_after)) and not is_gone()
	_grow = 1.0 if _open else 0.0
	visible = _open
	monitoring = _open


func _process(delta: float) -> void:
	_age += delta
	_throw_timer = maxf(_throw_timer - delta, 0.0)
	_message_timer = maxf(_message_timer - delta, 0.0)
	if not _open and GameState.has_flag(appears_after) and not is_gone():
		open()
	if _open:
		_grow = minf(_grow + delta * 1.5, 1.0)
		queue_redraw()
		if monitoring and not is_safe():
			for body: Node2D in get_overlapping_bodies():
				_throw_back(body)


## Shows the portal and lets the hero through.
func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	set_deferred(&"monitoring", true)
	Sound.play(&"secret", 0.0)


## True once Gone After has happened: the portal is gone for good.
func is_gone() -> bool:
	return gone_after != &"" and GameState.has_flag(gone_after)


## True once the portal has opened (it may still burn: see is_safe()).
func is_open() -> bool:
	return _open


## True when the hero carries every item of Needs Items (or there are none).
func is_safe() -> bool:
	for item_id: StringName in needs_items:
		if not GameState.has_item(item_id):
			return false
	return true


func _on_body_entered(body: Node2D) -> void:
	if is_safe():
		super._on_body_entered(body)
	else:
		_throw_back(body)


# A hero without the Needs Items is thrown back and told why.
func _throw_back(body: Node2D) -> void:
	var hero := body as Player
	if hero == null or _throw_timer > 0.0:
		return
	_throw_timer = THROW_GAP
	hero.push_away(global_position + Vector2(0, -12))
	hero.shake_camera(3.0, 0.2)
	Sound.play(&"locked", 0.0)
	if locked_message != "" and _message_timer <= 0.0:
		_message_timer = MESSAGE_GAP
		GameState.show_message(Controls.fill_in(locked_message))


func _draw() -> void:
	var outer := outer_color
	var inner := inner_color
	if not needs_items.is_empty():
		var safe := is_safe()
		outer = GOLD_OUTER if safe else BURN_OUTER
		inner = GOLD_INNER if safe else BURN_INNER
	# A burning portal flickers and seethes.
	var flicker := 0.0 if is_safe() else 0.1 * sin(_age * 17.0)
	var size := _grow * (1.0 + 0.04 * sin(_age * 3.0) + flicker)
	var centre := Vector2(0, -26)
	# A glow on the ground, then rings that turn, from the outside in.
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 26.0 * size, Color(outer, 0.35))
	draw_set_transform(centre, 0.0, Vector2(0.62, 1.0))
	for ring: int in 5:
		var radius := (24.0 - ring * 4.5) * size
		var color := outer.lerp(inner, ring / 4.0)
		# Every other ring turns the other way.
		var turn := _age * (1.5 + ring * 0.6) * (1.0 if ring % 2 == 0 else -1.0)
		draw_arc(Vector2.ZERO, radius, turn, turn + TAU * 0.8, 24, color, 3.0)
	draw_circle(Vector2.ZERO, 4.0 * size, Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Sparks drifting up.
	for i: int in 6:
		var phase := fmod(_age * 0.8 + i / 6.0, 1.0)
		var x := sin(i * 2.4 + _age) * 14.0 * size
		var spark := Vector2(x, -6.0 - phase * 48.0 * size)
		draw_rect(Rect2(spark.round(), Vector2(2, 2)), Color(inner, 1.0 - phase))
