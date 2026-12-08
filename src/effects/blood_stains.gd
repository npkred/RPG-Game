class_name BloodStains
extends Node2D
## Blood left in a room for as long as the hero stays there: drops smeared
## the way they flew, drips running down walls (side-view rooms), pools that
## spread out under beaten creatures, bits of flesh and the torn pieces of the
## creatures themselves. One node per room keeps every
## stain and draws them all; Gore adds it the first time blood lands. It sits
## just over the tiles, under everything in Actors, so creatures walk over
## the blood.

## Stains kept at most in one room; the oldest are wiped first (pools last).
const MAX_STAINS := 1200
## Seconds a pool of blood takes to spread to its full size.
const POOL_GROW_TIME := 0.7
const NODE_NAME := "BloodStains"

# One dictionary per stain: "spot", "rects" (relative to the spot),
# "colors", "grown" (0 to 1: how far a pool has spread) and "spreads"; the
# piece of a creature also "picture", "region", "flip" and "corner".
var _stains: Array[Dictionary] = []


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var growing := false
	for stain: Dictionary in _stains:
		if float(stain["grown"]) < 1.0:
			stain["grown"] = minf(float(stain["grown"]) + delta / POOL_GROW_TIME, 1.0)
			growing = true
	set_process(growing)
	queue_redraw()


## The room's stains, made (just over the tiles) the first time.
static func of_room(room: Room) -> BloodStains:
	var stains := room.get_node_or_null(NODE_NAME) as BloodStains
	if stains == null:
		stains = BloodStains.new()
		stains.name = NODE_NAME
		room.add_child(stains)
		var tiles := room.get_node_or_null(^"Tiles")
		if tiles != null:
			room.move_child(stains, tiles.get_index() + 1)
	return stains


## How many stains the room has (the tests read it).
func count() -> int:
	return _stains.size()


## A drop of blood that landed at spot (size: 1 to 3 pixels), smeared out
## along slide (the way it flew, in pixels). on_wall: it hit a wall
## (side-view rooms) and a drip runs down from it.
func add_drop(spot: Vector2, color: Color, size: int, slide: Vector2, on_wall: bool) -> void:
	var rects: Array[Rect2] = []
	var colors: Array[Color] = []
	var steps := mini(roundi(slide.length()), 8)
	for step: int in steps:
		# The smear: thin where it first touched, the blob at the end.
		var dot := (slide.normalized() * step).round()
		rects.append(Rect2(dot, Vector2.ONE * (1 if step < steps / 2 else maxi(size - 1, 1))))
		colors.append(color.darkened(0.15))
	var head := (slide.normalized() * steps).round()
	rects.append(Rect2(head, Vector2(size + 1, size)))
	colors.append(color)
	if on_wall:
		rects.append(Rect2(head.x + randi_range(0, size), head.y + size, 1, randi_range(2, 8)))
		colors.append(color.darkened(0.2))
	elif randf() < 0.5:
		# A speck splashed beside it.
		rects.append(Rect2(head + Vector2(randi_range(-3, 3), randi_range(-2, 2)), Vector2.ONE))
		colors.append(color)
	_add(spot, rects, colors, false)


## A pool of blood that spreads out from spot (on the floor in side-view
## rooms, where it is a thin puddle).
func add_pool(spot: Vector2, color: Color, radius: float, side_view: bool) -> void:
	var rects: Array[Rect2] = []
	var colors: Array[Color] = []
	var dark := color.darkened(0.35)
	if side_view:
		for row: int in [-2, -1]:
			var half := radius * randf_range(0.85, 1.05) * (0.8 if row == -2 else 1.0)
			rects.append(Rect2(-half, row, half * 2.0, 1))
			colors.append(dark if row == -2 else color.darkened(0.15))
	else:
		_add_blob(rects, colors, Vector2.ZERO, radius, dark, color.darkened(0.15))
		# Smaller splashes round the edge.
		for i: int in 5:
			var out := Vector2.from_angle(randf() * TAU) * radius * randf_range(0.8, 1.3)
			out.y *= 0.55
			_add_blob(rects, colors, out, radius * randf_range(0.15, 0.3), dark, dark)
		# A wet shine.
		rects.append(Rect2(-radius * 0.35, -radius * 0.2, 2, 1))
		colors.append(color.lightened(0.3))
	_add(spot, rects, colors, true)


## A bit of flesh that came to rest at spot (the middle of its bottom
## edge), in a little blood.
func add_bit(spot: Vector2, size: Vector2, flesh: Color, blood: Color, bone: bool) -> void:
	var corner := -Vector2(floorf(size.x / 2.0), size.y)
	var rects: Array[Rect2] = [
		Rect2(corner + Vector2(-2, size.y - 1), Vector2(size.x + 4, 2)),
		Rect2(corner, size),
		Rect2(corner, size - Vector2.ONE),
	]
	var colors: Array[Color] = [blood.darkened(0.2), blood.darkened(0.45), flesh]
	if bone:
		rects.append(Rect2(corner, Vector2(2, 1)))
		colors.append(BloodSpray.BONE)
	_add(spot, rects, colors, false)


## A torn piece of a creature (region of its picture, mirrored by flip) that
## came to rest at spot (the middle of its bottom edge), lying in its blood.
func add_piece(
	spot: Vector2, picture: Texture2D, region: Rect2, flip: Vector2, blood: Color
) -> void:
	var corner := -Vector2(floorf(region.size.x / 2.0), region.size.y)
	var rects: Array[Rect2] = [
		Rect2(corner + Vector2(-3, region.size.y - 2), Vector2(region.size.x + 6, 3))
	]
	var colors: Array[Color] = [blood.darkened(0.3)]
	_add(spot, rects, colors, false)
	var stain := _stains.back() as Dictionary
	stain["picture"] = picture
	stain["region"] = region
	stain["flip"] = flip
	stain["corner"] = corner
	# Blood on the torn edge.
	stain["over"] = [Rect2(corner + Vector2(0, region.size.y - 1), Vector2(region.size.x, 1))]


## Draws a piece of a picture on canvas with its top left at corner, mirrored
## by flip (-1 mirrors that way).
static func draw_piece(
	canvas: CanvasItem, corner: Vector2, picture: Texture2D, region: Rect2, flip: Vector2
) -> void:
	var target := Rect2(corner, region.size)
	if flip.x < 0.0:
		target.position.x += region.size.x
		target.size.x = -region.size.x
	if flip.y < 0.0:
		target.position.y += region.size.y
		target.size.y = -region.size.y
	canvas.draw_texture_rect_region(picture, target, region)


# An oval of rows, a little ragged at the edges: dark inside, lighter rim.
func _add_blob(
	rects: Array[Rect2],
	colors: Array[Color],
	centre: Vector2,
	radius: float,
	inside: Color,
	rim: Color
) -> void:
	var rows := maxi(roundi(radius * 0.55), 1)
	for row: int in range(-rows, rows + 1):
		var t := float(row) / (rows + 0.5)
		var half := radius * sqrt(maxf(1.0 - t * t, 0.0)) * randf_range(0.8, 1.08)
		var shift := randf_range(-1.5, 1.5)
		rects.append(Rect2(centre.x - half + shift, centre.y + row, half * 2.0, 1))
		colors.append(inside if absf(t) < 0.6 else rim)


func _add(spot: Vector2, rects: Array[Rect2], colors: Array[Color], spreads: bool) -> void:
	(
		_stains
		. append(
			{
				"spot": to_local(spot).round(),
				"rects": rects,
				"colors": colors,
				"grown": 0.0 if spreads else 1.0,
				"spreads": spreads,
			}
		)
	)
	if _stains.size() > MAX_STAINS:
		var oldest := 0
		while oldest < _stains.size() - 1 and bool(_stains[oldest]["spreads"]):
			oldest += 1
		_stains.remove_at(oldest)
	if spreads:
		set_process(true)
	queue_redraw()


func _draw() -> void:
	for stain: Dictionary in _stains:
		var spot: Vector2 = stain["spot"]
		var grown := float(stain["grown"])
		var rects: Array[Rect2] = stain["rects"]
		var colors: Array[Color] = stain["colors"]
		for i: int in rects.size():
			var rect := rects[i]
			if bool(stain["spreads"]):
				rect = Rect2(rect.position * grown, rect.size * Vector2(grown, 1.0))
			rect.position = (spot + rect.position).round()
			rect.size = rect.size.round()
			draw_rect(rect, colors[i])
		if stain.has("picture"):
			var region: Rect2 = stain["region"]
			var corner: Vector2 = spot + (stain["corner"] as Vector2)
			draw_piece(
				self, corner, stain["picture"] as Texture2D, region, stain["flip"] as Vector2
			)
			for over: Rect2 in stain["over"]:
				draw_rect(
					Rect2(spot + over.position, over.size), (colors[0] as Color).lightened(0.1)
				)
