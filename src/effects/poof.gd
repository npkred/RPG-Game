class_name Poof
extends Sprite2D
## A small burst of light that grows, fades and removes itself.
## Used when an enemy dies or a crystal breaks.

@export var duration: float = 0.35
@export var end_scale: float = 2.5


func _ready() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, ^"scale", Vector2.ONE * end_scale, duration)
	tween.tween_property(self, ^"modulate:a", 0.0, duration)
	tween.chain().tween_callback(queue_free)
