class_name BurrowerQueen
extends Enemy
## The mini-boss of the hollow north of the woods: the queen of the alien
## burrowers. Like her brood she tunnels under the ground, where she is only a
## big heap of dirt that cannot be hit and does not hurt. Near the hero she
## bursts out and stays up for a while: then she can be struck, and hits do
## not send her back down. On most visits she spits a fan of globs (a wider
## fan, twice, once she is badly hurt); on every other visit she calls small
## burrowers out of the ground instead. Beating her leaves a heart container.

enum State { BURIED, RISING, UP, SINKING }

const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
const BURROWER_SCENE: PackedScene = preload("res://src/entities/enemies/alien_burrower.tscn")
const HEART_CONTAINER_SCENE: PackedScene = preload(
	"res://src/entities/pickups/heart_container.tscn"
)
## Where the globs come from: her mouth, from her feet.
const MOUTH := Vector2(0, -68)
## The collision layer she is on while she is out of the ground (enemies).
const OUT_LAYER := 4
const DIRT_COLOR := Color(0.47, 0.33, 0.21)
## Angle between two globs of a fan (radians).
const FAN_STEP := 0.32

## A name that marks this boss as beaten in GameState. Empty for a boss of
## the Champion's Trial: it is not remembered and leaves no heart container.
@export var boss_id: StringName = &"burrower_queen"
## The id of the heart container she leaves behind.
@export var heart_id: StringName = &"hollow_boss_heart"
## How fast she tunnels towards the hero (pixels per second).
@export var tunnel_speed: float = 95.0
## She stops tunnelling this close to the hero, so she never comes up under them.
@export var keep_away: float = 84.0
## Seconds at least spent underground between two visits.
@export var buried_time: float = 1.3
## After this many seconds underground she comes up wherever she is.
@export var max_buried_time: float = 4.0
## Seconds she stays up.
@export var up_time: float = 2.6
## Seconds she takes to rise out of the ground or sink into it.
@export var dig_time: float = 0.45
@export var shot_speed: float = 150.0
## Small burrowers she calls on one visit...
@export var brood_per_call: int = 2
## ...but never more than this many at the same time.
@export var max_brood: int = 3
## After this many hits in one visit she dives back down early.
@export var hits_to_dive: int = 5

## What she is doing now (the tests read it).
var state: State = State.BURIED
## Fans of globs spat so far (the tests read it).
var fans_fired: int = 0
## Small burrowers called so far (the tests read it).
var brood_called: int = 0

var _timer: float = 0.0
var _buried_for: float = 0.0
var _visits: int = 0
var _hits_this_visit: int = 0
# True on a visit when she calls her brood (instead of her first fan).
var _brood_visit: bool = false
# Moments of this visit (seconds left on the timer) when she acts, and whether
# she already did.
var _actions: Array[float] = []
var _brood: Array[AlienBurrower] = []
var _wobble: float = 0.0
var _room: Room = null


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	_room = Room.find_room(self)
	_set_state(State.BURIED)


func _move(delta: float) -> void:
	_timer -= delta
	velocity = Vector2.ZERO
	match state:
		State.BURIED:
			_tunnel(delta)
		State.RISING:
			if _timer <= 0.0:
				_set_state(State.UP)
		State.UP:
			_be_up()
		State.SINKING:
			if _timer <= 0.0:
				_set_state(State.BURIED)


## Nothing can hit her while she is under the ground.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if state == State.BURIED:
		return
	super.take_hit(damage, from_position, kind)


## Touching the heap of dirt does not hurt.
func is_harmful() -> bool:
	return super.is_harmful() and state != State.BURIED


## Makes her come up now, wherever she is (the tests use it).
func surface() -> void:
	if state == State.BURIED:
		_set_state(State.RISING)


## The small burrowers she called that are still alive.
func brood() -> Array[AlienBurrower]:
	var alive: Array[AlienBurrower] = []
	for worm: AlienBurrower in _brood:
		if is_instance_valid(worm) and worm.is_alive():
			alive.append(worm)
	_brood = alive
	return alive


func _on_hit(_kind: StringName) -> void:
	_hits_this_visit += 1
	if state == State.UP and _hits_this_visit >= hits_to_dive:
		_set_state(State.SINKING)


func _on_death() -> void:
	GameState.defeat_boss(boss_id)
	if boss_id != &"":
		var heart := HEART_CONTAINER_SCENE.instantiate() as HeartContainer
		heart.position = position
		heart.pickup_id = heart_id
		get_parent().add_child.call_deferred(heart)
	# Her brood falls with her.
	for worm: AlienBurrower in brood():
		worm.die()


func _tunnel(delta: float) -> void:
	_buried_for += delta
	var hero := find_player()
	if hero != null:
		var to_hero := hero.global_position - global_position
		var distance := to_hero.length()
		if distance > keep_away:
			velocity = to_hero / distance * tunnel_speed
		var close := distance <= keep_away + 8.0 or _buried_for >= max_buried_time
		if _timer <= 0.0 and close and _can_surface():
			_set_state(State.RISING)
			return
	move_and_slide()
	# The heap of dirt shivers while it moves.
	_wobble += delta
	var moving := velocity.length() > 1.0
	_sprite.position.x = roundf(sin(_wobble * 20.0) * 1.5) if moving else 0.0


func _be_up() -> void:
	var acting := false
	for moment: float in _actions:
		if absf(_timer - moment) < 0.3:
			acting = true
	_sprite.frame = 3 if acting else 2
	if not _actions.is_empty() and _timer <= _actions[0]:
		_actions.remove_at(0)
		if _brood_visit:
			_brood_visit = false
			_call_brood()
		else:
			_spit_fan()
	if _timer <= 0.0:
		_set_state(State.SINKING)


# Not in water or lava.
func _can_surface() -> bool:
	if _room == null:
		return true
	return not _room.is_water_at(global_position) and not _room.is_hazard_at(global_position)


func _set_state(next: State) -> void:
	state = next
	_sprite.position.x = 0.0
	match next:
		State.BURIED:
			_timer = buried_time
			_buried_for = 0.0
			collision_layer = 0
			_sprite.frame = 0
		State.RISING:
			_timer = dig_time
			collision_layer = OUT_LAYER
			_sprite.frame = 1
			_kick_up_dirt()
		State.UP:
			_timer = up_time
			_visits += 1
			_hits_this_visit = 0
			_brood_visit = _visits % 2 == 0 and brood().size() < max_brood
			_sprite.frame = 2
			# Badly hurt, she spits twice per visit.
			_actions = [up_time * 0.6]
			if health * 2 <= max_health:
				_actions = [up_time * 0.75, up_time * 0.35]
		State.SINKING:
			_timer = dig_time
			_sprite.frame = 1
			_kick_up_dirt()


func _spit_fan() -> void:
	var hero := find_player()
	if hero == null:
		return
	var aim := (global_position + MOUTH).direction_to(hero.global_position + Vector2(0, -20))
	var count := 5 if health * 2 <= max_health else 3
	for i: int in count:
		var shot := SHOT_SCENE.instantiate() as EnemyShot
		shot.direction = aim.rotated((i - (count - 1) / 2.0) * FAN_STEP)
		shot.speed = shot_speed
		shot.position = position + MOUTH + shot.direction * 12.0
		get_parent().add_child(shot)
	Sound.play(&"orb_fire", 0.1)
	fans_fired += 1


func _call_brood() -> void:
	Sound.play(&"boss_roar", 0.1, -6.0)
	var room_left := max_brood - brood().size()
	for i: int in mini(brood_per_call, room_left):
		var worm := BURROWER_SCENE.instantiate() as AlienBurrower
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := floorf(i / 2.0)
		worm.position = position + Vector2(side * 56.0, 24.0 * row)
		get_parent().add_child(worm)
		_brood.append(worm)
		brood_called += 1


func _kick_up_dirt() -> void:
	Sound.play(&"burrow", 0.1)
	var dirt := Debris.new()
	dirt.color = DIRT_COLOR
	dirt.pieces = 14
	dirt.speed = 120.0
	dirt.lifetime = 0.55
	dirt.spread = Vector2(22, 5)
	dirt.position = position + Vector2(0, -6)
	get_parent().add_child(dirt)
