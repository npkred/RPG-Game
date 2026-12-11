class_name HeroGrapple
extends Node2D
## The corsair grapple (Bosun Wren gives it in Blackgale Fort): a hook on a
## rope. A child of the hero (player.tscn); it draws the rope and the hook.
##
## The grapple button throws the hook (towards the mouse pointer when the
## button is a mouse button, otherwise the way the hero aims). It flies along
## the ground, over water and lava, up to REACH pixels (LONG_REACH with the
## smugglers' long chain from the Smugglers' Grotto):
## - on a mooring post (src/entities/objects/grapple_post.gd) it catches, and
##   the rope pulls the hero across to the post. Nothing can hurt the hero
##   on the way;
## - on a creature it strikes: the creature is dazed for DAZE_TIME seconds and
##   dragged a little closer (bosses shrug it off);
## - on a wall, a rock or anything else solid it clinks and comes back;
## - on dropped loot (coins, hearts, scrap) it snags it and brings it back
##   to the hero, over water and lava too.
## While the hook is out the hero stands still. Keys and the gamepad aim in
## eight directions, so a post near the aim is aimed at exactly (Aim Help).

## The hook caught on a post: the rope starts to pull the hero.
signal caught
## The rope has pulled the hero to the post.
signal landed

enum State { READY, OUT, BACK, PULL }

const HOOK_TEXTURE: Texture2D = preload("res://assets/sprites/items/grapple_hook.png")
## How far the hook flies, in pixels (eight tiles).
const REACH := 256.0
## How far it flies with the smugglers' long chain (twelve tiles).
const LONG_REACH := 384.0
const THROW_SPEED := 600.0
const RETURN_SPEED := 760.0
const PULL_SPEED := 420.0
## The hook is checked against posts, creatures and walls this often along
## its way (pixels), so it never skips past a thin post.
const STEP := 6.0
## Where the rope leaves the hero's hands, from the feet.
const HAND := Vector2(0, -26)
## The hook flies along the ground (where the walls are) but is drawn this
## many pixels higher, at hand height.
const DRAWN_HEIGHT := 26.0
## A post at most this far (radians) off the aim is aimed at exactly: wider
## for keys and the gamepad (eight directions), narrow for the mouse.
const AIM_HELP := 0.5
const MOUSE_AIM_HELP := 0.2
## The hero lands this far from the post's feet.
const LAND_GAP := 22.0
## A creature the hook strikes is dazed this long, and dragged towards the
## hero this many times as hard as a plain hit pushes it away.
const DAZE_TIME := 1.6
const DRAG := 1.6
const DRAG_TIME := 0.22
## Seconds before the hook can be thrown again.
const COOLDOWN := 0.25
## Loot this close (pixels) to the hook is snagged and comes back with it,
## and with it all the loot this close to the hook: a whole pile at once.
const LOOT_REACH := 14.0
const LOOT_GATHER := 30.0
## The physics layer of pickups (coins, hearts, scrap).
const LOOT_LAYER := 32
const ROPE_COLOR := Color(0.93, 0.8, 0.55)
const ROPE_SHADE := Color(0.45, 0.3, 0.2)

var state: State = State.READY

var _tip: Vector2 = Vector2.ZERO
var _start: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT
var _post: GrapplePost = null
var _landing: Vector2 = Vector2.ZERO
var _cooldown: float = 0.0
var _pull_time: float = 0.0
var _loot: Array[Area2D] = []

@onready var _hero: Player = get_parent() as Player
@onready var _bow: HeroBow = get_node(^"../Bow") as HeroBow


func _ready() -> void:
	z_index = 1


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	match state:
		State.OUT:
			_fly_out(delta)
		State.BACK:
			_fly_back(delta)
	_carry_loot()
	if state != State.READY:
		queue_redraw()


## True when the hero has the grapple and the hook is back in hand.
func can_throw() -> bool:
	return GameState.has_item(Items.GRAPPLE) and state == State.READY and _cooldown <= 0.0


## True while the hook is out or the rope is pulling the hero.
func is_busy() -> bool:
	return state != State.READY


## True while the rope pulls the hero to a post.
func is_pulling() -> bool:
	return state == State.PULL


## How far the hook flies now: REACH, or LONG_REACH once the hero has the
## long chain.
static func reach() -> float:
	return LONG_REACH if GameState.has_flag(Items.LONG_CHAIN_FLAG) else REACH


## Throws the hook in a direction (the hero's aim when none is given).
func throw(direction: Vector2 = Vector2.ZERO, help: float = AIM_HELP) -> void:
	if not can_throw():
		return
	if direction == Vector2.ZERO:
		direction = _hero.aim
	_direction = _aim_at_post(direction.normalized(), help)
	_start = _hero.global_position
	_tip = _start
	_post = null
	state = State.OUT
	_bow.face(_direction)
	Sound.play(&"cast", 0.08)
	queue_redraw()


## Throws the hook towards a point in the room (mouse aiming).
func throw_towards(target: Vector2) -> void:
	var from := _hero.global_position + HAND
	var towards := target - from
	throw(towards if towards.length() > 1.0 else _hero.aim, MOUSE_AIM_HELP)


## Moves the hero one step along the rope to the post. The hero calls it
## instead of walking while is_pulling().
func pull(delta: float) -> void:
	if state != State.PULL:
		return
	_pull_time += delta
	var to_go := _landing - _hero.global_position
	var step := PULL_SPEED * delta
	# Never pulled for ever: a hero stuck somewhere lets go after a while.
	var too_long := _pull_time > reach() / PULL_SPEED + 0.5
	if to_go.length() <= step or too_long:
		_hero.global_position = _landing
		_end_pull()
		return
	_hero.global_position += to_go.normalized() * step
	queue_redraw()


## Drops the hook at once (the hero was hurt, or left the room).
func let_go() -> void:
	if state == State.PULL:
		_hero.velocity = Vector2.ZERO
	state = State.READY
	_post = null
	_hand_over_loot()
	queue_redraw()


func _draw() -> void:
	if state == State.READY:
		return
	var hand := HAND
	var hook := to_local(_tip) + Vector2(0, -DRAWN_HEIGHT)
	if _post != null and is_instance_valid(_post):
		hook = to_local(_post.global_position + GrapplePost.RING)
	var sag := 0.0 if state == State.PULL else minf(hand.distance_to(hook) * 0.06, 6.0)
	_draw_rope(hand, hook, sag)
	var angle := (hook - hand).angle()
	draw_set_transform(hook, angle)
	draw_texture(HOOK_TEXTURE, Vector2(-7, -4))
	draw_set_transform(Vector2.ZERO)


# A rope that sags a little while the hook flies, and pulls tight once it
# has caught.
func _draw_rope(from: Vector2, to: Vector2, sag: float) -> void:
	var points := PackedVector2Array()
	var pieces := 8
	for i: int in pieces + 1:
		var t := float(i) / pieces
		var point := from.lerp(to, t) + Vector2(0, sin(PI * t) * sag)
		points.append(point.round())
	draw_polyline(points, ROPE_SHADE, 3.0)
	draw_polyline(points, ROPE_COLOR, 1.0)


func _fly_out(delta: float) -> void:
	var travel := THROW_SPEED * delta
	while travel > 0.0:
		var step := minf(STEP, travel)
		travel -= step
		_tip += _direction * step
		var post := GrapplePost.catching_at(get_tree(), _tip, _start)
		if post != null:
			_catch(post)
			return
		var foe := _foe_at(_tip)
		if foe != null:
			_strike(foe)
			return
		if _snag_loot():
			state = State.BACK
			return
		if _blocked_at(_tip):
			_clink()
			return
		if _tip.distance_to(_start) >= reach():
			state = State.BACK
			return


func _fly_back(delta: float) -> void:
	var home := _hero.global_position
	var to_go := home - _tip
	var step := RETURN_SPEED * delta
	if to_go.length() <= step:
		state = State.READY
		_cooldown = COOLDOWN
		_tip = home
		_hand_over_loot()
		queue_redraw()
		return
	_tip += to_go.normalized() * step


# The hook caught on a post: find where the hero lands beside it, then pull.
func _catch(post: GrapplePost) -> void:
	var landing := _landing_by(post)
	if landing == Vector2.INF:
		_clink()
		return
	_post = post
	_landing = landing
	_pull_time = 0.0
	state = State.PULL
	post.catch_hook()
	Sound.play(&"block_lock", 0.05)
	Sound.play(&"reel", 0.05)
	caught.emit()


func _end_pull() -> void:
	state = State.READY
	_post = null
	_cooldown = COOLDOWN
	landed.emit()
	queue_redraw()


# The spot beside the post nearest to the side the hero comes from, on
# ground the hero can stand on. Vector2.INF: there is none.
func _landing_by(post: GrapplePost) -> Vector2:
	var room := Room.find_room(_hero)
	var feet := post.global_position
	var from := feet.direction_to(_hero.global_position)
	if from == Vector2.ZERO:
		from = Vector2.DOWN
	var best := Vector2.INF
	var best_turn := INF
	for i: int in 16:
		var side := from.rotated(TAU * i / 16.0)
		for gap: float in [LAND_GAP, LAND_GAP + 12.0]:
			var spot := feet + side * gap
			if room != null and not _can_stand_at(room, spot):
				continue
			var turn := absf(side.angle_to(from))
			if turn < best_turn:
				best = spot
				best_turn = turn
			break
	return best


func _can_stand_at(room: Room, spot: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-9, -9), Vector2(9, -9), Vector2(-9, -1), Vector2(9, -1)]:
		var point := spot + corner
		if room.is_solid_at(point) or room.is_hazard_at(point):
			return false
	return true


# The living, ordinary creature the hook touches at this point, if any.
func _foe_at(point: Vector2) -> Enemy:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var foe := node as Enemy
		if foe == null or not foe.is_alive():
			continue
		var reach := clampf(foe.body_size() * 0.4, 10.0, 24.0)
		if point.distance_to(foe.global_position + Vector2(0, -6)) <= reach:
			return foe
	return null


func _strike(foe: Enemy) -> void:
	state = State.BACK
	if foe.boss_name != "":
		Sound.play(&"shield_block", 0.1)
		return
	Sound.play(&"sword_hit", 0.1)
	# Pushed away from a point beyond it: dragged towards the hero.
	var beyond := foe.global_position + _hero.global_position.direction_to(foe.global_position)
	foe.launch(beyond, DRAG, DRAG_TIME)
	foe.daze(DAZE_TIME)
	FloatText.spawn(foe, foe.body_centre() + Vector2(0, -16), "DAZED!", Color(0.7, 0.85, 1.0))


# Walls, rocks and solid things stop the hook; water and lava do not.
func _blocked_at(point: Vector2) -> bool:
	var room := Room.find_room(_hero)
	if room == null:
		return true
	if not room.get_bounds().has_point(point):
		return true
	if room.is_solid_at(point) and not room.is_water_at(point):
		return true
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = 1
	query.exclude = [_hero.get_rid()]
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_point(query, 4):
		var thing := hit.get("collider") as Node
		if thing is TileMapLayer or thing is GrapplePost:
			continue
		if thing is CollisionObject2D:
			return true
	return false


# Snags the coins, hearts and scrap close to the hook, and the rest of their
# pile. True when it got any.
func _snag_loot() -> bool:
	if _loot_near(LOOT_REACH).is_empty():
		return false
	_loot = _loot_near(LOOT_GATHER)
	Sound.play(&"block_lock", 0.1, -4.0, 1.4)
	return true


func _loot_near(radius: float) -> Array[Area2D]:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, _tip)
	query.collision_mask = LOOT_LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Array[Area2D] = []
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 16):
		var loot := hit.get("collider") as Area2D
		if (loot is CoinPickup or loot is HeartPickup) and not found.has(loot):
			found.append(loot)
	return found


# Snagged loot rides on the hook, at the height the hook is drawn.
func _carry_loot() -> void:
	if _loot.is_empty():
		return
	for loot: Area2D in _loot:
		if is_instance_valid(loot):
			loot.global_position = _tip + Vector2(0, 8.0 - DRAWN_HEIGHT)


# The hook is back: the loot drops at the hero's feet and flies to the hero
# by itself (see coin_pickup.gd).
func _hand_over_loot() -> void:
	for loot: Area2D in _loot:
		if is_instance_valid(loot):
			loot.global_position = _hero.global_position + Vector2(0, -8)
	_loot.clear()


func _clink() -> void:
	state = State.BACK
	Sound.play(&"shield_block", 0.1)
	var spark := Debris.new()
	spark.color = Color(1.0, 0.95, 0.7)
	spark.pieces = 5
	spark.speed = 70.0
	spark.lifetime = 0.25
	_hero.get_parent().add_child(spark)
	spark.global_position = _tip + Vector2(0, -DRAWN_HEIGHT)


# Keys and the gamepad aim in eight directions: a post close to the aim (and
# within reach) is aimed at exactly. The nearest such post wins.
func _aim_at_post(direction: Vector2, help: float) -> Vector2:
	var best := direction
	var best_distance := INF
	for node: Node in get_tree().get_nodes_in_group(GrapplePost.GROUP):
		var post := node as GrapplePost
		if post == null:
			continue
		var towards := post.global_position - _hero.global_position
		var distance := towards.length()
		if distance < GrapplePost.BESIDE or distance > reach() + GrapplePost.CATCH_RADIUS:
			continue
		if absf(direction.angle_to(towards)) > help or distance >= best_distance:
			continue
		best = towards.normalized()
		best_distance = distance
	return best
