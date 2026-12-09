class_name TileShading
extends Node2D
## Lays the edge sheet (assets/tilesets/overworld/overworld_edges.png, drawn
## by raw_assets/sprites/make_terrain_edges_art.py) over a room's tiles when
## the room loads, so the ground looks less blocky and more three-dimensional:
## - where one kind of ground meets another, the higher one runs a little way
##   onto the lower one with a wavy, rounded border (grass over a dirt path,
##   sand over the sea), with a dark line and a small shadow on its edges
##   that face down or right;
## - a wall gets a front face where open ground lies below it, a lit top and
##   left edge and a dark right edge;
## - walls, hedges and cliffs cast a shadow down and to the right;
## - plain grass, dirt, sand and alien ground get small details here and there
##   (patches, tufts, pebbles, ripples, cracks), so a wide field does not look
##   like the same square over and over.
## The room adds this by itself (room.gd) when its tile set says what each
## tile is, with two kinds of custom data in the tile set:
## - terrain: the ground the tile shows, one of HEIGHTS. A tile with a
##   different ground on some sides (the edge of a pond) has four names, for
##   its north, east, south and west sides, for example "dirt grass grass dirt".
##   Empty: the tile takes no part (floors, docks, round corners).
## - raised: "block" for a wall that gets a front face (when FACES has one for
##   it), "ledge" for a hedge or cliff whose picture already shows its front.
##   Both cast a shadow.

## The edge sheet. Its layout is described at the top of its script.
const EDGES: Texture2D = preload("res://assets/tilesets/overworld/overworld_edges.png")
const TILE := 32
## The grounds from the lowest to the highest: a higher ground runs onto a
## lower one. A ground not listed (lava) takes no part: nothing covers any of
## it, so the hero sees the whole square that hurts.
const HEIGHTS: Array[String] = [
	"deep", "water", "sand", "cliff", "dirt", "path", "blue", "pink", "grass"
]
## The grounds that have borders in the edge sheet, in the order of its rows
## (four rows each). Cliff and deep water have none.
const BORDERED: Array[String] = ["water", "sand", "dirt", "path", "blue", "pink", "grass"]
## Shapes of border per side in the sheet.
const SHAPES := 3
## North, east, south and west, and the four corners (north-east, south-east,
## south-west, north-west) with the two sides that meet at each.
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CORNERS: Array[Vector2i] = [
	Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)
]
const CORNER_SIDES: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(2, 1), Vector2i(2, 3), Vector2i(0, 3)
]
## Wall tiles (column, row in the tile sheet) with a front face in the edge
## sheet, and the face's column.
const FACES: Dictionary[Vector2i, int] = {Vector2i(3, 0): 0, Vector2i(4, 0): 1, Vector2i(8, 0): 2}
## Plain ground tiles (column, row in the tile sheet) that get small details
## here and there, and their row among the detail rows of the edge sheet.
const DETAIL_TILES: Dictionary[Vector2i, int] = {
	Vector2i(0, 0): 0, Vector2i(6, 0): 3, Vector2i(7, 0): 4, Vector2i(0, 4): 1, Vector2i(6, 6): 2
}
const DETAILS := 6
## About this many plain tiles in a hundred get a detail.
const DETAIL_CHANCE := 40
const LIT_TOP := 4
const LIT_LEFT := 5
const DARK_RIGHT := 6

var _tiles: TileMapLayer
## Each ground's tile sides, by tile (column, row in the tile sheet).
var _sides_cache: Dictionary[Vector2i, PackedStringArray] = {}
## What to draw, in order: a piece of the edge sheet and where it goes.
var _sources: Array[Rect2] = []
var _spots: PackedVector2Array = PackedVector2Array()


## True if the tiles' tile set tells grounds apart, so this has something to do.
static func applies_to(tiles: TileMapLayer) -> bool:
	return tiles.tile_set != null and tiles.tile_set.has_custom_data_layer_by_name("terrain")


## Works out what to draw over the tiles. Call again after tiles change.
func shade(tiles: TileMapLayer) -> void:
	_tiles = tiles
	position = tiles.position
	_sources.clear()
	_spots.clear()
	var cells := tiles.get_used_cells()
	var borders: Array[Array] = []
	for _i: int in BORDERED.size() * 3:
		borders.append([])
	for cell: Vector2i in cells:
		_add_detail(cell)
	for cell: Vector2i in cells:
		_add_borders(cell, borders)
	for list: Array in borders:
		for entry: Array in list:
			_add(entry[0] as Rect2, entry[1] as Vector2i)
	for cell: Vector2i in cells:
		_add_wall(cell)
	for cell: Vector2i in cells:
		_add_wall_shadow(cell)
	queue_redraw()


## How many pieces of the edge sheet are drawn (for the tests).
func piece_count() -> int:
	return _sources.size()


## The ground on each side of the tile at cell (north, east, south, west):
## empty strings where it takes no part or there is no tile.
func sides_at(cell: Vector2i) -> PackedStringArray:
	var atlas := _tiles.get_cell_atlas_coords(cell)
	if atlas == Vector2i(-1, -1):
		return PackedStringArray(["", "", "", ""])
	if not _sides_cache.has(atlas):
		_sides_cache[atlas] = _read_sides(_tiles.get_cell_tile_data(cell))
	return _sides_cache[atlas]


func _draw() -> void:
	for i: int in _sources.size():
		draw_texture_rect_region(EDGES, Rect2(_spots[i], Vector2(TILE, TILE)), _sources[i])


func _read_sides(data: TileData) -> PackedStringArray:
	var text := str(data.get_custom_data("terrain")) if data != null else ""
	var names := text.split(" ", false)
	if names.size() == 1:
		return PackedStringArray([names[0], names[0], names[0], names[0]])
	if names.size() == 4:
		return names
	return PackedStringArray(["", "", "", ""])


func _raised(cell: Vector2i) -> String:
	var data := _tiles.get_cell_tile_data(cell)
	return str(data.get_custom_data("raised")) if data != null else ""


## Raised, or no tile at all (the edge of the room counts as wall, so the
## room's outer walls get no face against the dark).
func _is_high(cell: Vector2i) -> bool:
	return _tiles.get_cell_source_id(cell) == -1 or _raised(cell) != ""


## Borders on this tile from higher grounds next to it, sorted into lists so
## that lower grounds are drawn first, and for each ground its shadows, then
## its borders, then its corners.
func _add_borders(cell: Vector2i, borders: Array[Array]) -> void:
	var own := sides_at(cell)
	var over: Array[String] = ["", "", "", ""]
	for d: int in 4:
		var next := sides_at(cell + SIDES[d])[(d + 2) % 4]
		if _runs_onto(next, own[d]):
			over[d] = next
			var row := BORDERED.find(next) * 4
			var col := d * SHAPES + _shape(cell, d)
			borders[BORDERED.find(next) * 3].append([_piece(col, row + 1), cell])
			borders[BORDERED.find(next) * 3 + 1].append([_piece(col, row), cell])
	for k: int in 4:
		var a := CORNER_SIDES[k].x
		var b := CORNER_SIDES[k].y
		var ground := ""
		var col := k
		if over[a] != "" and over[a] == over[b]:
			ground = over[a]
			col = 4 + k
		elif over[a] == "" and over[b] == "":
			var corner := _corner_ground(cell + CORNERS[k], (k + 2) % 4)
			if own[a] == own[b] and _runs_onto(corner, own[a]):
				ground = corner
		if ground != "":
			var row := BORDERED.find(ground) * 4
			borders[BORDERED.find(ground) * 3].append([_piece(col, row + 3), cell])
			borders[BORDERED.find(ground) * 3 + 2].append([_piece(col, row + 2), cell])


## True if the ground high runs onto the ground low: both take part, high
## is higher and has borders.
func _runs_onto(high: String, low: String) -> bool:
	if not BORDERED.has(high) or not HEIGHTS.has(low):
		return false
	return HEIGHTS.find(high) > HEIGHTS.find(low)


## The ground at one corner of the tile at cell (0 north-east ... 3
## north-west): empty where the two sides meeting there differ.
func _corner_ground(cell: Vector2i, corner: int) -> String:
	var sides := sides_at(cell)
	var a := sides[CORNER_SIDES[corner].x]
	return a if a == sides[CORNER_SIDES[corner].y] else ""


## Which of the border's shapes this tile side gets: mixed, so a long edge
## does not repeat.
func _shape(cell: Vector2i, side: int) -> int:
	return posmod(cell.x * 7 + cell.y * 5 + side * 3 + (cell.x * cell.y) % 5, SHAPES)


## Now and then a small detail on a plain ground tile.
func _add_detail(cell: Vector2i) -> void:
	var atlas := _tiles.get_cell_atlas_coords(cell)
	if not DETAIL_TILES.has(atlas):
		return
	var roll := posmod(cell.x * 92821 + cell.y * 68917 + cell.x * cell.y * 31, 100)
	if roll >= DETAIL_CHANCE:
		return
	var row := BORDERED.size() * 4 + 2 + DETAIL_TILES[atlas]
	_add(_piece(posmod(cell.x * 13 + cell.y * 29 + roll, DETAILS), row), cell)


func _add_wall(cell: Vector2i) -> void:
	if _raised(cell) != "block":
		return
	var walls := BORDERED.size() * 4
	var atlas := _tiles.get_cell_atlas_coords(cell)
	if FACES.has(atlas) and not _is_high(cell + Vector2i.DOWN):
		_add(_piece(FACES[atlas], walls), cell)
	if not _is_high(cell + Vector2i.UP):
		_add(_piece(LIT_TOP, walls), cell)
	if not _is_high(cell + Vector2i.LEFT):
		_add(_piece(LIT_LEFT, walls), cell)
	if not _is_high(cell + Vector2i.RIGHT):
		_add(_piece(DARK_RIGHT, walls), cell)


## The shadow walls, hedges and cliffs to the north, west and north-west
## cast on this tile.
func _add_wall_shadow(cell: Vector2i) -> void:
	if _raised(cell) != "":
		return
	var flags := 0
	if _raised(cell + Vector2i.UP) != "":
		flags += 1
	if _raised(cell + Vector2i.LEFT) != "":
		flags += 2
	if _raised(cell + Vector2i(-1, -1)) != "":
		flags += 4
	if flags > 0:
		_add(_piece(flags, BORDERED.size() * 4 + 1), cell)


func _piece(col: int, row: int) -> Rect2:
	return Rect2(col * TILE, row * TILE, TILE, TILE)


func _add(source: Rect2, cell: Vector2i) -> void:
	_sources.append(source)
	_spots.append(_tiles.map_to_local(cell) - Vector2(TILE, TILE) * 0.5)
