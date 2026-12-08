class_name Birds
extends Node2D
## Small birds that peck about on the open ground of a top-down room: a
## sparrow, a robin or a bluebird, in little flocks. Room adds this node when
## its Birds setting is more than 0. They hop, peck and chirp now and then,
## and flutter off when the hero (or a creature) comes near, taking the rest
## of their flock with them. A while later they land again somewhere else.
## When it rains (src/core/weather.gd) they fly off and stay away until it is
## dry, and at night (src/core/day_night.gd) they roost out of sight until the
## morning. Nothing can touch them, and they touch nothing.
## The pictures are assets/sprites/effects/birds.png (drawn by
## raw_assets/sprites/make_bird_art.py).

enum State { GROUND, FLEE, AWAY, LAND }

const SHEET: Texture2D = preload("res://assets/sprites/effects/birds.png")
const SIZE := 8
const KINDS := 3
const FRAME_STAND := 0
const FRAME_HOP := 1
const FRAME_PECK := 2
const FRAME_FLY := 3
## A bird flies off when the hero comes this close (pixels), from further
## away when the hero dashes, and when a creature comes this close.
const SCARE_RADIUS := 64.0
const DASH_SCARE_RADIUS := 110.0
const CREATURE_SCARE_RADIUS := 40.0
## Birds this close to one that flies off go with it.
const FLOCK_RADIUS := 48.0
## How fast a bird flies off, and how fast it climbs (pixels per second).
const FLY_SPEED := 150.0
const CLIMB_SPEED := 70.0
## Seconds a bird is seen flying off before it is gone.
const FLEE_TIME := 2.2
## Seconds a bird that flew off stays away, at least and at most.
const AWAY_TIME := Vector2(12.0, 30.0)
## How high a landing bird starts (pixels) and how fast it comes down.
const LAND_HEIGHT := 110.0
const LAND_SPEED := 75.0
## Seconds between two things a bird on the ground does, at least and at most.
const ACT_GAP := Vector2(0.8, 2.6)
const HOP_LENGTH := 6.0
const HOP_TIME := 0.16
const PECK_TIME := 0.7
## Seconds between two chirps, at least and at most.
const CHIRP_GAP := Vector2(3.0, 9.0)
## Tries at finding open ground for one bird.
const SPOT_TRIES := 40
const SHADOW := Color(0.0, 0.0, 0.0, 0.28)

## How many birds.
var count: int = 0

var _room: Room = null
var _placed: bool = false
var _time: float = 0.0
var _chirp_in: float = 0.0
var _spots: PackedVector2Array = PackedVector2Array()
var _states: PackedInt32Array = PackedInt32Array()
var _kinds: PackedInt32Array = PackedInt32Array()
## 1 facing right, -1 facing left.
var _facing: PackedFloat32Array = PackedFloat32Array()
## Seconds until a bird on the ground does something, or a bird away lands.
var _timers: PackedFloat32Array = PackedFloat32Array()
## How high a bird is above its spot, and how far it is to one side of it.
var _heights: PackedFloat32Array = PackedFloat32Array()
var _drifts: PackedFloat32Array = PackedFloat32Array()
var _hops: PackedFloat32Array = PackedFloat32Array()
var _pecks: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_room = get_parent() as Room
	_chirp_in = randf_range(CHIRP_GAP.x, CHIRP_GAP.y)


func _physics_process(delta: float) -> void:
	# The room's walls, trees and houses are only known to the physics after
	# the first physics frame, so the birds are placed then.
	if not _placed:
		_placed = true
		_place_all()
	_time += delta
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	for i: int in _spots.size():
		match _states[i]:
			State.GROUND:
				_on_ground(i, delta, hero)
			State.FLEE:
				_flying_off(i, delta)
			State.AWAY:
				_away(i, delta, hero)
			State.LAND:
				_landing(i, delta, hero)
	_chirp(delta)
	queue_redraw()


## How many birds there are.
func bird_count() -> int:
	return _spots.size()


## How many birds are on the ground now.
func on_ground() -> int:
	return _states.count(State.GROUND)


## Where a bird stands (or stood), in the room.
func bird_spot(index: int) -> Vector2:
	return _spots[index]


## True while a bird flies off.
func is_flying_off(index: int) -> bool:
	return _states[index] == State.FLEE


func _place_all() -> void:
	if _room == null:
		return
	var placed := 0
	while placed < count:
		var flock := mini(randi_range(1, 3), count - placed)
		var centre := _free_spot(Vector2.INF, 0.0)
		for _i: int in flock:
			var spot := _free_spot(centre, 28.0)
			_add_bird(spot if spot != Vector2.INF else centre)
		placed += flock


func _add_bird(spot: Vector2) -> void:
	_spots.append(spot)
	_kinds.append(randi() % KINDS)
	_facing.append(1.0 if randf() < 0.5 else -1.0)
	_heights.append(0.0)
	_drifts.append(0.0)
	_hops.append(0.0)
	_pecks.append(0.0)
	if spot == Vector2.INF or _stay_away():
		# Nowhere to stand, or raining or night: it comes later.
		_states.append(State.AWAY)
		_timers.append(randf_range(AWAY_TIME.x, AWAY_TIME.y))
	else:
		_states.append(State.GROUND)
		_timers.append(randf_range(0.0, ACT_GAP.y))


# A spot of open ground: tiles that are not walls, water or lava, with nothing
# standing on it, and not close to the hero or a creature. Near (within reach) a spot, or
# anywhere when near is INF. Vector2.INF when none was found.
func _free_spot(near: Vector2, reach: float) -> Vector2:
	var bounds := _room.get_bounds().grow(-24.0)
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	var space := get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = 1
	for _i: int in SPOT_TRIES:
		var spot := Vector2(
			randf_range(bounds.position.x, bounds.end.x),
			randf_range(bounds.position.y, bounds.end.y)
		)
		if near != Vector2.INF:
			spot = near + Vector2(randf_range(-reach, reach), randf_range(-reach, reach) * 0.6)
		spot = spot.round()
		if hero != null and hero.global_position.distance_to(spot) < DASH_SCARE_RADIUS:
			continue
		if _near_creature(spot, CREATURE_SCARE_RADIUS * 2.0):
			continue
		var cell := _room.tiles.local_to_map(_room.tiles.to_local(spot))
		if _room.tiles.get_cell_source_id(cell) == -1:
			continue
		if _room.is_solid_at(spot) or _room.is_water_at(spot) or _room.is_hazard_at(spot):
			continue
		query.position = spot
		if not space.intersect_point(query, 1).is_empty():
			continue
		return spot
	return Vector2.INF


func _on_ground(i: int, delta: float, hero: Player) -> void:
	_hops[i] = maxf(_hops[i] - delta, 0.0)
	_pecks[i] = maxf(_pecks[i] - delta, 0.0)
	if _scared(_spots[i], hero):
		_flee(i, hero)
		return
	_timers[i] -= delta
	if _timers[i] > 0.0:
		return
	_timers[i] = randf_range(ACT_GAP.x, ACT_GAP.y)
	if _stay_away():
		_flee(i, hero)
		return
	var roll := randf()
	if roll < 0.5:
		# A hop to one side, if the ground there is open.
		var way := Vector2.from_angle(randf() * TAU) * HOP_LENGTH
		var to := (_spots[i] + Vector2(way.x, way.y * 0.6)).round()
		if not _room.is_solid_at(to) and not _room.is_water_at(to):
			_spots[i] = to
			_hops[i] = HOP_TIME
			if absf(way.x) > 1.0:
				_facing[i] = signf(way.x)
	elif roll < 0.85:
		_pecks[i] = PECK_TIME
	else:
		_facing[i] = -_facing[i]


func _scared(spot: Vector2, hero: Player) -> bool:
	if hero != null:
		var reach := DASH_SCARE_RADIUS if hero.velocity.length() > 260.0 else SCARE_RADIUS
		if hero.global_position.distance_to(spot) < reach:
			return true
	return _near_creature(spot, CREATURE_SCARE_RADIUS)


func _near_creature(spot: Vector2, reach: float) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var foe := node as Node2D
		if foe != null and foe.global_position.distance_to(spot) < reach:
			return true
	return false


# Flies off away from the hero, with the rest of its flock.
func _flee(i: int, hero: Player) -> void:
	if _states[i] != State.GROUND and _states[i] != State.LAND:
		return
	_states[i] = State.FLEE
	_timers[i] = FLEE_TIME
	_spots[i] += Vector2(_drifts[i], 0.0)
	_drifts[i] = 0.0
	var away := 1.0 if randf() < 0.5 else -1.0
	if hero != null and absf(hero.global_position.x - _spots[i].x) > 2.0:
		away = signf(_spots[i].x - hero.global_position.x)
	_facing[i] = away
	Sound.play(&"flap", 0.15, -6.0)
	for other: int in _spots.size():
		if _states[other] == State.GROUND and _spots[other].distance_to(_spots[i]) < FLOCK_RADIUS:
			_flee(other, hero)


func _flying_off(i: int, delta: float) -> void:
	_drifts[i] += _facing[i] * FLY_SPEED * delta
	_heights[i] += CLIMB_SPEED * delta
	_timers[i] -= delta
	if _timers[i] <= 0.0:
		_states[i] = State.AWAY
		_timers[i] = randf_range(AWAY_TIME.x, AWAY_TIME.y)


func _away(i: int, delta: float, hero: Player) -> void:
	_timers[i] -= delta
	if _timers[i] > 0.0:
		return
	if _stay_away():
		_timers[i] = randf_range(AWAY_TIME.x, AWAY_TIME.y)
		return
	var spot := _free_spot(Vector2.INF, 0.0)
	if spot == Vector2.INF or _scared(spot, hero):
		_timers[i] = randf_range(AWAY_TIME.x, AWAY_TIME.y) * 0.5
		return
	# It comes down from high up and to one side.
	_spots[i] = spot
	_states[i] = State.LAND
	_heights[i] = LAND_HEIGHT
	_facing[i] = 1.0 if randf() < 0.5 else -1.0
	_drifts[i] = -_facing[i] * LAND_HEIGHT * 0.8


func _landing(i: int, delta: float, hero: Player) -> void:
	_heights[i] = maxf(_heights[i] - LAND_SPEED * delta, 0.0)
	_drifts[i] = -_facing[i] * _heights[i] * 0.8
	if _scared(_spots[i], hero):
		_flee(i, hero)
	elif _heights[i] <= 0.0:
		_states[i] = State.GROUND
		_timers[i] = randf_range(ACT_GAP.x, ACT_GAP.y)


func _chirp(delta: float) -> void:
	_chirp_in -= delta
	if _chirp_in > 0.0:
		return
	_chirp_in = randf_range(CHIRP_GAP.x, CHIRP_GAP.y)
	var view := Rect2(
		get_viewport().get_canvas_transform().affine_inverse().origin, get_viewport_rect().size
	)
	for i: int in _spots.size():
		if _states[i] == State.GROUND and view.has_point(_spots[i]):
			Sound.play(&"chirp", 0.15, -12.0)
			return


func _draw() -> void:
	for i: int in _spots.size():
		if _states[i] == State.AWAY:
			continue
		var height := _heights[i]
		var frame := FRAME_STAND
		match _states[i]:
			State.GROUND:
				if _hops[i] > 0.0:
					frame = FRAME_HOP
					height = roundf(sin(PI * _hops[i] / HOP_TIME) * 3.0)
				elif _pecks[i] > 0.0 and int(_pecks[i] / 0.12) % 2 == 0:
					frame = FRAME_PECK
			_:
				frame = FRAME_FLY + int(_time / 0.08 + i) % 2
		var ground := _spots[i] + Vector2(roundf(_drifts[i]), 0.0)
		if height < 40.0:
			var shade := Color(SHADOW, SHADOW.a * (1.0 - height / 40.0))
			draw_rect(Rect2(ground + Vector2(-2, -1), Vector2(5, 1)), shade)
		var source := Rect2(frame * SIZE, _kinds[i] * SIZE, SIZE, SIZE)
		draw_set_transform(ground - Vector2(0.0, roundf(height)), 0.0, Vector2(_facing[i], 1.0))
		draw_texture_rect_region(SHEET, Rect2(-SIZE / 2.0, -SIZE, SIZE, SIZE), source)
	draw_set_transform(Vector2.ZERO)


# Rain and the night keep the birds away.
func _stay_away() -> bool:
	return Weather.is_raining() or DayNight.is_night()
