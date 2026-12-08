class_name FloatText
extends PixelText
## A short word that rises and fades over the world: "+10 XP" over a beaten
## creature, "CRIT!" on a critical hit, "BLOCK!" and "LEVEL UP!" over the
## hero. Frees itself when it is gone.

## Seconds it takes to rise and fade.
const LIFETIME := 0.9
## How far it rises, in pixels.
const RISE := 18.0


func _ready() -> void:
	centered = true
	z_index = 20
	var tween := create_tween()
	tween.tween_property(self, ^"position:y", position.y - RISE, LIFETIME).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, ^"modulate:a", 0.0, LIFETIME * 0.5).set_delay(
		LIFETIME * 0.5
	)
	tween.tween_callback(queue_free)


## Shows text at spot (in the room), in the room of node. big: the big
## title letters.
static func spawn(node: Node, spot: Vector2, text: String, color: Color, big: bool = false) -> void:
	var room := Room.find_room(node)
	if room == null:
		return
	var word := FloatText.new()
	word.text = text
	word.color = color
	word.big = big
	room.add_child(word)
	word.global_position = spot.round()
