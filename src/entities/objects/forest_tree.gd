@tool
class_name ForestTree
extends StaticBody2D
## A big tree (a jungle tree, a palm, an oak). Its trunk blocks the way; the hero walks
## behind its crown. Picture: forest_oak.png, forest_pine.png or any other
## picture of a tree, whose bottom middle stands on the tree's position.

@export var picture: Texture2D = null:
	set(value):
		picture = value
		_show_picture()


func _ready() -> void:
	_show_picture()


func _show_picture() -> void:
	var sprite := get_node_or_null(^"Sprite") as Sprite2D
	if sprite == null or picture == null:
		return
	sprite.texture = picture
	sprite.offset = Vector2(0, -picture.get_height() / 2.0)
