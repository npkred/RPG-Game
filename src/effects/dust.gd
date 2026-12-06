class_name Dust
extends Node2D
## A few small puffs of dust that drift apart, shrink and disappear.
## Made by the hero when landing, dashing and running.
##
## Make one with Dust.new(), set its position and add it to the room.

## How many puffs.
@export var puffs: int = 3
## How far the puffs drift, in pixels.
@export var spread: float = 10.0
## Seconds until the dust is gone.
@export var duration: float = 0.35
@export var color: Color = Color(0.86, 0.82, 0.74, 0.85)

var _age: float = 0.0
var _directions: Array[Vector2] = []


func _ready() -> void:
	for i: int in puffs:
		# Spread the puffs over the upper half circle, a little uneven.
		var angle := PI + PI * (i + 0.5) / puffs + randf_range(-0.3, 0.3)
		_directions.append(Vector2.from_angle(angle))


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / duration
	var faded := Color(color, color.a * (1.0 - t))
	for direction: Vector2 in _directions:
		var spot := (direction * spread * t).round()
		var radius := roundf(lerpf(3.0, 1.0, t))
		draw_circle(spot, radius, faded, true, -1.0, false)
