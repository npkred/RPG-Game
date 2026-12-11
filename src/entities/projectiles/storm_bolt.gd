class_name StormBolt
extends Node2D
## A bolt of lightning that Thalassor calls down at the Eye of the Storm
## (src/entities/bosses/thalassor.gd). First a bright ring on the ground
## shows where it will fall, shrinking for WARN_TIME seconds: step out of it.
## Then the bolt strikes: a jagged flash from the sky, a crack of thunder, and
## for a moment the spot hurts. Made in code (StormBolt.new()); its position
## is the spot on the ground.

const WARN_TIME := 0.9
const STRIKE_TIME := 0.15
const FADE_TIME := 0.3
## How far round the spot the bolt hurts (pixels).
const RADIUS := 22.0
const RING_COLOR := Color(0.85, 0.97, 1.0)
const SHADE_COLOR := Color(0.1, 0.1, 0.25, 0.45)
const BOLT_COLOR := Color(0.95, 0.97, 1.0)
const GLOW_COLOR := Color(0.6, 0.8, 1.0)
## How high above the spot the bolt starts (pixels).
const BOLT_HEIGHT := 260.0

## Hearts the bolt costs the hero.
var damage: int = 2

var _age: float = 0.0
var _struck: bool = false
var _area: HarmfulArea = null
var _shape: CollisionShape2D = null
var _zigzag: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	z_index = 1
	_area = HarmfulArea.new()
	_area.collision_layer = 16
	_area.collision_mask = 0
	_area.monitoring = false
	_area.damage = damage
	_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	_shape.shape = circle
	_shape.disabled = true
	_area.add_child(_shape)
	add_child(_area)


## True once the bolt has struck (the tests read it).
func has_struck() -> bool:
	return _struck


func _physics_process(delta: float) -> void:
	_age += delta
	if not _struck and _age >= WARN_TIME:
		_strike()
	elif _struck and _age >= WARN_TIME + STRIKE_TIME:
		_shape.set_deferred(&"disabled", true)
	if _age >= WARN_TIME + STRIKE_TIME + FADE_TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if not _struck:
		# The warning: a ring on the ground closing in on the spot, and a
		# glow under it that grows brighter.
		var done := clampf(_age / WARN_TIME, 0.0, 1.0)
		var pulse := 0.6 + 0.4 * sin(_age * 30.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, RADIUS, Color(RING_COLOR, 0.2 + 0.35 * done))
		var closing := RADIUS * (1.8 - 0.8 * done)
		# A dark line under each ring, so that it shows on pale sand too.
		draw_arc(Vector2.ZERO, closing, 0.0, TAU, 24, SHADE_COLOR, 4.0)
		draw_arc(Vector2.ZERO, closing, 0.0, TAU, 24, Color(RING_COLOR, pulse), 2.0)
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, SHADE_COLOR, 3.0)
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, Color(RING_COLOR, 0.7), 1.0)
		draw_set_transform(Vector2.ZERO)
		return
	var fade := 1.0 - clampf((_age - WARN_TIME) / (STRIKE_TIME + FADE_TIME), 0.0, 1.0)
	draw_polyline(_zigzag, Color(GLOW_COLOR, 0.5 * fade), 7.0)
	draw_polyline(_zigzag, Color(BOLT_COLOR, fade), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, RADIUS * (1.0 + (1.0 - fade)), Color(GLOW_COLOR, 0.45 * fade))
	draw_set_transform(Vector2.ZERO)


func _strike() -> void:
	_struck = true
	_shape.set_deferred(&"disabled", false)
	# A jagged line from high above down to the spot.
	_zigzag.clear()
	var steps := 9
	for i: int in steps + 1:
		var along := float(i) / float(steps)
		var swing := 0.0 if i == 0 or i == steps else randf_range(-14.0, 14.0)
		_zigzag.append(Vector2(swing, -BOLT_HEIGHT * (1.0 - along)))
	Sound.play(&"thunder", 0.1, -4.0)
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	if hero != null:
		hero.shake_camera(3.0, 0.2)
	var sparks := Debris.new()
	sparks.color = BOLT_COLOR
	sparks.pieces = 10
	sparks.speed = 120.0
	sparks.lifetime = 0.35
	sparks.spread = Vector2(6, 3)
	sparks.position = position
	get_parent().add_child(sparks)
