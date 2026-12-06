class_name EnemyShot
extends HarmfulArea
## A glowing orb fired by enemies. Flies straight and vanishes on walls.

@export var speed: float = 130.0
## Seconds before the shot fades away on its own.
@export var lifetime: float = 3.0

var direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(_body: Node2D) -> void:
	# Only walls are on the mask of this area, so any body is a wall.
	queue_free()
