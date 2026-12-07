class_name RoomChecks
extends RefCounted
## Checks that a room scene is wired up correctly, without playing it: the
## room script, music, entry points clear of walls, exits, portals and house
## doors that lead to rooms and entry points that exist, villagers, cracked
## walls, energy gates, pieces of heart and push-block puzzles set up. Used
## by tests/run_tests.gd.

## What is wrong, one line each. Empty when every room checked is fine.
var failures: Array[String] = []
## The Pickup Id of every piece of heart in the rooms checked so far.
var heart_pieces: Array[StringName] = []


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
		if room.side_view:
			var has_floor := is_solid(tiles, spot + Vector2(0, 8))
			_check(has_floor, "%s: entry %s has no floor under it" % [path, marker.name])
	for node: Node in room.get_node(^"Exits").get_children():
		var room_exit := node as RoomExit
		_check(room_exit != null, "%s: %s under Exits must use room_exit.gd" % [path, node.name])
		if room_exit != null:
			_check_exit(path, room_exit, entries)
	var actors := room.get_node(^"Actors").get_children()
	for node: Node in actors:
		_check_actor(path, node, tiles, entries)
		_check_puzzle_piece(path, node, tiles)
		_check_quest_item(path, node, tiles)
	var blocks := actors.filter(func(n: Node) -> bool: return n is PushBlock).size()
	var sockets := actors.filter(func(n: Node) -> bool: return n is BlockSocket).size()
	_check(blocks >= sockets, "%s: fewer stones (%d) than sockets (%d)" % [path, blocks, sockets])
	room.free()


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


static func _on_grid(point: Vector2) -> bool:
	return is_zero_approx(fposmod(point.x, 32.0)) and is_zero_approx(fposmod(point.y, 32.0))


## True when the tile under point (in room pixels) has a collision shape.
static func is_solid(tiles: TileMapLayer, point: Vector2) -> bool:
	var data := tiles.get_cell_tile_data(tiles.local_to_map(point))
	return data != null and data.get_collision_polygons_count(0) > 0


func _check_actor(path: String, node: Node, tiles: TileMapLayer, entries: Array[Node]) -> void:
	if node is House:
		_check_door(path, node as House)
	if node is Portal:
		_check_exit(path, node as Portal, entries)
	var villager := node as Villager
	if villager != null:
		var who := "%s: villager %s" % [path, villager.name]
		_check(villager.picture != null, who + " has a picture")
		_check(not villager.talk.is_empty(), who + " has something to say")
		var spot := villager.position + Vector2(0, -3)
		_check(not is_solid(tiles, spot), who + " stands inside a wall")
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
	var enemy := node as Enemy
	if enemy != null:
		var spot := enemy.position + Vector2(0, -3)
		if enemy is CaveSpider:
			# A spider sits at the underside of the tile it hangs from.
			var hangs := is_solid(tiles, spot)
			_check(hangs, "%s: spider %s hangs from nothing" % [path, enemy.name])
			spot = enemy.position + Vector2(0, 3)
		_check(not is_solid(tiles, spot), "%s: enemy %s is inside a wall" % [path, enemy.name])
	var pot := node as Pot
	if pot != null:
		var spot := pot.position + Vector2(0, -3)
		_check(not is_solid(tiles, spot), "%s: pot %s is inside a wall" % [path, pot.name])
	var piece := node as HeartPiece
	if piece != null:
		var what := "%s: heart piece %s" % [path, piece.name]
		_check(piece.pickup_id != &"", what + " has a Pickup Id")
		_check(not piece.pickup_id in heart_pieces, what + " has a Pickup Id of its own")
		_check(not is_solid(tiles, piece.position + Vector2(0, -12)), what + " is inside a wall")
		heart_pieces.append(piece.pickup_id)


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
