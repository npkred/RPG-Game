class_name FallingWreck
extends Node2D
## A piece of the falling mothership's ceiling, dropped by
## src/main/ship_escape.gd during the escape. Its shadow grows on the floor
## for Warn Time while a red ring blinks round it; then the piece crashes
## down there: it hurts the hero within Radius, throws shards and is gone.

const HULL := Color(0.5, 0.54, 0.66)
const HULL_DARK := Color(0.25, 0.27, 0.36)
const HULL_LIGHT := Color(0.74, 0.78, 0.9)
const SHADOW := Color(0.0, 0.0, 0.0, 0.4)
const WARNING := Color(1.0, 0.3, 0.2)
## How high above the floor the piece shows up as it falls (pixels).
const FALL_HEIGHT := 150.0
## Part of Warn Time before the piece itself shows up.
const SHOW_FROM := 0.45

@export var warn_time: float = 0.9
@export var radius: float = 16.0
@export var damage: int = 1

var _time: float = 0.0
var _landed: bool = false
var _spin: float = 0.0


func _ready() -> void:
	# Over the hero and the other actors, like something falling from above.
	z_index = 2
	_spin = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	if _landed:
		queue_free()
		return
	if _time >= warn_time:
		_land()
	queue_redraw()


## True once the piece has crashed down.
func has_landed() -> bool:
	return _landed


func _land() -> void:
	_landed = true
	Sound.play(&"wall_crumble", 0.2, -6.0)
	var shards := Debris.new()
	shards.color = HULL
	shards.pieces = 8
	shards.speed = 110.0
	shards.lifetime = 0.5
	shards.spread = Vector2(radius * 0.6, radius * 0.3)
	shards.position = position
	get_parent().add_child(shards)
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	if hero == null:
		return
	hero.shake_camera(2.0, 0.15)
	if hero.global_position.distance_to(global_position) <= radius:
		hero.take_damage(damage, global_position + Vector2(0, -1))


func _draw() -> void:
	var t := clampf(_time / warn_time, 0.0, 1.0)
	# The shadow, flat on the floor, grows as the piece comes down.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * t), SHADOW)
	if fmod(_time, 0.2) < 0.12:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 16, Color(WARNING, 0.7), 2.0)
	draw_set_transform(Vector2.ZERO)
	if t < SHOW_FROM:
		return
	var fall := (t - SHOW_FROM) / (1.0 - SHOW_FROM)
	var at := Vector2(0.0, -FALL_HEIGHT * (1.0 - fall * fall)).round()
	var turn := _spin + fall * 3.0
	var corners := PackedVector2Array()
	for i: int in 5:
		var size := 9.0 if i % 2 == 0 else 6.0
		corners.append(at + Vector2.from_angle(turn + i * TAU / 5.0) * size)
	draw_colored_polygon(corners, HULL)
	corners.append(corners[0])
	draw_polyline(corners, HULL_DARK, 1.0)
	draw_line(corners[0], corners[1], HULL_LIGHT, 1.0)
