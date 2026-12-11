class_name RoomChecks
extends RefCounted
## Checks that a room scene is wired up correctly, without playing it: the
## room script, music, entry points clear of walls, a closed edge (solid tiles
## all round except where an exit is), exits and house doors that lead to
## rooms and entry points that exist, villagers, cracked walls, energy gates,
## pieces of heart, waystones, braziers, archery ranges and push-block puzzles
## set up, and that every id data/world/journal.json names can happen. Used
## by tests/run_tests.gd.

## The properties that name a flag the game sets once something happened.
const FLAG_PROPERTIES: Array[StringName] = [
	&"chest_id",
	&"barrier_id",
	&"gate_id",
	&"wall_id",
	&"socket_id",
	&"block_id",
	&"pickup_id",
	&"sold_id",
	&"door_id",
	&"sets_flag",
	&"item_flag",
	&"gift_id",
	&"boss_id",
	&"brazier_id",
	&"range_id",
	&"chart_flag"
]

## What is wrong, one line each. Empty when every room checked is fine.
var failures: Array[String] = []
## The id of every piece of heart in the rooms checked so far: a piece's
## Pickup Id, a shop's Sold Id, a villager's Gift Id or a buried Pickup Id.
var heart_pieces: Array[StringName] = []
## The Pickup Id of every star shard in the rooms checked so far.
var star_shards: Array[StringName] = []
## The Pickup Id of every buried thing in the rooms checked so far.
var dig_spots: Array[StringName] = []
## Every flag something in the rooms checked so far can set, visits included.
var flags: Dictionary[StringName, bool] = {}
## The Stone Id of every waystone in the rooms checked so far, and its room.
var waystones: Dictionary[StringName, String] = {}
## The Brazier Id of every brazier in the rooms checked so far.
var braziers: Dictionary[StringName, bool] = {}
## Ids that dialogue files, villagers, signs and room changes wait for, and
## who waits for them.
var awaited: Dictionary[StringName, String] = {}
## The kinds of water in the rooms checked so far (a room's Water Kind, and
## "deep" for deep water tiles), for check_fish().
var waters: Dictionary[String, bool] = {}


func check_room(path: String) -> void:
	var room := (load(path) as PackedScene).instantiate() as Room
	_check(room != null, path + ": the top node must use src/world/room.gd")
	if room == null:
		return
	_check(room.music != null, path + ": has a music track")
	_check(WorldMap.place_of(path) != "", path + ": is on the map (data/world/world_map.json)")
	var tiles := room.get_node(^"Tiles") as TileMapLayer
	var entries := room.get_node(^"Entries").get_children()
	_check(not entries.is_empty(), path + ": has no entry points")
	for marker: Node in entries:
		var spot := (marker as Node2D).position + Vector2(0, -3)
		_check(not is_solid(tiles, spot), "%s: entry %s is inside a wall" % [path, marker.name])
	for node: Node in room.get_node(^"Exits").get_children():
		var room_exit := node as RoomExit
		_check(room_exit != null, "%s: %s under Exits must use room_exit.gd" % [path, node.name])
		if room_exit != null:
			_check_exit(path, room_exit, entries)
	_check_edges(path, room, tiles)
	_note_waters(room, tiles)
	flags[WorldMap.visited_flag(path)] = true
	var actors := room.get_node(^"Actors").get_children()
	# Plain Node2D holders and archery ranges hold actors too.
	for holder: Node in actors.duplicate():
		var plain := holder.get_class() == "Node2D" and holder.get_script() == null
		if plain or holder is ArcheryRange:
			actors.append_array(holder.get_children())
	if room.clear_flag != &"":
		flags[room.clear_flag] = true
		var foes := actors.filter(func(n: Node) -> bool: return n is Enemy).size()
		_check(foes > 0, path + ": has a Clear Flag but no enemies to beat")
	for node: Node in actors:
		_note_flags(node)
		_check_actor(path, node, tiles, entries)
		_check_puzzle_piece(path, node, tiles)
		_check_quest_item(path, node, tiles)
		_check_star_shard(path, node, tiles)
		_check_dig_spot(path, node, tiles)
		_check_waystone(path, node, tiles, entries)
		_check_brazier(path, node, tiles)
		_check_range(path, node, tiles)
	_check_grapple_posts(path, actors, tiles)
	var blocks := actors.filter(func(n: Node) -> bool: return n is PushBlock).size()
	var sockets := actors.filter(func(n: Node) -> bool: return n is BlockSocket).size()
	_check(blocks >= sockets, "%s: fewer stones (%d) than sockets (%d)" % [path, blocks, sockets])
	for node: Node in room.get_children():
		if node is RoomChange:
			_check_room_change(path, node as RoomChange, tiles)
	room.free()


# Which kinds of water the room has: deep water tiles are always "deep", any
# other water tile is the room's Water Kind.
func _note_waters(room: Room, tiles: TileMapLayer) -> void:
	var tile_set := tiles.tile_set
	if not tile_set.has_custom_data_layer_by_name("water"):
		return
	var has_deep := tile_set.has_custom_data_layer_by_name("deep")
	for cell: Vector2i in tiles.get_used_cells():
		var data := tiles.get_cell_tile_data(cell)
		if has_deep and data.get_custom_data("deep") == true:
			waters["deep"] = true
		elif data.get_custom_data("water") == true:
			waters[room.water_kind] = true


## Every fish of data/items/fish.json bites in the water of some room checked
## so far (call it after check_room for every room).
func check_fish() -> void:
	for entry: Dictionary in FishingGame.load_fish():
		var bites := false
		for water: String in waters:
			bites = bites or FishingGame.bites_in(entry, water)
		_check(bites, "no room has the water the fish %s bites in" % entry.get("id", ""))


# Nothing keeps the hero inside a room but its tiles: every cell on the edge
# of the map must be solid (a wall, a cliff, deep water) or lie in an exit.
func _check_edges(path: String, room: Room, tiles: TileMapLayer) -> void:
	var used := tiles.get_used_rect()
	var zones: Array[Rect2] = []
	for node: Node in room.get_node(^"Exits").get_children():
		var shape_node := node.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
		var box := shape_node.shape as RectangleShape2D if shape_node != null else null
		if box != null:
			var middle := (node as Node2D).position
			zones.append(Rect2(middle - box.size / 2.0, box.size).grow(2.0))
	var open: Array[String] = []
	for x: int in range(used.position.x, used.end.x):
		for y: int in range(used.position.y, used.end.y):
			var edge := (
				x == used.position.x
				or y == used.position.y
				or x == used.end.x - 1
				or y == used.end.y - 1
			)
			if not edge:
				continue
			var middle := tiles.map_to_local(Vector2i(x, y))
			if (
				is_solid(tiles, middle)
				or zones.any(func(z: Rect2) -> bool: return z.has_point(middle))
			):
				continue
			open.append("(%d, %d)" % [x, y])
	_check(open.is_empty(), "%s: the edge is open at %s" % [path, ", ".join(open.slice(0, 8))])


# A room change waits for something that can happen, and swaps every tile for
# one that is just as solid, just as harmful and just as wet, so no way opens
# or closes.
func _check_room_change(path: String, change: RoomChange, tiles: TileMapLayer) -> void:
	var what := "%s: %s" % [path, change.name]
	if change.after != &"":
		awaited[change.after] = what
	var source := tiles.tile_set.get_source(0) as TileSetAtlasSource
	for old: Vector2i in change.tile_swaps:
		var new: Vector2i = change.tile_swaps[old]
		var known := source.has_tile(old) and source.has_tile(new)
		_check(known, "%s: %s and %s are tiles of the tile sheet" % [what, old, new])
		if not known:
			continue
		var before := source.get_tile_data(old, 0)
		var after := source.get_tile_data(new, 0)
		var same := (
			(before.get_collision_polygons_count(0) > 0)
			== (after.get_collision_polygons_count(0) > 0)
		)
		for layer: String in ["hazard", "water"]:
			if tiles.tile_set.has_custom_data_layer_by_name(layer):
				same = same and before.get_custom_data(layer) == after.get_custom_data(layer)
		_check(same, "%s: tile %s becomes %s, which is not just as solid" % [what, old, new])
	for removed: NodePath in change.removes:
		var room := change.get_parent()
		_check(room.get_node_or_null(removed) != null, "%s: no %s to remove" % [what, removed])


## Checks data/world/journal.json against the rooms checked: every id it
## names is an item or a flag something sets, every text fits, and it counts
## every piece of heart there is.
func check_journal() -> void:
	var known := flags.duplicate()
	# Saved by the game itself once the final boss falls.
	known[Game.WON_FLAG] = true
	# Saved by the game itself when the first piece of scrap is picked up.
	known[ScrapPickup.FOUND_FLAG] = true
	var items := (load("res://src/core/items.gd") as Script).get_script_constant_map()
	for value: Variant in items.values():
		if value is StringName:
			known[value] = true
	var places: Array[String] = []
	for place: Dictionary in WorldMap.load_data().get("places", []):
		places.append(str(place.get("id", "")))
	var data := Journal.load_data()
	var quests: Array = data.get("quests", [])
	_check(not quests.is_empty(), "journal.json: has quests")
	for quest: Dictionary in quests:
		var what := "journal.json: quest %s" % quest.get("id", "?")
		_check(str(quest.get("title", "")) != "", what + " has a title")
		_check_journal_text(what, str(quest.get("done", "")))
		var ids: Array = [quest.get("known_if", "")]
		var steps: Array = quest.get("steps", [])
		_check(not steps.is_empty(), what + " has steps")
		for step: Dictionary in steps:
			_check_journal_text(what, str(step.get("text", "")))
			var where := str(step.get("where", ""))
			_check(where == "" or places.has(where), "%s: no place %s on the map" % [what, where])
			var until: Variant = step.get("until", "")
			_check(str(until) != "" and str(until) != "[]", what + ": every step has an until")
			if until is Array:
				ids.append_array(until)
			else:
				ids.append(until)
		for id: Variant in ids:
			var flag := StringName(str(id))
			_check(flag == &"" or known.has(flag), "%s: nothing sets %s" % [what, flag])
	for id: Variant in data.get("secrets", []):
		_check(known.has(StringName(str(id))), "journal.json: no room has the secret %s" % id)
	_check_hints(data)
	for id: StringName in awaited:
		_check(known.has(id), "%s: waits for %s, which nothing sets" % [awaited[id], id])
	var listed: Array[StringName] = []
	for id: Variant in data.get("heart_pieces", []):
		listed.append(StringName(str(id)))
	var placed := heart_pieces.duplicate()
	listed.sort()
	placed.sort()
	_check(listed == placed, "journal.json: heart_pieces lists every piece of heart in the rooms")


# The seer's hints: exactly one for every secret and piece of heart, each
# short enough for one dialogue box, each leading to a place on the map (its
# where), and a gone_after that can happen.
func _check_hints(data: Dictionary) -> void:
	var places: Array[String] = []
	for place: Dictionary in WorldMap.load_data().get("places", []):
		places.append(str(place.get("id", "")))
	var wanted: Array[String] = []
	for key: String in ["secrets", "heart_pieces"]:
		for id: Variant in data.get(key, []):
			wanted.append(str(id))
	var hinted: Array[String] = []
	for hint: Variant in data.get("hints", []):
		var id := str((hint as Dictionary).get("id", "")) if hint is Dictionary else ""
		var text := str((hint as Dictionary).get("text", "")) if hint is Dictionary else ""
		hinted.append(id)
		var where := str((hint as Dictionary).get("where", "")) if hint is Dictionary else ""
		_check(
			places.has(where), "journal.json: the hint for %s leads to a place (%s)" % [id, where]
		)
		var gone := str((hint as Dictionary).get("gone_after", "")) if hint is Dictionary else ""
		if gone != "":
			awaited[StringName(gone)] = "journal.json: the hint for " + id
		var rows := Journal.wrap(text, DialogueBox.MAX_LETTERS).split("\n").size()
		var fits := text != "" and rows <= DialogueBox.MAX_LINES
		_check(fits, "journal.json: the hint for %s fits in one dialogue box" % id)
	wanted.sort()
	hinted.sort()
	_check(hinted == wanted, "journal.json: one hint for every secret and piece of heart")


# An archery range has a Range Id, a reward the game knows and targets that
# stand clear of walls.
func _check_range(path: String, node: Node, tiles: TileMapLayer) -> void:
	var archery := node as ArcheryRange
	if archery == null:
		return
	var what := "%s: archery range %s" % [path, archery.name]
	_check(archery.range_id != &"", what + " has a Range Id")
	_check(Items.icon(archery.reward_item) != null, what + " gives an item the game knows")
	_check(archery.targets().size() > 0, what + " has targets")
	for target: ArcheryTarget in archery.targets():
		var spot := target.position + Vector2(0, -3)
		_check(not is_solid(tiles, spot), "%s: target %s is inside a wall" % [what, target.name])


func _check_journal_text(what: String, text: String) -> void:
	_check(text != "", what + ": every step and done has a text")
	var lines := Journal.wrap(text).count("\n") + 1
	_check(lines <= 2, "%s: the text fits in two lines: %s" % [what, text])


# A dialogue file: stages with lines that fit, flags it sets, ids it waits for.
func _check_dialogue_file(who: String, path: String) -> void:
	var stages := Villager.load_stages(path)
	_check(not stages.is_empty(), "%s: %s has stages" % [who, path])
	for stage: Dictionary in stages:
		var lines: Variant = stage.get("lines", [])
		_check(lines is Array and not (lines as Array).is_empty(), who + ": every stage has lines")
		for id: String in Villager.stage_ids(stage):
			awaited[StringName(id)] = "%s (%s)" % [who, path.get_file()]
		var flag := str(stage.get("sets", ""))
		if flag != "":
			flags[StringName(flag)] = true
	var first: Dictionary = stages[0] if not stages.is_empty() else {}
	_check(Villager.stage_ids(first).is_empty(), who + ": the first stage is said from the start")


func _note_flags(node: Node) -> void:
	for property: StringName in FLAG_PROPERTIES:
		var value: Variant = node.get(property)
		if value is StringName and value != &"":
			flags[value] = true


# Stones and sockets stand on the tile grid, clear of walls, with ids.
func _check_puzzle_piece(path: String, node: Node, tiles: TileMapLayer) -> void:
	var block := node as PushBlock
	if block != null:
		var what := "%s: stone %s" % [path, block.name]
		_check(block.block_id != &"", what + " has a Block Id")
		_check(_on_grid(block.position - Vector2(16, 16)), what + " stands in the middle of a tile")
		_check(not is_solid(tiles, block.position), what + " is inside a wall")
	var socket := node as BlockSocket
	if socket != null:
		var what := "%s: socket %s" % [path, socket.name]
		_check(socket.socket_id != &"", what + " has a Socket Id")
		_check(_on_grid(socket.position - Vector2(16, 0)), what + " sits at the top of a tile")
		_check(not is_solid(tiles, socket.position + Vector2(0, 16)), what + " is inside a wall")


# A lost thing for a side quest has a flag to set and a message to show.
func _check_quest_item(path: String, node: Node, tiles: TileMapLayer) -> void:
	var item := node as QuestItem
	if item == null:
		return
	var what := "%s: quest item %s" % [path, item.name]
	_check(item.item_flag != &"", what + " has an Item Flag")
	_check(item.message != "", what + " has a message")
	_check(not is_solid(tiles, item.position + Vector2(0, -3)), what + " is inside a wall")


# A bed stands clear of walls, beside the bed in the tiles, and sends the
# hero to sleep until it is night, or until it is morning.
# A rowing boat goes to an entry of a room that exists, and the hero can
# stand close enough to step in.
func _check_boat(path: String, boat: RowBoat, tiles: TileMapLayer) -> void:
	var what := "%s: rowing boat %s" % [path, boat.name]
	var target := load(boat.target_room) as PackedScene if boat.target_room != "" else null
	_check(target != null, what + " rows to a room that exists")
	if target != null:
		var room := target.instantiate()
		var entry := room.get_node_or_null(NodePath("Entries/" + String(boat.target_entry)))
		_check(entry != null, what + " lands at an entry of that room")
		room.free()
	var standing := false
	for offset: Vector2 in [Vector2(-16, 0), Vector2(16, 0), Vector2(0, -16), Vector2(0, 16)]:
		var spot := boat.position + offset
		standing = standing or not (is_solid(tiles, spot) or is_hazard(tiles, spot))
	_check(standing, what + " can be reached on foot")


func _check_bed(path: String, bed: Bed, tiles: TileMapLayer) -> void:
	var what := "%s: bed %s" % [path, bed.name]
	_check(not is_solid(tiles, bed.position), what + " is inside a wall")
	var beside := false
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		beside = beside or is_solid(tiles, bed.position + side * 24.0)
	_check(beside, what + " stands beside the bed")
	var night := bed.night_hour >= DayNight.DUSK.y or bed.night_hour < DayNight.DAWN.x
	_check(night, what + ": its Night Hour is after dark")
	var morning := bed.morning_hour >= DayNight.DAWN.y and bed.morning_hour < 12.0
	_check(morning, what + ": its Morning Hour is in the morning")


# A star shard has one of the ids in StarShard.SHARDS, used once, and lies
# clear of walls. Once every one of them lies in a room, finding them all
# can happen (Vesper's gift waits for that).
func _check_star_shard(path: String, node: Node, tiles: TileMapLayer) -> void:
	var shard := node as StarShard
	if shard == null:
		return
	var what := "%s: star shard %s" % [path, shard.name]
	_check(StarShard.SHARDS.has(shard.pickup_id), what + " has a Pickup Id from SHARDS")
	_check(not star_shards.has(shard.pickup_id), what + ": its Pickup Id is used twice")
	_check(not is_solid(tiles, shard.position + Vector2(0, -3)), what + " is inside a wall")
	star_shards.append(shard.pickup_id)
	if StarShard.SHARDS.all(func(id: StringName) -> bool: return star_shards.has(id)):
		flags[StarShard.ALL_FOUND] = true


# A buried thing has one of the ids in DigSpot.SPOTS, used once, and lies in
# open ground, where the dog can walk round it.
func _check_dig_spot(path: String, node: Node, tiles: TileMapLayer) -> void:
	var spot := node as DigSpot
	if spot == null:
		return
	var what := "%s: buried thing %s" % [path, spot.name]
	_check(DigSpot.SPOTS.has(spot.pickup_id), what + " has a Pickup Id from SPOTS")
	_check(not dig_spots.has(spot.pickup_id), what + ": its Pickup Id is used twice")
	_check(spot.amount > 0 and spot.item_id != &"", what + " has something in it")
	if spot.item_id == Items.HEART_PIECE:
		_check(spot.amount == 1, what + " holds one piece of heart")
		_note_piece(what, spot.pickup_id)
	for offset: Vector2 in [Vector2.ZERO, Vector2(-16, 0), Vector2(16, 0), Vector2(0, -16)]:
		_check(not is_solid(tiles, spot.position + offset), what + " is not on open ground")
	dig_spots.append(spot.pickup_id)
	if spot.needs != &"":
		awaited[spot.needs] = what


## Checks data/world/world_map.json against the rooms checked: every place
## that names a waystone has that waystone in its room.
func check_waystones() -> void:
	for place: Dictionary in WorldMap.load_data().get("places", []):
		var stone := StringName(str(place.get("waystone", "")))
		if stone != &"":
			var where := "the map's waystone %s" % stone
			_check(
				waystones.get(stone, "") == str(place.get("room", "")), where + " is in its room"
			)


# A waystone has an id of its own, listed for its place on the map, stands
# clear of walls and has the entry point where the hero arrives.
func _check_waystone(path: String, node: Node, tiles: TileMapLayer, entries: Array[Node]) -> void:
	var stone := node as Waystone
	if stone == null:
		return
	var what := "%s: waystone %s" % [path, stone.name]
	_check(stone.stone_id != &"", what + " has a Stone Id")
	_check(not waystones.has(stone.stone_id), what + " has a Stone Id of its own")
	waystones[stone.stone_id] = path
	flags[Waystone.flag_of(stone.stone_id)] = true
	_check(not is_solid(tiles, stone.position + Vector2(0, -3)), what + " is inside a wall")
	var arrival := entries.filter(func(n: Node) -> bool: return n.name == Waystone.ENTRY)
	_check(arrival.size() == 1, what + " has an entry point named Waystone")
	if arrival.size() == 1:
		# Nothing solid (a tree, a sign ...) where the hero arrives.
		var spot := (arrival[0] as Node2D).position
		for other: Node in stone.get_parent().get_children():
			var body := other as StaticBody2D
			if (
				body != null
				and body.collision_layer != 0
				and body.position.distance_to(spot) < 24.0
			):
				failures.append("%s: %s stands where the hero arrives" % [what, body.name])
	var listed := ""
	for place: Dictionary in WorldMap.load_data().get("places", []):
		if str(place.get("room", "")) == path:
			listed = str(place.get("waystone", ""))
	_check(listed == str(stone.stone_id), what + " is the waystone of its place on the map")


static func _on_grid(point: Vector2) -> bool:
	return is_zero_approx(fposmod(point.x, 32.0)) and is_zero_approx(fposmod(point.y, 32.0))


# A mooring post stands on open ground, has open ground beside it (where the
# hero lands), and the hero can hook it from open ground around another post
# (within the grapple's reach, or the long chain's when either post has Long
# Chain on), so the hero can get there and back.
func _check_grapple_posts(path: String, actors: Array[Node], tiles: TileMapLayer) -> void:
	var posts: Array[GrapplePost] = []
	for node: Node in actors:
		if node is GrapplePost:
			posts.append(node as GrapplePost)
	for post: GrapplePost in posts:
		var what := "%s: mooring post %s" % [path, post.name]
		_check(not is_solid(tiles, post.position), what + " stands on open ground")
		var partner := false
		for other: GrapplePost in posts:
			if other == post:
				continue
			var long := post.long_chain or other.long_chain
			var reach := HeroGrapple.LONG_REACH if long else HeroGrapple.REACH
			partner = partner or _ground_within(tiles, other.position, post.position, reach)
		_check(partner, what + " can be hooked from beside another post")
		var open := false
		for i: int in 8:
			var side := Vector2.RIGHT.rotated(TAU * i / 8.0) * HeroGrapple.LAND_GAP
			open = open or not is_solid(tiles, post.position + side + Vector2(0, -5))
		_check(open, what + " has open ground beside it")


# True when open ground within two tiles of around lies within reach of target.
static func _ground_within(
	tiles: TileMapLayer, around: Vector2, target: Vector2, reach: float
) -> bool:
	for dx: int in range(-4, 5):
		for dy: int in range(-4, 5):
			var spot := around + Vector2(dx, dy) * 16.0
			if spot.distance_to(target) <= reach and not is_solid(tiles, spot + Vector2(0, -5)):
				return true
	return false


# A brazier has an id of its own and stands clear of walls.
func _check_brazier(path: String, node: Node, tiles: TileMapLayer) -> void:
	var brazier := node as Brazier
	if brazier == null:
		return
	var what := "%s: brazier %s" % [path, brazier.name]
	if not (brazier.always_lit and brazier.brazier_id == &""):
		var own := brazier.brazier_id != &"" and not braziers.has(brazier.brazier_id)
		_check(own, what + " has a Brazier Id of its own (or is Always Lit)")
		braziers[brazier.brazier_id] = true
	_check(not is_solid(tiles, brazier.position + Vector2(0, -3)), what + " stands inside a wall")


## True when the tile under point (in room pixels) has a collision shape.
static func is_solid(tiles: TileMapLayer, point: Vector2) -> bool:
	var data := tiles.get_cell_tile_data(tiles.local_to_map(point))
	return data != null and data.get_collision_polygons_count(0) > 0


## True when the tile under point (in room pixels) hurts, such as lava.
static func is_hazard(tiles: TileMapLayer, point: Vector2) -> bool:
	var data := tiles.get_cell_tile_data(tiles.local_to_map(point))
	if data == null or not tiles.tile_set.has_custom_data_layer_by_name("hazard"):
		return false
	return data.get_custom_data("hazard") == true


func _check_actor(path: String, node: Node, tiles: TileMapLayer, entries: Array[Node]) -> void:
	if node is House:
		_check_door(path, node as House)
	if node is FishingSpot:
		# Its fishing game remembers every kind of fish caught.
		for fish: Dictionary in FishingGame.load_fish():
			flags[StringName(FishingGame.CAUGHT_PREFIX + str(fish.get("id", "")))] = true
	var villager := node as Villager
	if villager is Bed:
		_check_bed(path, villager as Bed, tiles)
		villager = null
	if villager is RowBoat:
		_check_boat(path, villager as RowBoat, tiles)
		villager = null
	if villager is StorageChest:
		var what := "%s: storage chest %s" % [path, villager.name]
		_check(not is_solid(tiles, villager.position + Vector2(0, -4)), what + " is inside a wall")
		_check(not is_solid(tiles, villager.position + Vector2(0, 14)), what + " can be reached")
		villager = null
	if villager != null:
		var who := "%s: villager %s" % [path, villager.name]
		_check(villager.picture != null, who + " has a picture")
		# People and animals (not objects such as the fishing post) have faces.
		var picture_path := villager.picture.resource_path if villager.picture != null else ""
		var face := villager.portrait_texture()
		var needs_face := picture_path.contains("/npcs/")
		_check(face != null or not needs_face, who + " has a portrait (assets/ui/portraits/)")
		if face != null:
			_check(
				face.get_size() == Vector2(288, 96), who + "'s portrait has three 96 x 96 frames"
			)
		if villager.dialogue_file != "":
			_check_dialogue_file(who, villager.dialogue_file)
		elif not (villager is CardDealer and villager.sets_flag == &""):
			# Machines and tables open their game at once and say nothing.
			_check(not villager.talk.is_empty(), who + " has something to say")
		var spot := villager.position + Vector2(0, -3)
		_check(not is_solid(tiles, spot), who + " stands inside a wall")
		_check(not is_hazard(tiles, spot), who + " stands on lava")
		for id: StringName in [villager.shown_if, villager.hidden_if, villager.gift_if]:
			if id != &"":
				awaited[id] = who
		if villager.gift_item == Items.HEART_PIECE:
			_check(villager.gift_id != &"", who + " gives a piece of heart, so has a Gift Id")
			_note_piece(who + "'s piece of heart", villager.gift_id)
	var wall := node as CrackedWall
	if wall != null:
		var what := "%s: cracked wall %s" % [path, wall.name]
		_check(wall.wall_id != &"", what + " has a Wall Id")
		_check(wall.picture != null, what + " has a picture")
	var gate := node as EnergyGate
	if gate != null:
		var what := "%s: energy gate %s" % [path, gate.name]
		_check(gate.gate_id != &"", what + " has a Gate Id")
		_check(not gate.opened_by.is_empty(), what + " is opened by something")
	var sign := node as HintSign
	if sign != null and sign.later_if != &"":
		awaited[sign.later_if] = "%s: sign %s" % [path, sign.name]
	var enemy := node as Enemy
	if enemy != null:
		var spot := enemy.position + Vector2(0, -3)
		_check(not is_solid(tiles, spot), "%s: enemy %s is inside a wall" % [path, enemy.name])
	var pot := node as Pot
	if pot != null:
		var spot := pot.position + Vector2(0, -3)
		_check(not is_solid(tiles, spot), "%s: pot %s is inside a wall" % [path, pot.name])
	var piece := node as HeartPiece
	if piece != null:
		var what := "%s: heart piece %s" % [path, piece.name]
		_check(piece.pickup_id != &"", what + " has a Pickup Id")
		_check(not is_solid(tiles, piece.position + Vector2(0, -12)), what + " is inside a wall")
		_note_piece(what, piece.pickup_id)
	var ware := node as ShopItem
	if ware != null and ware.item_id == Items.HEART_PIECE:
		# A piece of heart for sale is sold only once.
		var what := "%s: piece of heart for sale %s" % [path, ware.name]
		_check(ware.sold_id != &"", what + " has a Sold Id")
		_note_piece(what, ware.sold_id)


# Notes a piece of heart (on the ground, for sale, given or dug up) by the id
# that is set once Hydra has it: no other piece may share it.
func _note_piece(what: String, id: StringName) -> void:
	_check(not id in heart_pieces, what + " has an id of its own (%s)" % id)
	heart_pieces.append(id)


func _check_exit(path: String, room_exit: RoomExit, entries: Array[Node]) -> void:
	var label := "%s: exit %s" % [path, room_exit.name]
	var target := load(room_exit.target_room) as PackedScene
	_check(target != null, label + " leads to a room that does not exist")
	if target != null:
		var target_room := target.instantiate()
		var entry_path := NodePath("Entries/" + String(room_exit.target_entry))
		_check(target_room.has_node(entry_path), label + " names a missing entry point")
		target_room.free()
	var shape_node := room_exit.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	var box: RectangleShape2D = null
	if shape_node != null:
		box = shape_node.shape as RectangleShape2D
	_check(box != null, label + " needs a CollisionShape2D with a rectangle")
	if box == null:
		return
	var zone := Rect2(room_exit.position - box.size / 2.0, box.size).grow(6.0)
	for marker: Node in entries:
		var spot := (marker as Node2D).position
		_check(not zone.has_point(spot), "%s is too close to entry %s" % [label, marker.name])


func _check_door(path: String, house: House) -> void:
	if house.interior_room == "":
		return
	var label := "%s: the door of %s" % [path, house.name]
	var target := load(house.interior_room) as PackedScene
	_check(target != null, label + " leads to a room that does not exist")
	if target == null:
		return
	var inside := target.instantiate()
	var entry_path := NodePath("Entries/" + String(house.interior_entry))
	_check(inside.has_node(entry_path), label + " names a missing entry point")
	inside.free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
