class_name Arrow
extends Area2D
## The hero's arrow. Flies straight, hurts the first thing it hits and breaks
## crystal barriers that a sword cannot.

@export var speed: float = 220.0
@export var damage: int = 1
@export var lifetime: float = 1.2

var direction: Vector2 = Vector2.RIGHT
var _spent: bool = false


func _ready() -> void:
	rotation = direction.angle()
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
		body.call(&"take_hit", damage, global_position, &"arrow")
	queue_free()
