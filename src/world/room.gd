class_name Room
extends Node2D
## One area of the world. Every room scene uses this script on its top node.
##
## What a room scene contains (see any scene in src/world/ as an example):
## - "Tiles": a TileMapLayer with the walls, floors and hazard tiles.
## - "Entries": Marker2D nodes where the hero appears. Exits name them.
## - "Actors": enemies, chests, signs, trees... The hero is added here too.
##   It sorts by height (Y Sort), so the hero can walk behind a tree.
## Set "Side View" for platformer rooms with gravity, leave it off for
## top-down rooms.

## Shown at the top of the screen when the hero enters.
@export var display_name: String = ""
## On: platformer room with gravity and jumping. Off: top-down room.
@export var side_view: bool = false
## The colour behind the tiles.
@export var background_color: Color = Color(0.09, 0.08, 0.13)

@onready var tiles: TileMapLayer = $Tiles


func _ready() -> void:
	add_to_group(&"room")
	RenderingServer.set_default_clear_color(background_color)


## Returns the room that a node belongs to, or null.
static func find_room(node: Node) -> Room:
	var current: Node = node.get_parent()
	while current != null:
		if current is Room:
			return current as Room
		current = current.get_parent()
	return null


## Where the hero appears when arriving through the entry point with this name.
func get_entry_position(entry_name: StringName) -> Vector2:
	var marker := get_node_or_null(NodePath("Entries/" + String(entry_name))) as Node2D
	if marker == null:
		push_warning('Room %s has no entry point named "%s".' % [name, entry_name])
		return Vector2(160, 90)
	return to_local(marker.global_position)


## Puts the hero (or anything else that moves) into the room.
func add_actor(actor: Node2D) -> void:
	var actors := get_node_or_null(^"Actors")
	if actors == null:
		add_child(actor)
	else:
		actors.add_child(actor)


## The area covered by tiles, in pixels. The camera stays inside it.
func get_bounds() -> Rect2:
	var used: Rect2i = tiles.get_used_rect()
	var tile_size := Vector2(tiles.tile_set.tile_size)
	return Rect2(Vector2(used.position) * tile_size, Vector2(used.size) * tile_size)


## True when the tile at this point hurts (thorns, alien goo...).
## Tiles hurt when their "hazard" custom data is on in the tile set.
func is_hazard_at(world_position: Vector2) -> bool:
	var data := _tile_data_at(world_position)
	if data == null or not tiles.tile_set.has_custom_data_layer_by_name("hazard"):
		return false
	return data.get_custom_data("hazard") == true


## True when the tile at this point has a collision shape (walls, floors,
## platforms).
func is_solid_at(world_position: Vector2) -> bool:
	var data := _tile_data_at(world_position)
	return data != null and data.get_collision_polygons_count(0) > 0


func _tile_data_at(world_position: Vector2) -> TileData:
	var cell: Vector2i = tiles.local_to_map(tiles.to_local(world_position))
	return tiles.get_cell_tile_data(cell)
