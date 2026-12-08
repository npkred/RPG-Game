class_name CrackedWall
extends StaticBody2D
## A cracked piece of wall. A sword or an arrow only chips it; a bomb's blast
## breaks it, opening whatever is behind it. Give each one its own wall_id so
## it stays broken.
##
## The node's position is the bottom middle of the picture. The wall is as
## big as its Picture: assets/sprites/objects/cracked_cliff.png (64 x 32, for
## the beach cliff) or cracked_rock.png (32 x 64, for cave walls).

const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")

## A name no other wall, chest or door uses, for example &"beach_grotto_wall".
@export var wall_id: StringName = &""
@export var picture: Texture2D = null:
	set(value):
		picture = value
		if is_node_ready():
			_fit_to_picture()
## The colour of the stones that fly off when it breaks.
@export var rubble_color: Color = Color(0.55, 0.47, 0.4)

var _hint_cooldown: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if wall_id != &"" and GameState.has_flag(wall_id):
		queue_free()
		return
	# The hero's dog can smell what is behind it (src/entities/npcs/dog.gd).
	add_to_group(Dog.HIDDEN_GROUP)
	_fit_to_picture()


func _process(delta: float) -> void:
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)


## Called by swords, arrows and bombs.
func take_hit(_damage: int, _from_position: Vector2, kind: StringName) -> void:
	if kind == &"bomb":
		crumble()
		return
	Sound.play(&"crystal_clink", 0.1, -6.0)
	if _hint_cooldown <= 0.0:
		_hint_cooldown = 4.0
		GameState.show_message("THIS WALL IS FULL OF CRACKS.\nA BLAST COULD BREAK IT.")


## Breaks the wall for good.
func crumble() -> void:
	if wall_id != &"":
		GameState.set_flag(wall_id)
	var size := _size()
	var parent := get_parent()
	var rubble := Debris.new()
	rubble.color = rubble_color
	rubble.pieces = 18
	rubble.spread = size / 2.0
	rubble.position = position + Vector2(0, -size.y / 2.0)
	parent.add_child.call_deferred(rubble)
	var poof := POOF_SCENE.instantiate() as Poof
	poof.end_scale = 4.0
	poof.position = position + Vector2(0, -size.y / 2.0)
	parent.add_child.call_deferred(poof)
	Sound.play(&"wall_crumble", 0.0)
	# The tune plays from the Sound autoload, so it still plays once the wall
	# is gone.
	get_tree().create_timer(0.45).timeout.connect(Sound.play.bind(&"secret", 0.0, 0.0))
	queue_free()


func _size() -> Vector2:
	return picture.get_size() if picture != null else Vector2(32, 32)


func _fit_to_picture() -> void:
	var size := _size()
	_sprite.texture = picture
	_sprite.offset = Vector2(0, -size.y / 2.0)
	# Each wall gets a shape of its own size.
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = Vector2(0, -size.y / 2.0)
