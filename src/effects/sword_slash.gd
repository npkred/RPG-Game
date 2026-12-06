class_name SwordSlash
extends Node2D
## The bright arc a sword swing leaves in the air. It sweeps around its
## position in the direction it is turned to, then fades.
##
## Make one with SwordSlash.new(), set rotation to the swing direction and add
## it to the hero.

## Seconds the arc takes to sweep, then to fade.
@export var sweep_time: float = 0.1
@export var fade_time: float = 0.1
## Distance of the arc from the centre, in pixels.
@export var radius: float = 30.0
## Half the opening of the arc, in radians.
@export var half_angle: float = 1.2
@export var color: Color = Color(1.0, 1.0, 0.9, 0.95)
@export var edge_color: Color = Color(0.65, 0.99, 0.86, 0.8)

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= sweep_time + fade_time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var swept := clampf(_age / sweep_time, 0.0, 1.0)
	var fade := 1.0 - clampf((_age - sweep_time) / fade_time, 0.0, 1.0)
	var end_angle := -half_angle + 2.0 * half_angle * swept
	if end_angle <= -half_angle:
		return
	draw_arc(
		Vector2.ZERO,
		radius,
		-half_angle,
		end_angle,
		16,
		Color(edge_color, edge_color.a * fade),
		5.0,
		false
	)
	draw_arc(
		Vector2.ZERO, radius, -half_angle, end_angle, 16, Color(color, color.a * fade), 2.0, false
	)
