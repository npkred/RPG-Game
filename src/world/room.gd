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
## top-down rooms. Tick "Outdoors" for rooms under the open sky, where it
## rains now and then. "Music" picks the room's music track. "Clear Flag" is set
## once every enemy in the room is beaten (for quests).
## Tiles with "cuttable" on in the tile set (tall grass, bushes) can be cut
## with the sword: see cut_plants(). Tiles with a "terrain" in the tile set get
## wavy borders, wall faces and shadows drawn over them (tile_shading.gd).
## In a top-down room everything among the Actors casts a shadow on the ground
## (src/effects/sun_shadows.gd), tall things turn see-through while the hero
## is behind them (see_through.gd) and, outdoors, cloud shadows drift past
## (cloud_shadows.gd).
## A room with a living boss (an enemy in the group "bosses" with a Boss Id)
## seals every exit with an energy gate until the boss falls, so the hero
## cannot walk out of the fight. An exit that already has a gate waiting for
## the boss next to it (like the Hopper Den's) keeps just that one.

## Pixels from the top of the highest water tile down to the drawn surface.
const WATER_SURFACE_DROP := 6.0
## The tile (atlas cell) a cut plant turns into: plain grass.
const CUT_PLANT_TILE := Vector2i(0, 0)
## Chances that a cut plant leaves a heart (only while a heart is missing)
## or a coin.
const PLANT_HEART_CHANCE := 0.1
const PLANT_COIN_CHANCE := 0.08
const SEAL_SCENE: PackedScene = preload("res://src/entities/objects/energy_gate.tscn")
## An exit closer than this (pixels) to a gate that waits for the boss is
## already sealed.
const SEAL_REACH := 96.0
const SEAL_COLOR := Color(1.0, 0.35, 0.5)
const SEAL_MESSAGE := "AN ALIEN SEAL SHUTS THE WAY OUT!\nBEAT THE BOSS TO BREAK IT."

## Shown at the top of the screen when the hero enters.
@export var display_name: String = ""
## On: platformer room with gravity and jumping. Off: top-down room.
@export var side_view: bool = false
## The colour behind the tiles.
@export var background_color: Color = Color(0.09, 0.08, 0.13)
## The music played in this room (a track from assets/audio/music/). Empty:
## the music that is playing goes on.
@export var music: AudioStream = null
## Small specks floating over the room: fireflies, spores, dust, embers,
## sparks, leaves or wind (src/effects/ambience.gd). NONE: nothing.
@export var ambience: Ambience.Kind = Ambience.Kind.NONE
## On: the room is pitch dark except round the hero, lit braziers and other
## lights (src/effects/darkness.gd). The lantern lets the hero see further.
@export var dark: bool = false
## On: the room is under the open sky, so it rains here when a shower passes
## over the kingdom (src/core/weather.gd, src/effects/rain.gd).
@export var outdoors: bool = false
## How many small birds peck about on the open ground (top-down rooms only;
## src/effects/birds.gd). They fly off when the hero comes near and stay
## away in the rain. 0: none.
@export_range(0, 20) var birds: int = 0
## What bites when the hero fishes in this room's water (the "waters" of
## data/items/fish.json): fresh (ponds and rivers), sea, alien (glowing
## pools), deep or reef (the warm water round Lighthouse Isle). Tiles with
## "deep" on in the tile set (the dark water off the end of a dock) are always
## deep: see water_kind_at().
@export_enum("fresh", "sea", "alien", "deep", "reef") var water_kind: String = "fresh"
## Set once every enemy in the room has been beaten in one visit, for a quest
## (a villager's Gift If, the journal). Empty: nothing happens.
@export var clear_flag: StringName = &""
## Shown the first time the room is cleared.
@export var clear_message: String = ""

@onready var tiles: TileMapLayer = $Tiles


func _ready() -> void:
	add_to_group(&"room")
	RenderingServer.set_default_clear_color(background_color)
	# Wavy borders between grounds, wall faces and shadows over the tiles
	# (src/world/tile_shading.gd), when the tile set tells grounds apart.
	if tiles != null and TileShading.applies_to(tiles):
		var shading := TileShading.new()
		shading.name = "TileShading"
		add_child(shading)
		move_child(shading, tiles.get_index() + 1)
		shading.shade(tiles)
	var rain: Rain = null
	if outdoors:
		rain = Rain.new()
		rain.name = "Rain"
		rain.side_view = side_view
	# What stands in a top-down room casts a shadow on the ground
	# (src/effects/sun_shadows.gd).
	var actors := get_node_or_null(^"Actors")
	if actors != null and not side_view:
		var shadows := SunShadows.new()
		shadows.name = "SunShadows"
		shadows.actors = actors
		shadows.outdoors = outdoors
		shadows.rain = rain
		add_child(shadows)
		move_child(shadows, actors.get_index())
		# Tall things turn see-through while the hero is behind them
		# (src/effects/see_through.gd).
		var veil := SeeThrough.new()
		veil.name = "SeeThrough"
		veil.actors = actors
		add_child(veil)
		# Cloud shadows drift over the open ground (src/effects/cloud_shadows.gd).
		if outdoors:
			var clouds := CloudShadows.new()
			clouds.name = "CloudShadows"
			clouds.rain = rain
			add_child(clouds)
	if ambience != Ambience.Kind.NONE:
		var specks := Ambience.new()
		specks.name = "Ambience"
		specks.kind = ambience
		specks.area = get_bounds()
		add_child(specks)
	if dark:
		var shade := Darkness.new()
		shade.name = "Darkness"
		add_child(shade)
	if birds > 0 and not side_view:
		var flock := Birds.new()
		flock.name = "Birds"
		flock.count = birds
		add_child(flock)
	if rain != null:
		add_child(rain)
		# Dusk, night and dawn (src/core/day_night.gd).
		var night := Night.new()
		night.name = "Night"
		night.area = get_bounds()
		add_child(night)
	for enemy: Enemy in enemies():
		track_enemy(enemy)
	# Now and then one of the room's creatures is an elite (enemy.gd), more
	# often outdoors at night.
	var dark := outdoors and DayNight.is_night()
	Enemy.pick_elite(enemies(), Enemy.ELITE_NIGHT_CHANCE if dark else Enemy.ELITE_CHANCE)
	seal_exits_for_boss()


## The enemies in this room that are still alive.
func enemies() -> Array[Enemy]:
	var alive: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive() and is_ancestor_of(enemy):
			alive.append(enemy)
	return alive


## Counts an enemy towards the Clear Flag: the flag is set once the last one
## is beaten. Every enemy calls this when it appears, so creatures that turn
## up later (hatchlings, a queen's brood) count too.
func track_enemy(enemy: Enemy) -> void:
	if clear_flag == &"" or GameState.has_flag(clear_flag):
		return
	if not enemy.died.is_connected(_on_enemy_died):
		enemy.died.connect(_on_enemy_died)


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
	# No name (a save without one) would find "Entries" itself, at the corner.
	var marker: Node2D = null
	if entry_name != &"":
		marker = get_node_or_null(NodePath("Entries/" + String(entry_name))) as Node2D
	if marker == null:
		# An old save, or a renamed entry point: the room's first one instead.
		if entry_name != &"":
			push_warning('Room %s has no entry point named "%s".' % [name, entry_name])
		var entries := get_node_or_null(^"Entries")
		if entries == null or entries.get_child_count() == 0:
			return Vector2(160, 90)
		marker = entries.get_child(0) as Node2D
	return to_local(marker.global_position)


## The ids of the bosses in this room that are still to be beaten.
func living_bosses() -> Array[StringName]:
	var ids: Array[StringName] = []
	for node: Node in get_tree().get_nodes_in_group(&"bosses"):
		if not is_ancestor_of(node) or node.is_queued_for_deletion():
			continue
		var id: Variant = node.get(&"boss_id")
		if id is StringName and id != &"" and not GameState.has_flag(id as StringName):
			ids.append(id as StringName)
	return ids


## Seals every exit while a boss lives here (see the notes at the top). The
## room does this when it opens; a boss that wakes later (the Crypt Warden)
## calls it then. announce: off when the boss says so itself.
func seal_exits_for_boss(announce: bool = true) -> void:
	var bosses := living_bosses()
	var exits := get_node_or_null(^"Exits")
	if bosses.is_empty() or exits == null:
		return
	var gates: Array[EnergyGate] = []
	for node: Node in get_tree().get_nodes_in_group(&"energy_gates"):
		var gate := node as EnergyGate
		if gate != null and is_ancestor_of(gate) and _waits_for(gate, bosses):
			gates.append(gate)
	for node: Node in exits.get_children():
		var way_out := node as RoomExit
		var shape_node := node.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
		if way_out == null or shape_node == null or not shape_node.shape is RectangleShape2D:
			continue
		var middle := way_out.position + shape_node.position
		var sealed := false
		for gate: EnergyGate in gates:
			var gate_middle := gate.position - Vector2(0, gate.size.y / 2.0)
			sealed = sealed or gate_middle.distance_to(middle) < SEAL_REACH
		if sealed:
			continue
		var box := (shape_node.shape as RectangleShape2D).size
		var seal := SEAL_SCENE.instantiate() as EnergyGate
		seal.name = "BossSeal"
		seal.opened_by = bosses
		seal.size = box
		seal.color = SEAL_COLOR
		seal.announce = false
		seal.label = "ALIEN SEAL"
		seal.hint = SEAL_MESSAGE
		seal.position = middle + Vector2(0, box.y / 2.0)
		add_actor(seal)
		gates.append(seal)
	if announce and not gates.is_empty():
		GameState.show_message.call_deferred(SEAL_MESSAGE)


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


## What bites in the water at this point: "deep" on a deep water tile (its
## "deep" custom data on), otherwise the room's Water Kind.
func water_kind_at(world_position: Vector2) -> String:
	return "deep" if _tile_flag(_tile_data_at(world_position), "deep") else water_kind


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
## of world_position: each turns into the plain ground it grew on with a
## burst of leaves, and sometimes leaves a heart or a coin. Returns how many
## were cut.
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
			tiles.set_cell(cell, tiles.get_cell_source_id(cell), _ground_under(cell))
			_after_plant_cut(tiles.to_global(middle))
			cut += 1
	if cut > 0:
		Sound.play(&"grass_cut")
	return cut


## The plain tile of the ground a plant at cell grows on: the tile set's
## metadata ground_tiles names one for each ground; plain grass otherwise.
func _ground_under(cell: Vector2i) -> Vector2i:
	var data := tiles.get_cell_tile_data(cell)
	var grounds: Dictionary = tiles.tile_set.get_meta("ground_tiles", {})
	var ground := str(data.get_custom_data("terrain")) if data != null else ""
	if grounds.has(ground):
		return grounds[ground] as Vector2i
	return CUT_PLANT_TILE


func _waits_for(gate: EnergyGate, bosses: Array[StringName]) -> bool:
	for id: StringName in bosses:
		if gate.opened_by.has(id):
			return true
	return false


func _on_enemy_died(_enemy: Enemy) -> void:
	if GameState.has_flag(clear_flag) or not enemies().is_empty():
		return
	GameState.set_flag(clear_flag)
	Sound.play(&"secret", 0.0)
	if clear_message != "":
		GameState.show_message(clear_message)


func _after_plant_cut(spot: Vector2) -> void:
	var leaves := Debris.new()
	leaves.color = Color(0.86, 1.0, 0.5)
	leaves.pieces = 10
	leaves.speed = 110.0
	leaves.lifetime = 0.5
	leaves.position = to_local(spot)
	add_child(leaves)
	var heart_chance := PLANT_HEART_CHANCE if GameState.health < GameState.max_health else 0.0
	var actors := get_node_or_null(^"Actors")
	Loot.drop(
		actors if actors != null else self,
		to_local(spot) + Vector2(0, 8),
		heart_chance,
		PLANT_COIN_CHANCE
	)


func _tile_data_at(world_position: Vector2) -> TileData:
	var cell: Vector2i = tiles.local_to_map(tiles.to_local(world_position))
	return tiles.get_cell_tile_data(cell)


func _tile_flag(data: TileData, layer_name: String) -> bool:
	if data == null or not tiles.tile_set.has_custom_data_layer_by_name(layer_name):
		return false
	return data.get_custom_data(layer_name) == true
