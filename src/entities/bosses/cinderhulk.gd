class_name Cinderhulk
extends Enemy
## The boss of the Ember Temple on Ember Isle: a giant of black basalt with
## lava for blood, guarding the Ember Sun Shard. It sleeps on one knee until
## the hero comes near or strikes it, then stomps after the hero. It raises
## a fist (a shadow marks where it falls) and smashes the floor: a ring of
## fire waves rolls out from the blow. Hide behind a pillar, or dash through
## a wave (a dashing hero cannot be hurt). Every few smashes it leans in and
## charges in a straight line. Each time a third of its health is gone it
## drops to one knee, panting, for a moment: strike hard then. Badly hurt,
## its rings hold more waves and it charges after every second smash.
## Beating it leaves a heart container and the Ember Sun Shard.
## Its picture has 6 frames, facing left: two of walking, fist raised, the
## smash, leaning into the charge, down on one knee.

enum State { ASLEEP, WALK, RAISE, SMASH, LEAN, CHARGE, KNEEL }

const RAISE_FRAME := 2
const SMASH_FRAME := 3
const CHARGE_FRAME := 4
const KNEEL_FRAME := 5
const WAVE_SCENE: PackedScene = preload("res://src/entities/projectiles/ground_wave.tscn")
const HEART_CONTAINER_SCENE: PackedScene = preload(
	"res://src/entities/pickups/heart_container.tscn"
)
const SHARD_SCENE: PackedScene = preload("res://src/entities/pickups/sun_shard.tscn")
const MARK_COLOR := Color(0.1, 0.05, 0.12, 0.45)
const EMBER_COLOR := Color(1.0, 0.55, 0.2)
## Where the fist lands, from its feet, towards the hero (pixels).
const FIST_REACH := 40.0

## A name that marks this boss as beaten in GameState.
@export var boss_id: StringName = &"cinderhulk"
## The id of the heart container it leaves behind.
@export var heart_id: StringName = &"cinderhulk_heart"
## The Sun Shard it guards (an item id of src/core/items.gd).
@export var shard_id: StringName = Items.EMBER_SHARD
## It wakes when the hero comes this close (pixels).
@export var wake_distance: float = 150.0
@export var walk_speed: float = 45.0
@export var charge_speed: float = 250.0
@export var walk_time: float = 1.6
@export var raise_time: float = 0.8
@export var smash_time: float = 0.9
@export var lean_time: float = 0.6
@export var max_charge_time: float = 1.5
@export var kneel_time: float = 2.6
## Fire waves in each ring, and in each ring once it is badly hurt.
@export var ring_waves: int = 6
@export var angry_ring_waves: int = 10
## It charges after this many smashes (after every second one, badly hurt).
@export var smashes_per_charge: int = 3

## What it is doing now (the tests read it).
var state: State = State.ASLEEP
## Rings of fire waves sent out so far (the tests read it).
var rings: int = 0

var _state_timer: float = 0.0
var _charge_direction: Vector2 = Vector2.LEFT
var _fist_spot: Vector2 = Vector2.ZERO
var _smashes: int = 0
## How many times it has dropped to its knee (once per third of its health).
var _kneels: int = 0
var _age: float = 0.0


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	_enter(State.ASLEEP)


## A blow wakes it; a third of its health gone sends it to one knee.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if not is_alive():
		return
	super.take_hit(damage, from_position, kind)
	if state == State.ASLEEP:
		_wake()
	elif state != State.KNEEL and health > 0 and _lost_thirds() > _kneels:
		_kneels = _lost_thirds()
		_enter(State.KNEEL)


## Wakes it now (the tests use it).
func wake() -> void:
	if state == State.ASLEEP:
		_wake()


## Raises its fist now, as it does after walking (the tests use it).
func start_smash() -> void:
	_enter(State.RAISE)


func is_harmful() -> bool:
	return super.is_harmful() and state != State.ASLEEP


func _move(delta: float) -> void:
	_state_timer -= delta
	var hero := find_player()
	match state:
		State.ASLEEP:
			velocity = Vector2.ZERO
			if hero != null and global_position.distance_to(hero.global_position) < wake_distance:
				_wake()
		State.WALK:
			velocity = Vector2.ZERO
			if hero != null:
				velocity = global_position.direction_to(hero.global_position) * walk_speed
			if _state_timer <= 0.0:
				_enter(State.RAISE)
		State.RAISE:
			velocity = Vector2.ZERO
			wind_up = 1.0 - clampf(_state_timer / raise_time, 0.0, 1.0)
			if hero != null:
				var toward := global_position.direction_to(hero.global_position)
				_fist_spot = position + toward * FIST_REACH
				_sprite.flip_h = toward.x > 0.0
			queue_redraw()
			if _state_timer <= 0.0:
				wind_up = 0.0
				_smash()
		State.SMASH:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_after_smash()
		State.LEAN:
			velocity = Vector2.ZERO
			wind_up = 1.0 - clampf(_state_timer / lean_time, 0.0, 1.0)
			if hero != null:
				_charge_direction = global_position.direction_to(hero.global_position)
			if _state_timer <= 0.0:
				wind_up = 0.0
				_enter(State.CHARGE)
		State.CHARGE:
			velocity = _charge_direction * charge_speed
		State.KNEEL:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_enter(State.WALK)
	move_and_slide()
	if state == State.CHARGE:
		if get_slide_collision_count() > 0:
			# Into a wall: the temple shakes and a ring of fire rolls out.
			if hero != null:
				hero.shake_camera(6.0, 0.3)
			_send_ring(position)
			_enter(State.WALK)
		elif _state_timer <= 0.0:
			_enter(State.WALK)
	if absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x > 0.0
	_show_frame(delta)


func _draw() -> void:
	if state != State.RAISE:
		return
	# The shadow of the fist, growing where it will fall.
	var spot := _fist_spot - position
	var size := 6.0 + 14.0 * wind_up
	draw_set_transform(spot, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, size, MARK_COLOR)
	draw_set_transform(Vector2.ZERO)


func _on_death() -> void:
	GameState.defeat_boss(boss_id)
	# An echo in the Champion's Trial (no Boss Id) leaves nothing behind.
	if boss_id == &"":
		return
	var heart := HEART_CONTAINER_SCENE.instantiate() as HeartContainer
	heart.position = position + Vector2(-32, 0)
	heart.pickup_id = heart_id
	get_parent().add_child.call_deferred(heart)
	var shard := SHARD_SCENE.instantiate() as SunShard
	shard.position = position + Vector2(32, 0)
	shard.item_id = shard_id
	get_parent().add_child.call_deferred(shard)


func _angry() -> bool:
	return health * 2 <= max_health


# How many thirds of its health are gone (0 to 2).
func _lost_thirds() -> int:
	return mini(int(float(max_health - health) * 3.0 / float(max_health)), 2)


func _wake() -> void:
	Sound.play(&"boss_stomp", 0.0)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(4.0, 0.3)
	_enter(State.WALK)


func _smash() -> void:
	_enter(State.SMASH)
	queue_redraw()
	_smashes += 1
	var hero := find_player()
	if hero != null:
		hero.shake_camera(5.0, 0.25)
	_send_ring(_fist_spot)


func _after_smash() -> void:
	var every := 2 if _angry() else smashes_per_charge
	if _smashes % every == 0:
		_enter(State.LEAN)
	else:
		_enter(State.WALK)


func _send_ring(spot: Vector2) -> void:
	rings += 1
	Sound.play(&"boss_stomp", 0.0)
	var count := angry_ring_waves if _angry() else ring_waves
	# Every other ring is turned half a step, so the gaps move.
	var turn := PI / count if rings % 2 == 0 else 0.0
	for i: int in count:
		var wave := WAVE_SCENE.instantiate() as EnemyShot
		wave.direction = Vector2.from_angle(turn + TAU * i / count)
		wave.position = spot + wave.direction * 12.0
		get_parent().add_child(wave)
	var sparks := Debris.new()
	sparks.color = EMBER_COLOR
	sparks.pieces = 14
	sparks.speed = 90.0
	sparks.lifetime = 0.6
	sparks.spread = Vector2(14, 6)
	sparks.position = spot
	get_parent().add_child(sparks)


func _show_frame(delta: float) -> void:
	_age += delta
	match state:
		State.WALK:
			_sprite.frame = int(_age * 4.0) % 2
		State.RAISE:
			_sprite.frame = RAISE_FRAME
		State.SMASH:
			_sprite.frame = SMASH_FRAME
		State.LEAN, State.CHARGE:
			_sprite.frame = CHARGE_FRAME
		State.ASLEEP, State.KNEEL:
			_sprite.frame = KNEEL_FRAME


func _enter(new_state: State) -> void:
	state = new_state
	match new_state:
		State.WALK:
			_state_timer = walk_time
		State.RAISE:
			_state_timer = raise_time
			Sound.play(&"boss_charge", 0.0)
		State.SMASH:
			_state_timer = smash_time
		State.LEAN:
			_state_timer = lean_time
			Sound.play(&"boss_charge", 0.0)
		State.CHARGE:
			_state_timer = max_charge_time
		State.KNEEL:
			_state_timer = kneel_time
			wind_up = 0.0
			velocity = Vector2.ZERO
			Sound.play(&"boss_stomp", 0.0)
	queue_redraw()
