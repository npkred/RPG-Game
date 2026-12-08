class_name LevelUpBurst
extends Node2D
## The flash of light when the hero reaches a new level: a pillar of golden
## light rises round the hero, two rings spread out on the ground and sparks
## spiral up. It follows the hero (it is the hero's child) and frees itself
## after LIFETIME seconds. See HeroStats and Game._on_leveled_up().

## Seconds the whole burst lasts.
const LIFETIME := 1.3
## Width and height of the pillar of light, in pixels.
const PILLAR_WIDTH := 30.0
const PILLAR_HEIGHT := 110.0
const SPARKS := 18
const RING_COLOR := Color(1.0, 0.86, 0.35)
const LIGHT_COLOR := Color(1.0, 0.93, 0.6)
const SPARK_COLORS: Array[Color] = [
	Color(1.0, 0.95, 0.6), Color(1.0, 0.8, 0.3), Color(1.0, 1.0, 1.0)
]

var _age: float = 0.0


## Starts a burst round hero (at its feet).
static func spawn(hero: Node2D) -> LevelUpBurst:
	var burst := LevelUpBurst.new()
	hero.add_child(burst)
	return burst


func _ready() -> void:
	z_index = 6
	# Drawn bright over what is below it, like light.
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / LIFETIME
	# The pillar: grows fast, then fades. Drawn as bands, brighter in the middle.
	var strength := minf(t * 6.0, 1.0) * (1.0 - t)
	var height := PILLAR_HEIGHT * minf(t * 4.0, 1.0)
	for band: int in 5:
		var width := PILLAR_WIDTH * (1.0 - band * 0.18)
		var light := LIGHT_COLOR
		light.a = strength * 0.12
		draw_rect(Rect2(-width / 2.0, -height, width, height), light)
	# Two rings spreading on the ground, the second a little later.
	for ring: int in 2:
		var r_t := clampf(t * 1.6 - ring * 0.25, 0.0, 1.0)
		if r_t <= 0.0 or r_t >= 1.0:
			continue
		var color := RING_COLOR
		color.a = (1.0 - r_t) * 0.9
		_draw_ellipse(Vector2.ZERO, Vector2(12.0 + 46.0 * r_t, 4.0 + 14.0 * r_t), color)
	# Sparks spiralling up round the hero.
	for i: int in SPARKS:
		var start := float(i) / SPARKS
		var s_t := clampf((t - start * 0.35) / 0.65, 0.0, 1.0)
		if s_t <= 0.0 or s_t >= 1.0:
			continue
		var angle := TAU * start * 3.0 + s_t * 5.0
		var radius := 14.0 + 8.0 * sin(start * 17.0)
		var spot := Vector2(cos(angle) * radius, -8.0 - s_t * 90.0 + sin(angle) * 4.0)
		var color := SPARK_COLORS[i % SPARK_COLORS.size()]
		color.a = 1.0 - s_t
		var size := 2.0 if i % 3 == 0 else 1.0
		draw_rect(Rect2(spot.round(), Vector2(size, size)), color)


# A thin ellipse, as a ring of short lines.
func _draw_ellipse(centre: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 33:
		var angle := TAU * i / 32.0
		points.append(centre + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(points, color, 1.0)
