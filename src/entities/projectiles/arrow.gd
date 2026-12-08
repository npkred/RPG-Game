class_name Arrow
extends Area2D
## The hero's arrow. Flies straight, hurts the first thing it hits and breaks
## crystal barriers that a sword cannot.

@export var speed: float = 380.0
@export var damage: int = 1
@export var lifetime: float = 1.2
## How many pixels above its flight line the arrow is drawn. In top-down rooms
## the arrow flies along the ground (where walls are) but looks as if it
## leaves the hero's chest.
@export var visual_height: float = 0.0
## The arrow drawn pointing up and to the right, used for the four diagonals:
## a straight picture turned by 45 degrees would look ragged.
@export var diagonal_picture: Texture2D = null

var direction: Vector2 = Vector2.RIGHT
var _spent: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	rotation = direction.angle()
	if diagonal_picture != null and roundi(rotation / (PI / 4.0)) % 2 != 0:
		# Nearest to a diagonal: the diagonal picture, turned back by an
		# eighth of a turn, so it is only ever drawn turned by quarter turns.
		_sprite.texture = diagonal_picture
		_sprite.rotation = PI / 4.0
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
