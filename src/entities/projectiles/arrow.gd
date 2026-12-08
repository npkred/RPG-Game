class_name Arrow
extends Area2D
## The hero's arrow. Flies straight, at any angle, hurts the first thing it
## hits and breaks crystal barriers that a sword cannot.
##
## Its picture, assets/sprites/weapons/arrow_turns.png (drawn by
## raw_assets/sprites/make_arrow_art.py), holds the arrow already turned 32
## ways; the arrow shows the one nearest to the way it flies, so it stays
## crisp (a pixel-art picture turned by the game looks ragged).

@export var speed: float = 380.0
@export var damage: int = 1
## Seconds before an arrow that hit nothing vanishes: long enough to cross
## the whole screen, corner to corner.
@export var lifetime: float = 2.0
## How many pixels above its flight line the arrow is drawn. In top-down rooms
## the arrow flies along the ground (where walls are) but looks as if it
## leaves the hero's chest.
@export var visual_height: float = 0.0

var direction: Vector2 = Vector2.RIGHT
var _spent: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	# The arrow itself turns (its hit box follows the flight); its picture
	# does not: the sheet already holds the arrow turned.
	rotation = direction.angle()
	_sprite.frame = posmod(roundi(rotation / TAU * _sprite.hframes), _sprite.hframes)
	_sprite.rotation = -rotation
	# Undo the arrow's own turn, so "above" always means up on the screen.
	_sprite.position = Vector2(0.0, -visual_height).rotated(-rotation)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _spent:
		return
	_spent = true
	if body.has_method(&"take_hit"):
		body.call(&"take_hit", HeroStats.strike(damage, body), global_position, &"arrow")
	else:
		Sound.play(&"arrow_hit")
	queue_free()
