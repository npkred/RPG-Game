class_name EliteGlow
extends Node2D
## Gold sparkles rising round an elite creature, from its feet to over its
## head. Enemy.make_elite() adds this to the creature. Hidden while the
## creature's picture is (a burrower under the ground).

const SPARKS := 10
## Pixels the sparkles rise above the creature's head before they fade.
const RISE := 14.0
## Times a second a sparkle goes from the feet to over the head.
const SPEED := 0.7
const COLOR := Color(1.0, 0.88, 0.4)

var _time: float = 0.0
var _enemy: Enemy = null
var _sprite: Sprite2D = null


func _ready() -> void:
	z_index = 1
	_enemy = get_parent() as Enemy
	if _enemy != null:
		_sprite = _enemy.get_node_or_null(^"Sprite") as Sprite2D


func _process(delta: float) -> void:
	_time += delta
	visible = _sprite != null and _sprite.visible
	queue_redraw()


func _draw() -> void:
	if _enemy == null:
		return
	var middle := to_local(_enemy.body_centre())
	var half := _enemy.body_size() * 0.5
	for i: int in SPARKS:
		var phase := fposmod(_time * SPEED + float(i) / SPARKS, 1.0)
		var x := middle.x + sin(float(i) * 2.4 + _time * 0.8) * half * 0.8
		var y := middle.y + half - phase * (half * 2.0 + RISE)
		var alpha := sin(phase * PI)
		var spot := Vector2(x, y).round()
		if i % 2 == 0:
			# A little four-pointed star.
			draw_rect(Rect2(spot + Vector2(-1, 0), Vector2(3, 1)), Color(COLOR, alpha))
			draw_rect(Rect2(spot + Vector2(0, -1), Vector2(1, 3)), Color(COLOR, alpha))
		else:
			draw_rect(Rect2(spot, Vector2(1, 1)), Color(COLOR, alpha))
