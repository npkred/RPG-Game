class_name ShockRing
extends Node2D
## A ring of light that spreads over the ground from the hero's feet and
## fades: a perfect dodge, the start of FURY. Flat, as the ground is seen
## from above.
##
## Make one with ShockRing.new(), set color, and add it to the room at the
## hero's feet.

const LIFETIME := 0.4
const POINTS := 28
## How much flatter than wide the ring is.
const FLAT := 0.5

var color: Color = Color(0.55, 0.95, 1.0)
## The widest the ring gets, in pixels.
var reach: float = 46.0

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var along := _age / LIFETIME
	var radius := reach * (1.0 - pow(1.0 - along, 2.0))
	var fade := 1.0 - along
	var points := PackedVector2Array()
	for i: int in POINTS + 1:
		var spot := Vector2.from_angle(TAU * i / POINTS) * radius
		points.append(Vector2(spot.x, spot.y * FLAT).round())
	draw_polyline(points, Color(color, fade * 0.35), 4.0)
	draw_polyline(points, Color(color, fade), 1.0)
