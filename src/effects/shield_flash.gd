class_name ShieldFlash
extends Node2D
## A short bright arc in front of the hero when the shield stops a shot. Put
## it on the hero, pointing the way the hero faces; it removes itself.

const LIFETIME := 0.25
const RADIUS := 22.0
## How wide the arc is, in radians.
const WIDTH := 2.0
const COLOR := Color(0.55, 0.85, 1.0)
const EDGE_COLOR := Color(0.06, 0.1, 0.25)

var _time: float = 0.0


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	_time += delta
	if _time >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - _time / LIFETIME
	var radius := RADIUS + 6.0 * (1.0 - fade)
	var half := WIDTH / 2.0
	# A dark edge first, so the arc shows on light ground too.
	draw_arc(Vector2.ZERO, radius, -half, half, 14, Color(EDGE_COLOR, fade * 0.8), 7.0)
	draw_arc(Vector2.ZERO, radius, -half, half, 14, Color(COLOR, fade), 4.0)
	draw_arc(Vector2.ZERO, radius, -half * 0.7, half * 0.7, 10, Color(1, 1, 1, fade), 1.5)
