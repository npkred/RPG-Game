class_name Explosion
extends Sprite2D
## A bomb's blast: plays the pictures of assets/sprites/effects/explosion.png
## once, throws out a few sparks and removes itself.

## Seconds each picture is shown.
@export var frame_time: float = 0.065

var _time: float = 0.0


func _ready() -> void:
	frame = 0
	for i: int in 8:
		var debris := Debris.new()
		debris.color = Color(1.0, 0.8, 0.35) if i % 2 == 0 else Color(0.45, 0.4, 0.45)
		debris.pieces = 3
		debris.position = Vector2(0, 8)
		add_child(debris)


func _process(delta: float) -> void:
	_time += delta
	var index := int(_time / frame_time)
	if index >= hframes:
		# self_modulate: the sparks (children) stay visible.
		self_modulate.a = 0.0
		if get_child_count() == 0:
			queue_free()
		return
	frame = index
