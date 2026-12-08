class_name BloodSpray
extends Node2D
## Drops of blood, bits of flesh and pieces of a beaten creature flying
## through the air (made by Gore). A drop that lands becomes a stain
## (BloodStains), smeared the way it flew. Bits and pieces leave a trail of
## drops, bounce and stay where they stop. In top-down rooms everything flies
## up and falls back to the ground; in side-view rooms it falls until it hits
## a floor or a wall. Frees itself once all has landed.

## Pull on the drops, in pixels per second each second.
const GRAVITY := 900.0
## Seconds after which anything still flying just goes.
const LIFETIME := 3.0
## Seconds between two drops of a flying bit's trail.
const TRAIL_TIME := 0.05
## Bits landing faster than this bounce (pixels per second).
const BOUNCE_SPEED := 140.0
const BONE := Color(0.93, 0.9, 0.8)

## The colour of the blood.
var color: Color = Gore.RED
## True in side-view rooms.
var side_view: bool = false

# One dictionary per drop, bit or piece: "kind" (&"drop", &"bit" or
# &"piece"), "pos" (in top-down rooms the spot on the ground under it),
# "vel", "height" and "rise" (top-down: how high it is and how fast it goes
# up), "size", "shade", "trail", "bounces"; bits also have "flesh" and
# "bone", pieces "picture", "region" and "flip".
var _pieces: Array[Dictionary] = []
var _age: float = 0.0
var _room: Room = null


func _ready() -> void:
	z_index = 4
	_room = Room.find_room(self)


func _process(delta: float) -> void:
	_age += delta
	for i: int in range(_pieces.size() - 1, -1, -1):
		if _step(_pieces[i], delta):
			_pieces.remove_at(i)
	if _pieces.is_empty() or _age > LIFETIME:
		queue_free()
	queue_redraw()


## Drops, bits and pieces still flying (the tests read it).
func drops_flying() -> int:
	return _pieces.size()


## Sends count drops flying from spot (feet: the ground under it) the way
## direction points, spread a little; all round when direction is zero.
func add_drops(spot: Vector2, feet: Vector2, direction: Vector2, count: int, speed: float) -> void:
	for i: int in count:
		var piece := _new_piece(&"drop", spot, feet, direction, speed * randf_range(0.3, 1.0))
		piece["size"] = [1, 1, 2, 2, 3][randi() % 5]
		_pieces.append(piece)


## Sends count bits of flesh flying all round from spot.
func add_bits(spot: Vector2, feet: Vector2, count: int, speed: float) -> void:
	for i: int in count:
		var piece := _new_piece(&"bit", spot, feet, Vector2.ZERO, speed * randf_range(0.4, 1.0))
		piece["size"] = Vector2(randi_range(2, 5), randi_range(2, 4))
		piece["flesh"] = color.lightened(0.28)
		piece["bone"] = color.r > color.g and randf() < 0.4
		piece["rise"] = float(piece["rise"]) * 1.3
		_pieces.append(piece)


## Sends pieces of a picture flying all round from spot: each piece is one
## of regions, a part of picture (the beaten creature torn apart).
func add_pieces(
	spot: Vector2, feet: Vector2, picture: Texture2D, regions: Array[Rect2], speed: float
) -> void:
	for region: Rect2 in regions:
		var piece := _new_piece(&"piece", spot, feet, Vector2.ZERO, speed * randf_range(0.3, 0.9))
		piece["size"] = region.size
		piece["picture"] = picture
		piece["region"] = region
		piece["flip"] = Vector2(1.0 if randf() < 0.5 else -1.0, 1.0 if randf() < 0.7 else -1.0)
		piece["rise"] = float(piece["rise"]) * 1.2
		_pieces.append(piece)


func _new_piece(
	kind: StringName, spot: Vector2, feet: Vector2, direction: Vector2, speed: float
) -> Dictionary:
	var angle := randf() * TAU
	if direction != Vector2.ZERO:
		angle = direction.angle() + randf_range(-0.75, 0.75)
	var push := Vector2.from_angle(angle) * speed
	var piece := {
		"kind": kind,
		"shade": color.darkened(randf_range(0.0, 0.4)),
		"trail": 0.0,
		"bounces": 0,
		"height": 0.0,
		"rise": 0.0,
	}
	if side_view:
		piece["pos"] = to_local(spot)
		piece["vel"] = push + Vector2(0.0, -randf_range(60.0, 240.0))
	else:
		# Seen from above: the drop's spot on the ground, and its height.
		piece["pos"] = to_local(Vector2(spot.x, feet.y + randf_range(-4.0, 4.0)))
		piece["vel"] = push * Vector2(1.0, 0.6)
		piece["height"] = maxf(feet.y - spot.y, 2.0)
		piece["rise"] = randf_range(40.0, 240.0)
	return piece


# Moves one drop, bit or piece. True once it has landed for good.
func _step(piece: Dictionary, delta: float) -> bool:
	if piece["kind"] != &"drop":
		piece["trail"] = float(piece["trail"]) - delta
		if float(piece["trail"]) <= 0.0:
			piece["trail"] = TRAIL_TIME
			_pieces.append(_trail_drop(piece))
	if side_view:
		return _fall_side_view(piece, delta)
	return _fall_top_down(piece, delta)


func _fall_top_down(piece: Dictionary, delta: float) -> bool:
	var vel: Vector2 = piece["vel"]
	piece["pos"] = (piece["pos"] as Vector2) + vel * delta
	piece["rise"] = float(piece["rise"]) - GRAVITY * delta
	piece["height"] = float(piece["height"]) + float(piece["rise"]) * delta
	if float(piece["height"]) > 0.0:
		return false
	var rise := float(piece["rise"])
	if piece["kind"] != &"drop" and rise < -BOUNCE_SPEED and int(piece["bounces"]) < 2:
		piece["height"] = 0.0
		piece["rise"] = -rise * 0.3
		piece["vel"] = vel * 0.45
		piece["bounces"] = int(piece["bounces"]) + 1
		_stains().add_drop(to_global(piece["pos"] as Vector2), color, 3, vel * 0.03, false)
		return false
	_land(piece, vel * 0.035, false)
	return true


func _fall_side_view(piece: Dictionary, delta: float) -> bool:
	var vel: Vector2 = piece["vel"]
	vel.y = minf(vel.y + GRAVITY * delta, 600.0)
	var pos: Vector2 = piece["pos"]
	var next := pos + vel * delta
	if _room == null or not _room.is_solid_at(to_global(next)):
		piece["pos"] = next
		piece["vel"] = vel
		return false
	# Hit something: a wall when moving straight down would have been free.
	var on_wall := not _room.is_solid_at(to_global(Vector2(pos.x, next.y)))
	if piece["kind"] != &"drop" and int(piece["bounces"]) < 2:
		piece["bounces"] = int(piece["bounces"]) + 1
		if on_wall:
			piece["vel"] = Vector2(-vel.x * 0.3, vel.y)
			return false
		if vel.y > BOUNCE_SPEED:
			piece["vel"] = Vector2(vel.x * 0.45, -vel.y * 0.3)
			_stains().add_drop(to_global(pos), color, 3, Vector2(vel.x * 0.02, 0.0), false)
			return false
	_land(piece, Vector2(vel.x * 0.025, 0.0), on_wall)
	return true


func _land(piece: Dictionary, slide: Vector2, on_wall: bool) -> void:
	var spot := to_global(piece["pos"] as Vector2)
	match piece["kind"]:
		&"bit":
			var size: Vector2 = piece["size"]
			_stains().add_bit(spot, size, piece["flesh"] as Color, color, bool(piece["bone"]))
		&"piece":
			var region: Rect2 = piece["region"]
			var flip: Vector2 = piece["flip"]
			_stains().add_piece(spot, piece["picture"] as Texture2D, region, flip, color)
		_:
			var shade: Color = piece["shade"]
			_stains().add_drop(spot, shade, int(piece["size"]), slide, on_wall)


func _trail_drop(from: Dictionary) -> Dictionary:
	return {
		"kind": &"drop",
		"shade": from["shade"],
		"trail": 0.0,
		"bounces": 0,
		"pos": from["pos"],
		"vel": (from["vel"] as Vector2) * 0.2,
		"height": from["height"],
		"rise": 0.0,
		"size": 1 + randi() % 2,
	}


func _stains() -> BloodStains:
	return BloodStains.of_room(_room)


func _draw() -> void:
	for piece: Dictionary in _pieces:
		var at: Vector2 = piece["pos"]
		at.y -= float(piece["height"])
		at = at.round()
		match piece["kind"]:
			&"drop":
				var side := float(piece["size"])
				draw_rect(Rect2(at, Vector2(side, side)), piece["shade"] as Color)
			&"bit":
				# Drawn standing on its spot.
				var size: Vector2 = piece["size"]
				var corner := at - Vector2(floorf(size.x / 2.0), size.y)
				draw_rect(Rect2(corner, size), color.darkened(0.45))
				draw_rect(Rect2(corner, size - Vector2.ONE), piece["flesh"] as Color)
				if bool(piece["bone"]):
					draw_rect(Rect2(corner, Vector2(2, 1)), BONE)
			&"piece":
				var region: Rect2 = piece["region"]
				var flip: Vector2 = piece["flip"]
				var corner := at - Vector2(floorf(region.size.x / 2.0), region.size.y)
				BloodStains.draw_piece(self, corner, piece["picture"] as Texture2D, region, flip)
				draw_rect(
					Rect2(corner + Vector2(0, region.size.y - 1), Vector2(region.size.x, 1)), color
				)
