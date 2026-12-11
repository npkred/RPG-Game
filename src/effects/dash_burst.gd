class_name DashBurst
extends Node2D
## Streaks of wind that shoot out behind the hero at the start of a dash and
## fade, with a puff of light at the feet.
##
## Make one with DashBurst.new(), set direction (the way the hero dashes),
## and add it to the room at the hero's feet.

const LIFETIME := 0.24
const STREAKS := 6
const COLOR := Color(0.78, 0.94, 1.0)

## The way the hero dashes.
var direction: Vector2 = Vector2.RIGHT

var _age: float = 0.0
var _streaks: Array[Vector3] = []


func _ready() -> void:
	z_index = 1
	for i: int in STREAKS:
		# Across the hero's body: (sideways, height, length).
		var height := -8.0 - 44.0 * float(i) / float(STREAKS - 1)
		_streaks.append(Vector3(randf_range(-8.0, 8.0), height, randf_range(18.0, 34.0)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var along := _age / LIFETIME
	var fade := 1.0 - along
	var back := -direction.normalized()
	var side := Vector2(-back.y, back.x)
	for i: int in _streaks.size():
		var streak := _streaks[i]
		var start := side * streak.x + Vector2(0.0, streak.y) + back * (6.0 + 30.0 * along)
		var end := start + back * streak.z * fade
		# Every other streak is thicker, so the burst reads at a glance.
		var width := 2.0 if i % 2 == 0 else 1.0
		draw_line(start.round(), end.round(), Color(COLOR, fade * 0.85), width)
	var puff := 6.0 + 14.0 * along
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, puff, 0.0, TAU, 20, Color(COLOR, fade * 0.6), 2.0)
	draw_set_transform(Vector2.ZERO)
