class_name Debris
extends Node2D
## A handful of small square bits that fly out, fall and fade, then remove
## themselves. Used when a cracked wall breaks and when a bomb goes off.

## Colour of the bits.
@export var color: Color = Color(0.55, 0.47, 0.4)
@export var pieces: int = 10
## Starting speed of the bits, in pixels per second.
@export var speed: float = 150.0
@export var lifetime: float = 0.7
## Half the width and height of the area the bits start in.
@export var spread: Vector2 = Vector2(8, 8)

var _time: float = 0.0
var _points: Array[Vector2] = []
var _velocities: Array[Vector2] = []
var _sizes: Array[float] = []


func _ready() -> void:
	z_index = 4
	for i: int in pieces:
		_points.append(Vector2(randf_range(-spread.x, spread.x), randf_range(-spread.y, spread.y)))
		var angle := randf_range(-PI * 0.95, -PI * 0.05)
		_velocities.append(Vector2.from_angle(angle) * speed * randf_range(0.5, 1.2))
		_sizes.append(float(randi_range(2, 4)))


func _process(delta: float) -> void:
	_time += delta
	if _time >= lifetime:
		queue_free()
		return
	for i: int in _points.size():
		_velocities[i].y += 520.0 * delta
		_points[i] += _velocities[i] * delta
	queue_redraw()


func _draw() -> void:
	var fade := clampf(1.0 - _time / lifetime, 0.0, 1.0)
	var tint := Color(color, fade)
	for i: int in _points.size():
		var size := _sizes[i]
		draw_rect(Rect2(_points[i].round() - Vector2(size, size) / 2.0, Vector2(size, size)), tint)
