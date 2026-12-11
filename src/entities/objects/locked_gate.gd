class_name LockedGate
extends StaticBody2D
## An iron gate with a padlock across a doorway (in Blackgale Fort). Walking
## into it with a key opens it for good: the key is used up, the gate rises
## out of the way and GameState remembers it by its Gate Id. Without a key it
## stays shut and says so. A gate with an Opened By takes no common key: it
## opens only once that has happened (an item id or a flag, such as
## captains_key, which Bosun Wren hands over).
##
## The node's position is the bottom middle of the picture, and the gate is
## as big as its Picture: assets/sprites/objects/fort_gate.png (64 x 32)
## fills a gap two tiles wide in a fort wall.

## A name no other gate, chest, door or wall uses, for example &"fort_keep_gate".
@export var gate_id: StringName = &""
@export var picture: Texture2D = null:
	set(value):
		picture = value
		if is_node_ready():
			_fit_to_picture()
## Shown when the hero walks into it without a key.
@export_multiline var locked_message: String = "A LOCKED IRON GATE.\nIT NEEDS A KEY."
## An item id or a flag. Set: only this opens the gate, not a common key.
@export var opened_by: StringName = &""
## Shown when Opened By opens it.
@export var open_message: String = "THE KEY OPENS THE GATE!"

var _opening: bool = false
var _talk_cooldown: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _touch: Area2D = $Touch
@onready var _touch_shape: CollisionShape2D = $Touch/CollisionShape2D


func _ready() -> void:
	if gate_id != &"" and GameState.has_flag(gate_id):
		queue_free()
		return
	_fit_to_picture()
	_touch.body_entered.connect(_on_touch_body_entered)


func _process(delta: float) -> void:
	_talk_cooldown = maxf(_talk_cooldown - delta, 0.0)


## True while it still bars the way (the tests read it).
func is_shut() -> bool:
	return not _opening


## Opens the gate for good (a key does it; the tests call it).
func open() -> void:
	if _opening:
		return
	_opening = true
	if gate_id != &"":
		GameState.set_flag(gate_id)
	Sound.play(&"door_unlock", 0.0)
	_shape.set_deferred(&"disabled", true)
	var tween := create_tween()
	tween.tween_property(_sprite, ^"position:y", -_size().y * 0.8, 0.6)
	tween.parallel().tween_property(_sprite, ^"modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)


func _on_touch_body_entered(body: Node2D) -> void:
	if _opening or not body.is_in_group(&"player"):
		return
	var fits := false
	if opened_by != &"":
		fits = GameState.has_item(opened_by) or GameState.has_flag(opened_by)
	else:
		fits = GameState.use_key()
	if fits:
		GameState.show_message(open_message)
		open()
	elif _talk_cooldown <= 0.0:
		_talk_cooldown = 2.0
		Sound.play(&"locked", 0.0)
		GameState.show_message(locked_message)


func _size() -> Vector2:
	return picture.get_size() if picture != null else Vector2(64, 32)


func _fit_to_picture() -> void:
	var size := _size()
	_sprite.texture = picture
	_sprite.offset = Vector2(0, -size.y / 2.0)
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = Vector2(0, -size.y / 2.0)
	# The hero touches the gate a little before reaching it.
	var reach := RectangleShape2D.new()
	reach.size = size + Vector2(4, 16)
	_touch_shape.shape = reach
	_touch_shape.position = Vector2(0, -size.y / 2.0)
