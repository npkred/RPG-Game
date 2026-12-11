class_name AfterImage
extends Sprite2D
## A see-through copy of the hero's picture that fades away. A dash leaves a
## short trail of these.
##
## Make one with AfterImage.new(), give it a texture, offset and position, and
## add it to the room.

## Seconds until the copy is gone.
@export var duration: float = 0.2
## Its colour and how see-through it starts.
@export var tint: Color = Color(0.55, 0.8, 1.0, 0.55)


func _ready() -> void:
	modulate = tint
	var tween := create_tween()
	tween.tween_property(self, ^"modulate:a", 0.0, duration)
	tween.tween_callback(queue_free)
