class_name Gore
extends RefCounted
## Blood and gore. A hit makes blood spurt out of a creature, the way the
## blow pushes it; a beaten creature bursts in a red mist and a spray of
## blood, is torn into pieces (cut from its own picture) and bits of flesh,
## and leaves a pool of blood behind. The hero bleeds too. Drops that
## land stay on the floor (and on walls in side-view rooms) as stains while
## the hero is in the room (src/effects/blood_stains.gd); the flying drops
## and bits are src/effects/blood_spray.gd.
##
## Each enemy has a Blood Color in the Inspector: red for the kingdom's
## creatures, green for the aliens. A colour with Alpha 0 means no blood (a
## machine). The pause menu's BLOOD switch (Settings.blood) turns it all off.

## The blood of the hero and of the kingdom's creatures.
const RED := Color(0.6, 0.02, 0.05)
## The blood of the aliens.
const ALIEN_GREEN := Color(0.45, 0.92, 0.12)
## How far a hit's drops fly, in pixels per second at most.
const SPURT_SPEED := 160.0
## Torn pieces of one creature at most.
const MAX_PIECES := 12
const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")

# The well filled-in squares of each picture frame, by "path frame": the
# pieces a creature is torn into.
static var _cells: Dictionary = {}


## True when blood of this colour is shown.
static func shows(color: Color) -> bool:
	return Settings.blood and color.a > 0.0


## Blood spurting from a wound. spot: where the blow landed (the middle of
## the body); feet: the creature's feet (the ground under it in top-down
## rooms); direction: the way the blow pushes; amount: how many drops.
static func spurt(
	node: Node, spot: Vector2, feet: Vector2, direction: Vector2, color: Color, amount: int
) -> void:
	var spray := _new_spray(node, color)
	if spray != null:
		spray.add_drops(spot, feet, direction, amount, SPURT_SPEED)


## A beaten creature bursting: a mist and blood all round, bits of flesh,
## torn pieces of its picture (frame: the part of picture it showed; no
## pieces without a picture), and a pool of blood under it that spreads out.
## size: the creature's size in pixels (bigger creatures burst bigger).
static func burst(
	node: Node,
	spot: Vector2,
	feet: Vector2,
	color: Color,
	size: float,
	picture: Texture2D = null,
	frame: Rect2 = Rect2()
) -> void:
	var spray := _new_spray(node, color)
	if spray == null:
		return
	spray.add_drops(spot, feet, Vector2.ZERO, clampi(int(size * 1.2), 30, 110), 190.0 + size)
	spray.add_bits(spot, feet, clampi(int(size / 8.0), 5, 16), 150.0 + size)
	if picture != null and frame.has_area():
		var pieces := torn_pieces(picture, frame).duplicate()
		pieces.shuffle()
		pieces.resize(mini(pieces.size(), MAX_PIECES))
		spray.add_pieces(spot, feet, picture, pieces, 120.0 + size)
	var mist := POOF_SCENE.instantiate() as Poof
	mist.modulate = color
	mist.end_scale = clampf(size / 14.0, 2.5, 9.0)
	mist.position = spray.to_local(spot)
	spray.add_sibling(mist)
	pool(node, feet, color, clampf(size * 0.35, 9.0, 44.0))
	Sound.play(&"gore_splat", 0.12)


## The squares a frame of a picture is torn into: those mostly filled in.
static func torn_pieces(picture: Texture2D, frame: Rect2) -> Array[Rect2]:
	var key := "%s %s" % [picture.resource_path, frame]
	if _cells.has(key):
		return _cells[key]
	var found: Array[Rect2] = []
	var image := picture.get_image()
	if image != null:
		if image.is_compressed():
			image.decompress()
		var side := clampf(roundf(maxf(frame.size.x, frame.size.y) / 5.0), 6.0, 18.0)
		for row: int in floori(frame.size.y / side):
			for column: int in floori(frame.size.x / side):
				var cell := Rect2(frame.position + Vector2(column, row) * side, Vector2(side, side))
				if _filled_part(image, cell) > 0.55:
					found.append(cell)
	_cells[key] = found
	return found


## A pool of blood spreading out at feet (in side-view rooms, on the floor
## below them, if there is one near).
static func pool(node: Node, feet: Vector2, color: Color, radius: float) -> void:
	var room := Room.find_room(node)
	if not shows(color) or room == null:
		return
	var ground := feet
	if room.side_view:
		ground = floor_below(room, feet)
	if ground.is_finite():
		BloodStains.of_room(room).add_pool(ground, color, radius, room.side_view)


## Side-view rooms: the top of the floor below a spot (up to 8 tiles down),
## or Vector2.INF when there is none.
static func floor_below(room: Room, spot: Vector2) -> Vector2:
	for step: int in 128:
		var point := spot + Vector2(0.0, step * 2.0)
		if room.is_solid_at(point):
			while room.is_solid_at(point + Vector2.UP):
				point.y -= 1.0
			return point
	return Vector2.INF


# How much of a square of the image is not see-through (0 to 1).
static func _filled_part(image: Image, cell: Rect2) -> float:
	var filled := 0
	for y: int in range(int(cell.position.y), int(cell.end.y)):
		for x: int in range(int(cell.position.x), int(cell.end.x)):
			if image.get_pixel(x, y).a > 0.5:
				filled += 1
	return filled / cell.get_area()


static func _new_spray(node: Node, color: Color) -> BloodSpray:
	if not shows(color):
		return null
	var room := Room.find_room(node)
	if room == null:
		return null
	var spray := BloodSpray.new()
	spray.color = color
	spray.side_view = room.side_view
	room.add_child(spray)
	return spray
