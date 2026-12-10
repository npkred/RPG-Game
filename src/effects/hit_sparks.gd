class_name HitSparks
extends Node2D
## The sparks of a sword blow that lands: short bright streaks that fly out
## from the spot, mostly the way the sword went, and a flash in the middle.
## A big one (a finisher) has more and longer streaks and a ring of light.
##
## Make one with HitSparks.new(), set direction (and big), and add it to the
## room at the spot of the hit.

const LIFETIME := 0.2
const BIG_LIFETIME := 0.3

## The way the blow went.
var direction: Vector2 = Vector2.RIGHT
var big: bool = false
var color: Color = Color(1.0, 0.97, 0.8)
## Off: no flash in the middle (the glint of a coin picked up).
var flash: bool = true

var _age: float = 0.0
var _streaks: Array[Vector3] = []


func _ready() -> void:
	z_index = 15
	var count := 11 if big else 6
	var around := direction.angle()
	for i: int in count:
		# Two in three fly the way of the blow, the others anywhere.
		var angle := around + randf_range(-0.9, 0.9)
		if i % 3 == 2:
			angle = randf() * TAU
		var reach := randf_range(14.0, 24.0) * (1.6 if big else 1.0)
		_streaks.append(Vector3(angle, reach, randf_range(0.6, 1.0)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var along := _age / _lifetime()
	var out := 1.0 - pow(1.0 - along, 3.0)
	var fade := 1.0 - along
	for streak: Vector3 in _streaks:
		var way := Vector2.from_angle(streak.x)
		var tip := way * streak.y * out
		var tail := way * streak.y * maxf(out - 0.45 * streak.z, 0.0)
		draw_line(tail.round(), tip.round(), Color(color, fade), 2.0 if big else 1.0)
		draw_rect(Rect2(tip.round() - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, fade))
	if flash and along < 0.35:
		# The flash: a four-pointed star that shrinks.
		var size := roundf((9.0 if big else 6.0) * (1.0 - along / 0.35))
		var white := Color(1.0, 1.0, 1.0, 0.9)
		draw_rect(Rect2(-size, -1.0, size * 2.0, 2.0), white)
		draw_rect(Rect2(-1.0, -size, 2.0, size * 2.0), white)
	if big:
		var radius := 6.0 + 22.0 * out
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(color, fade * 0.7), 1.0)


func _lifetime() -> float:
	return BIG_LIFETIME if big else LIFETIME
