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
## top-down rooms. "Music" picks the room's music track.
## Tiles with "cuttable" on in the tile set (tall grass, bushes) can be cut
## with the sword: see cut_plants().

## Pixels from the top of the highest water tile down to the drawn surface.
const WATER_SURFACE_DROP := 6.0
## The tile (atlas cell) a cut plant turns into: plain grass.
const CUT_PLANT_TILE := Vector2i(0, 0)
## Chances that a cut plant leaves a heart (only while a heart is missing)
## or a coin.
const PLANT_HEART_CHANCE := 0.1
const PLANT_COIN_CHANCE := 0.08
const HEART_SCENE: PackedScene = preload("res://src/entities/pickups/heart_pickup.tscn")
const COIN_SCENE: PackedScene = preload("res://src/entities/pickups/coin_pickup.tscn")

## Shown at the top of the screen when the hero enters.
@export var display_name: String = ""
## On: platformer room with gravity and jumping. Off: top-down room.
@export var side_view: bool = false
## The colour behind the tiles.
@export var background_color: Color = Color(0.09, 0.08, 0.13)
## The music played in this room (a track from assets/audio/music/). Empty:
## the music that is playing goes on.
@export var music: AudioStream = null
## Small specks floating over the room: fireflies, spores, dust, embers or
## sparks (src/effects/ambience.gd). NONE: nothing.
@export var ambience: Ambience.Kind = Ambience.Kind.NONE

@onready var tiles: TileMapLayer = $Tiles


func _ready() -> void:
	add_to_group(&"room")
	RenderingServer.set_default_clear_color(background_color)
	if ambience != Ambience.Kind.NONE:
		var specks := Ambience.new()
		specks.name = "Ambience"
		specks.kind = ambience
		specks.area = get_bounds()
		add_child(specks)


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


## True when the tile at this point hurts (lava...).
## Tiles hurt when their "hazard" custom data is on in the tile set.
func is_hazard_at(world_position: Vector2) -> bool:
	return _tile_flag(_tile_data_at(world_position), "hazard")


## True when the tile at this point is water the hero wades through.
## Tiles are water when their "water" custom data is on in the tile set.
func is_water_at(world_position: Vector2) -> bool:
	return _tile_flag(_tile_data_at(world_position), "water")


## The height (y) of the water surface above this point, or INF when the
## point is not in water. Used in side-view rooms, where water fills tiles
## from below: the surface is near the top of the highest water tile.
func water_surface_y(world_position: Vector2) -> float:
	var cell: Vector2i = tiles.local_to_map(tiles.to_local(world_position))
	if not _tile_flag(tiles.get_cell_tile_data(cell), "water"):
		return INF
	while _tile_flag(tiles.get_cell_tile_data(cell + Vector2i.UP), "water"):
		cell += Vector2i.UP
	var tile_top := tiles.map_to_local(cell).y - tiles.tile_set.tile_size.y / 2.0
	return tiles.to_global(Vector2(0.0, tile_top + WATER_SURFACE_DROP)).y


## True when the tile at this point has a collision shape (walls, floors,
## platforms).
func is_solid_at(world_position: Vector2) -> bool:
	var data := _tile_data_at(world_position)
	return data != null and data.get_collision_polygons_count(0) > 0


## Cuts the plants (tiles with "cuttable" on) whose middle is within radius
## of world_position: each turns into plain grass with a burst of leaves, and
## sometimes leaves a heart or a coin. Returns how many were cut.
func cut_plants(world_position: Vector2, radius: float) -> int:
	if not tiles.tile_set.has_custom_data_layer_by_name("cuttable"):
		return 0
	var centre := tiles.to_local(world_position)
	var reach := radius + tiles.tile_set.tile_size.x * 0.25
	var first: Vector2i = tiles.local_to_map(centre - Vector2(reach, reach))
	var last: Vector2i = tiles.local_to_map(centre + Vector2(reach, reach))
	var cut := 0
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			var middle := tiles.map_to_local(cell)
			if middle.distance_to(centre) > reach:
				continue
			if not _tile_flag(tiles.get_cell_tile_data(cell), "cuttable"):
				continue
			tiles.set_cell(cell, tiles.get_cell_source_id(cell), CUT_PLANT_TILE)
			_after_plant_cut(tiles.to_global(middle))
			cut += 1
	if cut > 0:
		Sound.play(&"grass_cut")
	return cut


func _after_plant_cut(spot: Vector2) -> void:
	var leaves := Debris.new()
	leaves.color = Color(0.86, 1.0, 0.5)
	leaves.pieces = 10
	leaves.speed = 110.0
	leaves.lifetime = 0.5
	leaves.position = to_local(spot)
	add_child(leaves)
	var drop: Node2D = null
	if GameState.health < GameState.max_health and randf() < PLANT_HEART_CHANCE:
		var heart := HEART_SCENE.instantiate() as HeartPickup
		heart.lifetime = 8.0
		drop = heart
	elif randf() < PLANT_COIN_CHANCE:
		var coin := COIN_SCENE.instantiate() as CoinPickup
		coin.lifetime = 10.0
		drop = coin
	if drop != null:
		drop.position = to_local(spot) + Vector2(0, 8)
		# Deferred: plants are cut in the middle of a swing, when new
		# collision areas must not be added yet.
		add_actor.call_deferred(drop)


func _tile_data_at(world_position: Vector2) -> TileData:
	var cell: Vector2i = tiles.local_to_map(tiles.to_local(world_position))
	return tiles.get_cell_tile_data(cell)


func _tile_flag(data: TileData, layer_name: String) -> bool:
	if data == null or not tiles.tile_set.has_custom_data_layer_by_name(layer_name):
		return false
	return data.get_custom_data(layer_name) == true
