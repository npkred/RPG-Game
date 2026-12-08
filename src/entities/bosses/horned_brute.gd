class_name HornedBrute
extends Enemy
## The boss of the alien lair. Walks towards the hero, stops to stamp, then
## charges in a straight line. Charging into a wall leaves it dizzy for a
## moment: the best time to strike. Below half health it also fires a ring of
## orbs after each charge.
## Its picture has 4 frames: two walking, head down (winding up and
## charging), and dizzy.

enum State { WALK, WIND_UP, CHARGE, DIZZY }

const HEAD_DOWN_FRAME := 2
const DIZZY_FRAME := 3

const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
const HEART_CONTAINER_SCENE: PackedScene = preload(
	"res://src/entities/pickups/heart_container.tscn"
)

## A name that marks this boss as beaten in GameState. Empty for a boss of
## the Champion's Trial: it is not remembered and leaves no heart container.
@export var boss_id: StringName = &"horned_brute"
@export var walk_speed: float = 60.0
@export var charge_speed: float = 300.0
@export var walk_time: float = 2.0
@export var wind_up_time: float = 0.6
@export var max_charge_time: float = 1.4
@export var dizzy_time: float = 1.4
@export var ring_shots: int = 8

var state: State = State.WALK
var _state_timer: float = 0.0
var _charge_direction: Vector2 = Vector2.RIGHT
var _age: float = 0.0


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	_enter(State.WALK)


func _move(delta: float) -> void:
	_state_timer -= delta
	var player := find_player()
	match state:
		State.WALK:
			if player != null:
				velocity = global_position.direction_to(player.global_position) * walk_speed
			if _state_timer <= 0.0:
				_enter(State.WIND_UP)
		State.WIND_UP:
			velocity = Vector2.ZERO
			_sprite.position.x = roundf(sin(_state_timer * 60.0) * 2.0)
			if player != null:
				_charge_direction = global_position.direction_to(player.global_position)
			if _state_timer <= 0.0:
				_sprite.position.x = 0.0
				_enter(State.CHARGE)
		State.CHARGE:
			velocity = _charge_direction * charge_speed
		State.DIZZY:
			velocity = Vector2.ZERO
			_sprite.rotation = sin(_state_timer * 12.0) * 0.15
			if _state_timer <= 0.0:
				_sprite.rotation = 0.0
				if health * 2 <= max_health:
					_fire_ring()
				_enter(State.WALK)
	move_and_slide()
	if state == State.CHARGE and (get_slide_collision_count() > 0 or _state_timer <= 0.0):
		_enter(State.DIZZY)
	if velocity.x != 0.0:
		_sprite.flip_h = velocity.x < 0.0
	_show_frame(delta)


func _show_frame(delta: float) -> void:
	_age += delta
	match state:
		State.WALK:
			_sprite.frame = int(_age * 5.0) % 2
		State.WIND_UP, State.CHARGE:
			_sprite.frame = HEAD_DOWN_FRAME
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
			Sound.play(&"boss_stomp", 0.0)


func _fire_ring() -> void:
	for i: int in ring_shots:
		var shot := SHOT_SCENE.instantiate() as EnemyShot
		shot.direction = Vector2.from_angle(TAU * i / ring_shots)
		shot.position = position + Vector2(0, -46)
		get_parent().add_child(shot)
	Sound.play(&"orb_fire", 0.0)


func _on_death() -> void:
	GameState.defeat_boss(boss_id)
	if boss_id == &"":
		return
	var heart := HEART_CONTAINER_SCENE.instantiate() as HeartContainer
	heart.position = position
	heart.pickup_id = &"lair_boss_heart"
	get_parent().add_child.call_deferred(heart)
