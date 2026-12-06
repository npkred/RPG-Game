class_name Ripple
extends Node2D
## A flat ring on the water that widens and fades. The hero leaves these
## while wading.
##
## Make one with Ripple.new(), set its position and add it to the room.

## Seconds until the ring is gone.
@export var duration: float = 0.6
## Half the width of the ring at the end, in pixels.
@export var end_radius: float = 14.0
@export var color: Color = Color(0.65, 0.99, 0.86, 0.9)

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / duration
	var radius := lerpf(4.0, end_radius, t)
	var faded := Color(color, color.a * (1.0 - t))
	# A circle squashed to a third of its height looks like a ring lying flat.
	var points := PackedVector2Array()
	for i: int in 25:
		var angle := TAU * i / 24.0
		points.append((Vector2(cos(angle) * radius, sin(angle) * radius * 0.33)).round())
	draw_polyline(points, faded, 1.0, false)
