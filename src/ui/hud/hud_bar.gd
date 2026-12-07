class_name HudBar
extends Node2D
## Draws the hearts (top left) and the item slots (top right). Pieces of heart
## found so far fill an empty heart after the last one, a quarter each.
## The Hud redraws it whenever hearts or items change.

const HEART_FULL: Texture2D = preload("res://assets/ui/hud/heart_full.png")
const HEART_EMPTY: Texture2D = preload("res://assets/ui/hud/heart_empty.png")
const HEART_SPACING := 8.0
const HEARTS_PER_ROW := 10
## The quarters of a heart picture that pieces of heart fill, in order: top
## left, top right, bottom right, bottom left.
const PIECE_PARTS: Array[Rect2] = [
	Rect2(0, 0, 4, 4), Rect2(4, 0, 3, 4), Rect2(4, 4, 3, 3), Rect2(0, 4, 4, 3)
]
const SLOT_SIZE := Vector2(14, 14)
## Top-left corners of the sword slot and the bow slot.
const SWORD_SLOT := Vector2(284, 3)
const BOW_SLOT := Vector2(302, 3)

# The item pictures, kept here: a picture loaded only for one draw call is
# freed before the screen is drawn, and then shows as a white box.
var _icons: Dictionary[StringName, Texture2D] = {}


func _draw() -> void:
	for i: int in GameState.max_health:
		var texture := HEART_FULL if i < GameState.health else HEART_EMPTY
		draw_texture(texture, _heart_spot(i))
	if GameState.heart_pieces > 0:
		var spot := _heart_spot(GameState.max_health)
		draw_texture(HEART_EMPTY, spot)
		for i: int in mini(GameState.heart_pieces, PIECE_PARTS.size()):
			var part := PIECE_PARTS[i]
			draw_texture_rect_region(HEART_FULL, Rect2(spot + part.position, part.size), part)
	var golden := GameState.has_item(Items.SWORD) and GameState.has_item(Items.SWORD_UPGRADE)
	_draw_slot(SWORD_SLOT, Items.SWORD_UPGRADE if golden else Items.SWORD)
	_draw_slot(BOW_SLOT, Items.BOW)


# Top-left corner of heart number i (counted from 0).
func _heart_spot(i: int) -> Vector2:
	var row := floori(i / float(HEARTS_PER_ROW))
	var column := i - row * HEARTS_PER_ROW
	return Vector2(4.0 + column * HEART_SPACING, 4.0 + row * HEART_SPACING)


func _draw_slot(corner: Vector2, item_id: StringName) -> void:
	var box := Rect2(corner, SLOT_SIZE)
	draw_rect(box, Color(0, 0, 0, 0.6))
	draw_rect(box, Color(1, 1, 1, 0.5), false, 1.0)
	if GameState.has_item(item_id):
		if not _icons.has(item_id):
			_icons[item_id] = Items.icon(item_id)
		draw_texture(_icons[item_id], corner + Vector2(2, 2))
