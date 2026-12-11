class_name HomeDecor
extends Node2D
## The furniture of the hero's home, as Decor (src/core/decor.gd) keeps it:
## it puts every placed piece in the room (src/entities/objects/
## furniture.tscn), and says where a piece may go when the hero decorates at
## the planning desk (src/ui/home/decorate_mode.gd).
##
## Put it in the cottage at (0, 0), between Tiles and Actors: rugs become its
## own children, so they lie under everything; the other pieces stand among
## the Actors.
##
## Where a piece may go: floor pieces and rugs on the floor cells of Area
## that have no wall or other solid tile; wall pieces on the row just above
## Area, on the plain wall (Wall Tile). Nothing covers another piece of its
## own kind, or a cell of Reserved. Floor pieces keep off the cells under the
## other things in the room (the chests, the trophy shelf...), off the door
## and off the hero. A solid piece may not shut off any part of the room the
## hero could reach before, nor anything there the hero could get to.

const GROUP := &"home_decor"
const FURNITURE_SCENE: PackedScene = preload("res://src/entities/objects/furniture.tscn")
const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## Why a piece cannot go somewhere.
const NOT_FLOOR := "IT GOES ON THE FLOOR."
const NOT_WALL := "IT HANGS ON THE WALL."
const IN_THE_WAY := "SOMETHING IS IN THE WAY."
const DOOR := "KEEP THE DOOR CLEAR."
const HERO := "HYDRA IS STANDING THERE."
const BLOCKS := "THAT WOULD BLOCK THE WAY."

## The floor cells where furniture may stand.
@export var area: Rect2i = Rect2i(1, 2, 16, 8)
## The tile of the plain wall (its place on the tile picture): wall pieces
## hang only on it.
@export var wall_tile: Vector2i = Vector2i(4, 0)
## Cells where nothing may go (behind something tall, like the trophy shelf).
@export var reserved: Array[Vector2i] = []

# The node of each piece of Decor.placed, in the same order.
var _nodes: Array[Furniture] = []
# Cells under the things of the room that are not furniture.
var _fixed: Dictionary[Vector2i, bool] = {}
# For each of those things: the cells next to it, from which the hero uses it.
var _reach: Array[Array] = []
# The cells the hero comes in by.
var _door: Dictionary[Vector2i, bool] = {}
var _learned: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	rebuild.call_deferred()


## Puts every piece of Decor.placed in the room again.
func rebuild() -> void:
	for node: Furniture in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	for spot: Dictionary in Decor.placed:
		_nodes.append(_spawn(spot["id"], spot["cell"]))


## The node of each placed piece, in the order of Decor.placed.
func pieces() -> Array[Furniture]:
	return _nodes


## The cell of the room at this point.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / Decor.CELL).floor())


## Where a piece whose top-left cell is cell stands (the middle of the
## bottom edge of its cells).
func spot_of(id: StringName, cell: Vector2i) -> Vector2:
	var size := Decor.size_of(id)
	return Vector2(cell) * Decor.CELL + Vector2(size.x * 0.5, size.y) * Decor.CELL


## Why the piece cannot go with its top-left cell at cell, or "" if it can.
func check(id: StringName, cell: Vector2i) -> String:
	_learn()
	var cells := Decor.cells_of(id, cell)
	var hero := _hero_cells()
	for spot: Vector2i in cells:
		var problem := _problem_at(id, spot, hero)
		if problem != "":
			return problem
	if Decor.is_solid(id) and not _keeps_ways_open(cells):
		return BLOCKS
	return ""


## Takes one of the piece from the bag and puts it with its top-left cell at
## cell, if it may go there. Returns true if it was placed.
func place(id: StringName, cell: Vector2i) -> bool:
	if check(id, cell) != "" or not Decor.place(id, cell):
		return false
	var node := _spawn(id, cell)
	_nodes.append(node)
	node.bounce()
	return true


## The id of the piece at cell that the hero would pick up there (a standing
## or hanging piece before a rug), or &"".
func piece_at(cell: Vector2i) -> StringName:
	var index := index_at(cell)
	return Decor.placed[index]["id"] if index >= 0 else &""


## Picks up the piece at cell (see piece_at()) and puts it back in the bag.
## Returns its id, or &"" if nothing is there.
func pick_up(cell: Vector2i) -> StringName:
	var index := index_at(cell)
	if index < 0:
		return &""
	var node := _nodes[index]
	_nodes.remove_at(index)
	if is_instance_valid(node):
		node.queue_free()
	return Decor.take_back(index)


## The number in Decor.placed of the piece the hero would pick up at cell (a
## standing or hanging piece before a rug), or -1.
func index_at(cell: Vector2i) -> int:
	var standing: Array[StringName] = [Decor.FLOOR, Decor.WALL]
	var index := Decor.index_at(cell, standing)
	if index < 0:
		var rugs: Array[StringName] = [Decor.RUG]
		index = Decor.index_at(cell, rugs)
	return index


# Why the piece cannot cover this cell, or "".
func _problem_at(id: StringName, spot: Vector2i, hero: Array[Vector2i]) -> String:
	var kind := Decor.kind_of(id)
	var same: Array[StringName] = [kind]
	var problem := ""
	if kind == Decor.WALL and not _is_wall(spot):
		problem = NOT_WALL
	elif kind != Decor.WALL and not _is_floor(spot):
		problem = NOT_FLOOR
	elif reserved.has(spot) or Decor.index_at(spot, same) >= 0:
		problem = IN_THE_WAY
	elif kind == Decor.FLOOR and _fixed.has(spot):
		problem = IN_THE_WAY
	elif kind == Decor.FLOOR and _door.has(spot):
		problem = DOOR
	elif Decor.is_solid(id) and hero.has(spot):
		problem = HERO
	return problem


func _spawn(id: StringName, cell: Vector2i) -> Furniture:
	var node := FURNITURE_SCENE.instantiate() as Furniture
	node.piece_id = id
	node.position = spot_of(id, cell)
	var actors := get_parent().get_node_or_null(^"Actors")
	if Decor.kind_of(id) == Decor.RUG or actors == null:
		add_child(node)
	else:
		actors.add_child(node)
	return node


func _tiles() -> TileMapLayer:
	return get_parent().get_node_or_null(^"Tiles") as TileMapLayer


func _is_floor(cell: Vector2i) -> bool:
	if not area.has_point(cell):
		return false
	var data := _tiles().get_cell_tile_data(cell)
	return data != null and data.get_collision_polygons_count(0) == 0


func _is_wall(cell: Vector2i) -> bool:
	return (
		cell.y == area.position.y - 1
		and cell.x >= area.position.x
		and cell.x < area.end.x
		and _tiles().get_cell_atlas_coords(cell) == wall_tile
	)


# Learns, once, where the other things of the room and the door are.
func _learn() -> void:
	if _learned:
		return
	_learned = true
	for marker: Node in get_parent().get_node(^"Entries").get_children():
		_door[cell_at((marker as Node2D).global_position)] = true
	var actors := get_parent().get_node_or_null(^"Actors")
	if actors == null:
		return
	for thing: Node in actors.get_children():
		if not thing is StaticBody2D or thing is Furniture:
			continue
		var cells: Dictionary[Vector2i, bool] = {cell_at((thing as Node2D).global_position): true}
		for shape: Node in thing.get_children():
			if shape is CollisionShape2D and not (shape as CollisionShape2D).disabled:
				for cell: Vector2i in _cells_under(shape as CollisionShape2D):
					cells[cell] = true
					_fixed[cell] = true
		var reach: Array[Vector2i] = []
		for cell: Vector2i in cells:
			reach.append(cell)
			for step: Vector2i in NEIGHBOURS:
				reach.append(cell + step)
		_reach.append(reach)


func _cells_under(shape: CollisionShape2D) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if shape.shape == null:
		return cells
	var box := shape.global_transform * shape.shape.get_rect()
	box = box.grow(-3.0)
	var first := cell_at(box.position)
	var last := cell_at(box.end - Vector2(0.01, 0.01))
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			cells.append(Vector2i(x, y))
	return cells


func _hero_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero == null:
		return cells
	var feet := Rect2(hero.global_position - Vector2(12, 8), Vector2(24, 12))
	for corner: Vector2 in [feet.position, feet.end, Vector2(feet.end.x, feet.position.y)]:
		if not cells.has(cell_at(corner)):
			cells.append(cell_at(corner))
	if not cells.has(cell_at(Vector2(feet.position.x, feet.end.y))):
		cells.append(cell_at(Vector2(feet.position.x, feet.end.y)))
	return cells


# True if blocking these cells too leaves every cell, and every thing of the
# room, the hero can reach now still in reach.
func _keeps_ways_open(cells: Array[Vector2i]) -> bool:
	var before := _reachable([])
	var after := _reachable(cells)
	for cell: Vector2i in before:
		if not cells.has(cell) and not after.has(cell):
			return false
	for reach: Array in _reach:
		var could := false
		var can := false
		for cell: Vector2i in reach:
			could = could or before.has(cell)
			can = can or after.has(cell)
		if could and not can:
			return false
	return true


# The cells the hero can walk to from the door, with these cells blocked too.
func _reachable(blocked: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var seen: Dictionary[Vector2i, bool] = {}
	var todo: Array[Vector2i] = []
	for cell: Vector2i in _door:
		todo.append(cell)
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		if seen.has(cell) or not _is_walkable(cell, blocked):
			continue
		seen[cell] = true
		for step: Vector2i in NEIGHBOURS:
			todo.append(cell + step)
	return seen


func _is_walkable(cell: Vector2i, blocked: Array[Vector2i]) -> bool:
	if not _is_floor(cell) or _fixed.has(cell) or blocked.has(cell):
		return false
	var standing: Array[StringName] = [Decor.FLOOR]
	var index := Decor.index_at(cell, standing)
	return index < 0 or not Decor.is_solid(Decor.placed[index]["id"])
