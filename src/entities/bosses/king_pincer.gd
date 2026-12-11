class_name KingPincer
extends Enemy
## The boss of the Tide Temple on Coral Isle: a giant crowned crab that
## guards the Tide Sun Shard. It scuttles after the hero, then crouches low,
## shaking, and charges in a straight line. While it stands guard its shell
## is too hard for sword and arrow: blows clang off (a bomb still hurts).
## Charging into a wall or a pillar leaves it dizzy for a moment, its soft
## belly open: strike then. Badly hurt, it charges faster and blows a ring of bubbles
## every time it gets back up.
## Beating it leaves a heart container and the Tide Sun Shard.
## Its picture has 4 frames, facing left: two of walking, crouched for the
## charge, dizzy.

enum State { WALK, WIND_UP, CHARGE, DIZZY }

const CROUCH_FRAME := 2
const DIZZY_FRAME := 3
const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
const HEART_CONTAINER_SCENE: PackedScene = preload(
	"res://src/entities/pickups/heart_container.tscn"
)
const SHARD_SCENE: PackedScene = preload("res://src/entities/pickups/sun_shard.tscn")
const CLANG_COLOR := Color(0.85, 0.92, 1.0)

## A name that marks this boss as beaten in GameState.
@export var boss_id: StringName = &"king_pincer"
## The id of the heart container it leaves behind.
@export var heart_id: StringName = &"king_pincer_heart"
## The Sun Shard it guards (an item id of src/core/items.gd).
@export var shard_id: StringName = Items.TIDE_SHARD
@export var walk_speed: float = 55.0
@export var charge_speed: float = 280.0
## Badly hurt (half its health or less), it charges this much faster.
@export var angry_charge_factor: float = 1.3
@export var walk_time: float = 2.2
@export var wind_up_time: float = 0.7
@export var max_charge_time: float = 1.6
@export var dizzy_time: float = 1.8
@export var ring_shots: int = 10
@export var shot_speed: float = 120.0

## What it is doing now (the tests read it).
var state: State = State.WALK
## Blows that clanged off its shell so far (the tests read it).
var clanged: int = 0

var _state_timer: float = 0.0
var _charge_direction: Vector2 = Vector2.LEFT
var _age: float = 0.0


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	_enter(State.WALK)


## Only a dizzy King Pincer (or a bomb) can be hurt.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if not is_harmful():
		return
	if state != State.DIZZY and kind != &"bomb":
		clanged += 1
		_flash_timer = 0.06
		Sound.play(&"armor_clang", 0.1)
		FloatText.spawn(self, body_centre() + Vector2(0, -30), "CLANG!", CLANG_COLOR)
		return
	super.take_hit(damage, from_position, kind)


## Makes it dizzy now, as after a charge into a wall (the tests use it).
func stun() -> void:
	_enter(State.DIZZY)


func _move(delta: float) -> void:
	_state_timer -= delta
	var hero := find_player()
	match state:
		State.WALK:
			velocity = Vector2.ZERO
			if hero != null:
				velocity = global_position.direction_to(hero.global_position) * walk_speed
			if _state_timer <= 0.0:
				_enter(State.WIND_UP)
		State.WIND_UP:
			velocity = Vector2.ZERO
			wind_up = 1.0 - clampf(_state_timer / wind_up_time, 0.0, 1.0)
			if hero != null:
				_charge_direction = global_position.direction_to(hero.global_position)
			if _state_timer <= 0.0:
				wind_up = 0.0
				_enter(State.CHARGE)
		State.CHARGE:
			var speed := charge_speed * (angry_charge_factor if _angry() else 1.0)
			velocity = _charge_direction * speed
		State.DIZZY:
			velocity = Vector2.ZERO
			_sprite.rotation = sin(_state_timer * 12.0) * 0.12
			if _state_timer <= 0.0:
				_sprite.rotation = 0.0
				if _angry():
					_blow_bubbles()
				_enter(State.WALK)
	move_and_slide()
	if state == State.CHARGE:
		if get_slide_collision_count() > 0:
			# Into a wall: the shell rings, and the crab is dizzy for a moment.
			if hero != null:
				hero.shake_camera(5.0, 0.25)
			_enter(State.DIZZY)
		elif _state_timer <= 0.0:
			_enter(State.WALK)
	if absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x > 0.0
	_show_frame(delta)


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


func _show_frame(delta: float) -> void:
	_age += delta
	match state:
		State.WALK:
			_sprite.frame = int(_age * 6.0) % 2
		State.WIND_UP, State.CHARGE:
			_sprite.frame = CROUCH_FRAME
		State.DIZZY:
			_sprite.frame = DIZZY_FRAME


func _enter(new_state: State) -> void:
	state = new_state
	match new_state:
		State.WALK:
			_state_timer = walk_time
		State.WIND_UP:
			_state_timer = wind_up_time
			Sound.play(&"boss_charge", 0.0)
		State.CHARGE:
			_state_timer = max_charge_time
		State.DIZZY:
			_state_timer = dizzy_time
			velocity = Vector2.ZERO
			Sound.play(&"boss_stomp", 0.0)


func _blow_bubbles() -> void:
	for i: int in ring_shots:
		var shot := SHOT_SCENE.instantiate() as EnemyShot
		shot.direction = Vector2.from_angle(TAU * i / ring_shots)
		shot.speed = shot_speed
		shot.position = position + Vector2(0, -40)
		get_parent().add_child(shot)
	Sound.play(&"orb_fire", 0.0)
