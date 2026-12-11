class_name FoeHealthBar
extends Node2D
## A small health bar over a creature (bosses have the big bar at the bottom
## of the screen instead). Enemy gives one to every creature that is not a
## boss. It shows once the creature is hurt. The red part is the health left;
## the pale part behind it is what the last blows took, and it drains away a
## moment later, so every hit can be seen. An elite's bar has a gold edge.

## The size of the bar, in pixels, and how far above the creature's picture.
const WIDTH := 24.0
const HEIGHT := 3.0
const GAP := 4.0
## Seconds before the pale part drains, and how fast (bars per second).
const DRAIN_DELAY := 0.3
const DRAIN_SPEED := 1.5
const BACK := Color(0.07, 0.05, 0.13, 0.9)
const FILL := Color(0.9, 0.2, 0.28)
const FILL_TOP := Color(1.0, 0.55, 0.52)
const LOST := Color(1.0, 0.92, 0.72)
const EDGE := Color(0.07, 0.05, 0.13)
const ELITE_EDGE := Color(1.0, 0.82, 0.25)

var _shown: float = 1.0
var _delay: float = 0.0
var _part: float = 1.0

@onready var _foe: Enemy = get_parent() as Enemy


func _ready() -> void:
	z_index = 20
	visible = false


func _process(delta: float) -> void:
	if _foe == null or not _foe.is_alive() or _foe.max_health <= 0:
		visible = false
		return
	var part := clampf(float(_foe.health) / float(_foe.max_health), 0.0, 1.0)
	if part < _part:
		_delay = DRAIN_DELAY
	_part = part
	if _shown < _part:
		_shown = _part
	elif _shown > _part:
		_delay -= delta
		if _delay <= 0.0:
			_shown = maxf(_shown - DRAIN_SPEED * delta, _part)
	visible = _part < 1.0
	if visible:
		position = (_foe.head_top() + Vector2(0.0, -GAP)).round()
		queue_redraw()


func _draw() -> void:
	var left := Vector2(-WIDTH / 2.0, -HEIGHT)
	var edge := ELITE_EDGE if _foe.elite else EDGE
	draw_rect(Rect2(left - Vector2.ONE, Vector2(WIDTH, HEIGHT) + Vector2(2, 2)), edge)
	draw_rect(Rect2(left, Vector2(WIDTH, HEIGHT)), BACK)
	draw_rect(Rect2(left, Vector2(roundf(WIDTH * _shown), HEIGHT)), LOST)
	var fill := roundf(WIDTH * _part)
	if fill > 0.0:
		draw_rect(Rect2(left, Vector2(fill, HEIGHT)), FILL)
		draw_rect(Rect2(left, Vector2(fill, 1.0)), FILL_TOP)
