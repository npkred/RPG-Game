class_name Dog
extends CharacterBody2D
## The hero's dog. Once the stray in the Whispering Woods is adopted
## (src/entities/npcs/stray_dog.gd sets ADOPTED_FLAG), the game puts the dog
## next to the hero in every top-down room (src/main/game.gd); side-view
## rooms are too steep for it.
##
## It trots after the hero and sits down when the hero stands still. When the
## hero comes near something hidden, its nose finds it: it runs to a buried
## thing (src/entities/objects/dig_spot.gd) and digs it up, or it sits by a
## piece of heart or a cracked wall it cannot reach and barks. It gives up
## when the hero walks away, and it never gets lost: if it falls far behind
## or gets stuck, it hops back to the hero's side. Nothing can hurt it and it
## is in nobody's way: only walls stop it.
## Its picture has ten 48 x 40 frames (raw_assets/sprites/make_dog_art.py).

enum State { FOLLOW, SNIFF, POINT, DIG }

const ADOPTED_FLAG := &"dog_adopted"
## Hidden things it can smell: buried things, pieces of heart, cracked walls.
const BURIED_GROUP := &"buried"
const HIDDEN_GROUP := &"hidden"
const FRAME_STAND := 4
const FRAME_SIT := 5
const FRAME_BARK := 6
const FRAME_DIG := 7
const FRAME_POINT := 9
## Pixels per step of the trot.
const STRIDE := 7.0
const WALK_SPEED := 110.0
const RUN_SPEED := 215.0
## It keeps about this far from the hero.
const FOLLOW_GAP := 36.0
## It runs, not walks, when further than this.
const RUN_FROM := 90.0
## Further than this from the hero, it hops back to the hero's side.
const CATCH_UP := 330.0
## Seconds standing before it sits down.
const SIT_AFTER := 1.5
## It smells something hidden this close to the hero.
const SNIFF_RANGE := 150.0
## It gives up a hidden thing once the hero is further than this from it.
const LEASH := 200.0
## How close it gets to a buried thing to dig, and to anything else to bark.
const DIG_REACH := 10.0
const POINT_REACH := 34.0
## Seconds it stands pointing before it sits and barks, between barks, and
## how many barks before it lets the thing be for a while (IGNORE_TIME).
const POINT_TIME := 0.6
const BARK_GAP := 1.8
const BARKS := 4
const IGNORE_TIME := 15.0
const DIG_TIME := 1.4
## Seconds without getting closer before it counts as stuck.
const STUCK_TIME := 1.0
## Seconds between looks round for hidden things.
const SNIFF_GAP := 0.25

var state: State = State.FOLLOW
## The hidden thing it is after, or null.
var target: Node2D = null

var _state_time: float = 0.0
var _still_time: float = 0.0
var _stuck_time: float = 0.0
var _best_distance: float = INF
var _sniff_timer: float = 0.0
var _barks: int = 0
var _bark_pose: float = 0.0
var _walked: float = 0.0
# Hidden things it lets be for now (instance ids) -> seconds left.
var _ignored: Dictionary[int, float] = {}

@onready var _sprite: Sprite2D = $Sprite


## True when the hero has a dog and it can come into this room.
static func comes_along(room: Room) -> bool:
	return GameState.has_flag(ADOPTED_FLAG) and room != null and not room.side_view


func _ready() -> void:
	add_to_group(&"dog")


func _physics_process(delta: float) -> void:
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero == null:
		return
	if global_position.distance_to(hero.global_position) > CATCH_UP:
		hop_to(hero)
	_forget_ignored(delta)
	_state_time -= delta
	_bark_pose = maxf(_bark_pose - delta, 0.0)
	if state != State.FOLLOW and not _still_hidden(target):
		_back_to_hero()
	match state:
		State.FOLLOW:
			_follow(hero, delta)
		State.SNIFF:
			_sniff(hero, delta)
		State.POINT:
			_point(hero)
		State.DIG:
			_dig()
	move_and_slide()
	if absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x < 0.0
	_animate(delta)


## Puts the dog at the hero's feet at once (the hero's spot is never inside a
## wall), then it walks out of the way.
func hop_to(hero: Node2D) -> void:
	global_position = hero.global_position
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	_stuck_time = 0.0
	_best_distance = INF
	if state != State.FOLLOW:
		_back_to_hero()


func _follow(hero: Node2D, delta: float) -> void:
	var away := global_position.distance_to(hero.global_position)
	if away <= FOLLOW_GAP:
		velocity = Vector2.ZERO
		_still_time += delta
		_stuck_time = 0.0
		_best_distance = INF
	else:
		_still_time = 0.0
		var speed := RUN_SPEED if away > RUN_FROM else WALK_SPEED
		velocity = global_position.direction_to(hero.global_position) * speed
		# Stuck behind a wall while the hero goes on: hop back to the hero.
		if _blocked(away, delta) and away > RUN_FROM:
			hop_to(hero)
	_sniff_timer -= delta
	if _sniff_timer <= 0.0:
		_sniff_timer = SNIFF_GAP
		var found := _hidden_near(hero)
		if found != null:
			target = found
			state = State.SNIFF
			_barks = 0
			_stuck_time = 0.0
			_best_distance = INF


func _sniff(hero: Node2D, delta: float) -> void:
	if hero.global_position.distance_to(global_position) > LEASH:
		_give_up()
		return
	var buried := target is DigSpot
	var reach := DIG_REACH if buried else POINT_REACH
	var away := global_position.distance_to(target.global_position)
	if away <= reach or _blocked(away, delta):
		velocity = Vector2.ZERO
		_sprite.flip_h = target.global_position.x < global_position.x
		if buried and away <= POINT_REACH:
			state = State.DIG
			_state_time = DIG_TIME
			Sound.play(&"dig", 0.1)
		else:
			state = State.POINT
			_state_time = POINT_TIME
		return
	velocity = global_position.direction_to(target.global_position) * RUN_SPEED


func _point(hero: Node2D) -> void:
	velocity = Vector2.ZERO
	if hero.global_position.distance_to(global_position) > LEASH:
		_give_up()
		return
	if _state_time > 0.0:
		return
	if _barks >= BARKS:
		_ignored[target.get_instance_id()] = IGNORE_TIME
		_back_to_hero()
		return
	_barks += 1
	_state_time = BARK_GAP
	_bark_pose = 0.35
	Sound.play(&"bark", 0.08)
	# Something buried it could not reach: after the bark it tries again (the
	# hero may have walked round to the open side).
	if target is DigSpot:
		state = State.SNIFF
		_stuck_time = 0.0
		_best_distance = INF


func _dig() -> void:
	velocity = Vector2.ZERO
	if _state_time > 0.0:
		return
	var spot := target as DigSpot
	if spot != null:
		spot.dig_up()
	_bark_pose = 0.35
	Sound.play(&"bark", 0.05)
	_back_to_hero()


# The hero walked away: it lets the thing be for a while and follows, with a
# whimper.
func _give_up() -> void:
	if is_instance_valid(target):
		_ignored[target.get_instance_id()] = IGNORE_TIME
	Sound.play(&"whine", 0.1, -4.0)
	_back_to_hero()


func _back_to_hero() -> void:
	state = State.FOLLOW
	target = null
	_still_time = 0.0
	_stuck_time = 0.0
	_best_distance = INF
	_sniff_timer = SNIFF_GAP


# The nearest hidden thing close to the hero that it does not let be, or null.
func _hidden_near(hero: Node2D) -> Node2D:
	var nearest: Node2D = null
	var best := SNIFF_RANGE
	for group: StringName in [BURIED_GROUP, HIDDEN_GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var thing := node as Node2D
			if thing == null or _ignored.has(thing.get_instance_id()) or not _still_hidden(thing):
				continue
			var distance := thing.global_position.distance_to(hero.global_position)
			if distance < best:
				best = distance
				nearest = thing
	return nearest


func _still_hidden(thing: Node2D) -> bool:
	if not is_instance_valid(thing) or thing.is_queued_for_deletion():
		return false
	return thing.is_in_group(BURIED_GROUP) or thing.is_in_group(HIDDEN_GROUP)


# True once it has not got any closer for STUCK_TIME seconds.
func _blocked(distance: float, delta: float) -> bool:
	if distance < _best_distance - 2.0:
		_best_distance = distance
		_stuck_time = 0.0
		return false
	_stuck_time += delta
	return _stuck_time >= STUCK_TIME


func _forget_ignored(delta: float) -> void:
	for id: int in _ignored.keys():
		_ignored[id] -= delta
		if _ignored[id] <= 0.0:
			_ignored.erase(id)


func _animate(delta: float) -> void:
	match state:
		State.DIG:
			_sprite.frame = FRAME_DIG + int(_state_time / 0.12) % 2
		State.POINT:
			if _bark_pose > 0.0:
				_sprite.frame = FRAME_BARK
			else:
				_sprite.frame = FRAME_POINT if _barks == 0 else FRAME_SIT
		_:
			if velocity.length() > 1.0:
				_walked += get_real_velocity().length() * delta
				_sprite.frame = int(_walked / STRIDE) % 4
			elif _bark_pose > 0.0:
				_sprite.frame = FRAME_BARK
			else:
				_sprite.frame = FRAME_SIT if _still_time > SIT_AFTER else FRAME_STAND
