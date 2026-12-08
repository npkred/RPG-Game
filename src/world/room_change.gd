class_name RoomChange
extends Node
## Changes the room it is in once After has happened: tiles are swapped for
## others, and the room's name, background colour, ambience and music can
## change too, and things in it can be taken away. The Corrupted Fields have
## one: once the adventure is over (ship_escaped), the purple ground turns back
## to grass, the alien walls to stone and the fields get a new name. The Sunny
## Shore has one that takes away the rockfall in front of the way east.
##
## Put it straight under the room's top node (the editor: Add Child Node,
## Node, then drag this script onto it). In Tile Swaps, each key is a tile's
## place in the tile sheet (column, row, counted from 0) and its value is the
## tile that takes its place. Swap a solid tile for a solid one and a
## walkable tile for a walkable one, so that no way opens or closes; the game
## tests check that. A way that opens later is blocked by something in
## Removes instead (a boulder, for example), which this takes away.

## Nothing changes until this has happened (an item id or a saved flag).
## Empty: the room is always changed.
@export var after: StringName = &"ship_escaped"
## Old tile (column, row in the tile sheet) -> the new tile.
@export var tile_swaps: Dictionary[Vector2i, Vector2i] = {}
## The room's new name at the top of the screen. Empty: it keeps its name.
@export var new_name: String = ""
## The new colour behind the tiles. Fully see-through: it keeps its colour.
@export var new_background_color: Color = Color(0, 0, 0, 0)
## On: the specks floating over the room become New Ambience.
@export var changes_ambience: bool = false
@export var new_ambience: Ambience.Kind = Ambience.Kind.NONE
## The room's new music. Empty: it keeps its music.
@export var new_music: AudioStream = null
## Nodes of the room taken away (paths from the room's top node, for example
## Actors/Rockfall).
@export var removes: Array[NodePath] = []


func _ready() -> void:
	# This runs before the room's own start, so the room uses the new name,
	# colour, ambience and music straight away.
	var room := get_parent() as Room
	if room == null or not has_happened():
		return
	if new_name != "":
		room.display_name = new_name
	if new_background_color.a > 0.0:
		room.background_color = new_background_color
	if changes_ambience:
		room.ambience = new_ambience
	if new_music != null:
		room.music = new_music
	for path: NodePath in removes:
		var node := room.get_node_or_null(path)
		if node != null:
			node.queue_free()
	var tiles := room.get_node_or_null(^"Tiles") as TileMapLayer
	if tiles == null:
		return
	for cell: Vector2i in tiles.get_used_cells():
		var old := tiles.get_cell_atlas_coords(cell)
		if tile_swaps.has(old):
			tiles.set_cell(cell, tiles.get_cell_source_id(cell), tile_swaps[old])


## True once After has happened: the room is changed when it loads.
func has_happened() -> bool:
	return Journal.has_happened(str(after))
