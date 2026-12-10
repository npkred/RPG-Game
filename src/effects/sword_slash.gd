class_name SwordSlash
extends Node2D
## The crescent of light a sword swing leaves in the air: thick in the middle,
## sharp at both ends, with a cyan glow around a bright core (the blue of the
## gem in the sword's crossguard) and a sparkle at its leading tip. It sweeps around its
## position in the direction it is turned to, then fades.
##
## Make one with SwordSlash.new(), set rotation to the swing direction and add
## it to the hero.

## Points along the crescent's edges. More = smoother curve.
const STEPS := 14

## Seconds the crescent takes to sweep, then to fade.
@export var sweep_time: float = 0.09
@export var fade_time: float = 0.12
## Distance of the crescent's outer edge from the centre, in pixels.
@export var radius: float = 32.0
## Half the opening of the crescent, in radians.
@export var half_angle: float = 1.25
## Width of the crescent in its middle, in pixels.
@export var thickness: float = 9.0
@export var glow_color: Color = Color(0.36, 0.86, 1.0, 0.5)
@export var core_color: Color = Color(0.72, 1.0, 1.0, 0.9)
@export var edge_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## On: it sweeps the other way round (the second swing of a combo).
@export var mirrored: bool = false

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= sweep_time + fade_time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	# Fast at first, slowing at the end, like a real swing.
	var swept := 1.0 - pow(1.0 - clampf(_age / sweep_time, 0.0, 1.0), 2.0)
	var fade := 1.0 - clampf((_age - sweep_time) / fade_time, 0.0, 1.0)
	var start := -half_angle
	var end := start + 2.0 * half_angle * swept
	if end - start < 0.08:
		return
	if mirrored:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, -1.0))
	_draw_crescent(start, end, radius + 2.0, thickness + 4.0, _faded(glow_color, fade))
	_draw_crescent(start, end, radius, thickness, _faded(core_color, fade))
	_draw_crescent(start, end, radius, thickness * 0.3, _faded(edge_color, fade))
	if swept < 1.0:
		_draw_sparkle(Vector2.from_angle(end) * (radius - 1.0), _faded(edge_color, fade))


# A crescent between two angles: the outer edge is a circle of radius outer,
# the inner edge comes in by up to width in the middle and meets it at the ends.
func _draw_crescent(start: float, end: float, outer: float, width: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in STEPS + 1:
		var angle := lerpf(start, end, i / float(STEPS))
		points.append(Vector2.from_angle(angle) * outer)
	for i: int in range(STEPS, -1, -1):
		var along := i / float(STEPS)
		var angle := lerpf(start, end, along)
		# Never quite zero, so the shape always has some width to draw.
		var inner := outer - maxf(0.8, width * sin(PI * along))
		points.append(Vector2.from_angle(angle) * inner)
	draw_colored_polygon(points, color)


# A small four-pointed star.
func _draw_sparkle(at: Vector2, color: Color) -> void:
	var spot := at.round()
	draw_rect(Rect2(spot + Vector2(-3, 0), Vector2(7, 1)), color)
	draw_rect(Rect2(spot + Vector2(0, -3), Vector2(1, 7)), color)
	draw_rect(Rect2(spot + Vector2(-1, -1), Vector2(3, 3)), Color(color, color.a * 0.6))


func _faded(color: Color, fade: float) -> Color:
	return Color(color, color.a * fade)
