class_name Splash
extends Node2D
## Drops of water that jump up and fall back. Made when the hero steps or
## lands in water.
##
## Make one with Splash.new(), set its position and add it to the room.

const GRAVITY := 500.0

## How many drops.
@export var drops: int = 7
## Seconds until the drops are gone.
@export var duration: float = 0.45
@export var color: Color = Color(0.65, 0.99, 0.86, 1.0)

var _age: float = 0.0
var _velocities: Array[Vector2] = []


func _ready() -> void:
	for i: int in drops:
		var side := (i - (drops - 1) / 2.0) / drops
		_velocities.append(Vector2(side * 140.0 + randf_range(-15, 15), -randf_range(110, 170)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var faded := Color(color, color.a * (1.0 - _age / duration))
	for start_velocity: Vector2 in _velocities:
		var spot := start_velocity * _age + Vector2(0.0, 0.5 * GRAVITY * _age * _age)
		draw_rect(Rect2(spot.round(), Vector2(2, 2)), faded)
