class_name CaptainVex
extends Enemy
## Captain Vex Blackgale, leader of the Storm Corsairs, waiting on the roof
## of the keep of Blackgale Fort. Vex circles the hero, cutlass up, and
## parries every blow and arrow from the front (a clang and a shower of
## sparks). Then Vex raises the cutlass and slashes in a wide arc, or
## crouches and lunges across the roof. After a slash or a lunge Vex stands
## open for a moment: strike then. Or slip behind Vex (a dash helps): Vex is
## slow to turn round, and parries nothing from behind. A bomb always hurts.
## Each time a third of Vex's health is gone, Vex drops to one knee and
## whistles up two corsairs of the crew. Badly hurt, Vex follows every slash
## with a lunge. Beating Vex leaves a heart container and Vex's chart (a
## quest item: its X marks where the corsairs buried their hoard, which the
## hero's dog can then dig up on Coral Isle).
## The picture has 6 frames, facing left: two of walking, the cutlass
## raised, the slash, the lunge, down on one knee.

enum State { GUARD, RAISE, SLASH, CROUCH, LUNGE, OPEN, KNEEL }

const RAISE_FRAME := 2
const SLASH_FRAME := 3
const LUNGE_FRAME := 4
const KNEEL_FRAME := 5
const CREW_SCENE: PackedScene = preload("res://src/entities/enemies/corsair.tscn")
const HEART_CONTAINER_SCENE: PackedScene = preload(
	"res://src/entities/pickups/heart_container.tscn"
)
const CHART_SCENE: PackedScene = preload("res://src/entities/pickups/quest_item.tscn")
const CHART_PICTURE: Texture2D = preload("res://assets/sprites/items/corsair_chart.png")
const CHART_MESSAGE := (
	"CAPTAIN VEX'S CHART! A RED X MARKS\nTHE LITTLE ISLET EAST OF CORAL ISLE.\n"
	+ "YOUR DOG COULD DIG THERE."
)
## Where the chart falls, from where Vex fell.
const CHART_OFFSET := Vector2(28, 8)
const SPARK_COLOR := Color(1.0, 0.9, 0.55)
const SLASH_COLOR := Color(0.85, 0.95, 1.0, 0.9)
## How far the slash reaches in front of Vex, and how wide it is (pixels).
const SLASH_REACH := 38.0
const SLASH_RADIUS := 36.0
## Where the crew comes from: this far to each side of where Vex started.
const CREW_OFFSET := Vector2(176, 40)
## How long the hero must be behind Vex before Vex turns round (seconds).
const TURN_TIME := 0.4

## A name that marks this boss as beaten in GameState.
@export var boss_id: StringName = &"captain_vex"
## The id of the heart container Vex leaves behind.
@export var heart_id: StringName = &"captain_vex_heart"
## Set once the hero picks up the chart Vex leaves behind (its Item Flag).
@export var chart_flag: StringName = &"vex_chart"
@export var guard_speed: float = 60.0
@export var lunge_speed: float = 300.0
## How long Vex circles before attacking (seconds).
@export var guard_time: float = 1.8
@export var raise_time: float = 0.55
@export var slash_time: float = 0.3
@export var crouch_time: float = 0.5
@export var max_lunge_time: float = 0.55
## How long Vex stands open after a slash or a lunge.
@export var open_time: float = 1.0
@export var kneel_time: float = 2.2
## Hearts a slash costs the hero.
@export var slash_damage: int = 2
## Vex keeps about this far from the hero while circling (pixels).
@export var keep_distance: float = 70.0

## What Vex is doing now (the tests read it).
var state: State = State.GUARD
## Blows Vex has parried (the tests read it).
var parried: int = 0
## Slashes made so far (the tests read it).
var slashes: int = 0
## Crew Vex has called so far (the tests read it).
var crew_called: int = 0

var _state_timer: float = 0.0
var _lunge_direction: Vector2 = Vector2.LEFT
var _facing: float = -1.0
var _behind_time: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _attacks: int = 0
var _kneels: int = 0
var _age: float = 0.0
var _slash_area: HarmfulArea = null
var _slash_shape: CollisionShape2D = null


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		# Beaten already. A chart not picked up yet (or one from a game saved
		# before there was a chart) still lies where Vex fell.
		_leave_chart(position)
		queue_free()
		return
	_home = position
	_slash_area = HarmfulArea.new()
	_slash_area.name = "Slash"
	_slash_area.collision_layer = 16
	_slash_area.collision_mask = 0
	_slash_area.monitoring = false
	_slash_area.damage = slash_damage
	_slash_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = SLASH_RADIUS
	_slash_shape.shape = circle
	_slash_shape.disabled = true
	_slash_area.add_child(_slash_shape)
	add_child(_slash_area)
	_enter(State.GUARD)


## From the front, while on guard, Vex parries sword, arrow and batted shot.
## A third of Vex's health gone sends Vex to one knee to call the crew.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if not is_alive():
		return
	if kind != &"bomb" and is_guarding() and _from_front(from_position):
		_parry(from_position)
		return
	super.take_hit(damage, from_position, kind)
	if state != State.KNEEL and health > 0 and _lost_thirds() > _kneels:
		_kneels = _lost_thirds()
		_enter(State.KNEEL)


## True while Vex parries blows from the front.
func is_guarding() -> bool:
	return state in [State.GUARD, State.RAISE, State.CROUCH]


## Which way Vex faces: -1 left, 1 right (the tests read it).
func facing() -> float:
	return _facing


## Raises the cutlass now, as after circling (the tests use it).
func start_slash() -> void:
	_enter(State.RAISE)


## Crouches for a lunge now (the tests use it).
func start_lunge() -> void:
	_enter(State.CROUCH)


func _move(delta: float) -> void:
	_state_timer -= delta
	var hero := find_player()
	var toward := Vector2.ZERO
	if hero != null:
		toward = global_position.direction_to(hero.global_position)
	match state:
		State.GUARD:
			velocity = Vector2.ZERO
			if hero != null:
				_turn_to(toward.x, delta)
				var gap := global_position.distance_to(hero.global_position)
				# Step in or back to the right distance, and sidle round.
				var push := clampf((gap - keep_distance) / 40.0, -1.0, 1.0)
				var side := toward.orthogonal() * (0.6 if _kneels % 2 == 0 else -0.6)
				velocity = (toward * push + side).normalized() * guard_speed
			if _state_timer <= 0.0:
				_attack()
		State.RAISE:
			velocity = Vector2.ZERO
			wind_up = 1.0 - clampf(_state_timer / raise_time, 0.0, 1.0)
			_turn_to(toward.x, delta)
			if _state_timer <= 0.0:
				wind_up = 0.0
				_slash()
		State.SLASH:
			velocity = Vector2(_facing, 0) * 40.0
			if _state_timer <= 0.0:
				_slash_shape.set_deferred(&"disabled", true)
				if _angry():
					_enter(State.CROUCH)
				else:
					_enter(State.OPEN)
		State.CROUCH:
			velocity = Vector2.ZERO
			wind_up = 1.0 - clampf(_state_timer / crouch_time, 0.0, 1.0)
			if hero != null:
				_lunge_direction = toward
				_face(toward.x)
			if _state_timer <= 0.0:
				wind_up = 0.0
				Sound.play(&"heavy_swing", 0.05)
				_enter(State.LUNGE)
		State.LUNGE:
			velocity = _lunge_direction * lunge_speed
		State.OPEN, State.KNEEL:
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _state_timer <= 0.0:
				_enter(State.GUARD)
	move_and_slide()
	if state == State.LUNGE and (get_slide_collision_count() > 0 or _state_timer <= 0.0):
		_enter(State.OPEN)
	_show_frame(delta)
	queue_redraw()


func _draw() -> void:
	if state != State.SLASH:
		return
	# The sweep of the cutlass: a bright crescent in front of Vex.
	var done := 1.0 - clampf(_state_timer / slash_time, 0.0, 1.0)
	var centre := Vector2(_facing * SLASH_REACH * 0.5, -34)
	var start := -PI / 2.0 if _facing > 0.0 else PI * 1.5
	var sweep := PI * _facing * minf(done * 2.5, 1.0)
	var colour := SLASH_COLOR
	colour.a *= 1.0 - done * 0.7
	draw_arc(centre, SLASH_RADIUS, start, start + sweep, 16, colour, 4.0)
	draw_arc(centre, SLASH_RADIUS - 5.0, start, start + sweep, 16, Color(colour, 0.4), 2.0)


func _on_death() -> void:
	_slash_shape.set_deferred(&"disabled", true)
	GameState.defeat_boss(boss_id)
	# An echo in the Champion's Trial (no Boss Id) leaves nothing behind.
	if boss_id == &"":
		return
	var heart := HEART_CONTAINER_SCENE.instantiate() as HeartContainer
	heart.position = position + Vector2(0, 8)
	heart.pickup_id = heart_id
	get_parent().add_child.call_deferred(heart)
	_leave_chart(position)


# Leaves Vex's chart near spot, unless the hero has it already.
func _leave_chart(spot: Vector2) -> void:
	if chart_flag == &"" or GameState.has_flag(chart_flag):
		return
	var chart := CHART_SCENE.instantiate() as QuestItem
	chart.item_flag = chart_flag
	chart.picture = CHART_PICTURE
	chart.message = CHART_MESSAGE
	chart.position = spot + CHART_OFFSET
	get_parent().add_child.call_deferred(chart)


func _angry() -> bool:
	return health * 2 <= max_health


# How many thirds of Vex's health are gone (0 to 2).
func _lost_thirds() -> int:
	return mini(int(float(max_health - health) * 3.0 / float(max_health)), 2)


func _from_front(from_position: Vector2) -> bool:
	var side := from_position.x - global_position.x
	return side * _facing >= -4.0


# Turns round to x only once the hero has been behind for TURN_TIME.
func _turn_to(x: float, delta: float) -> void:
	if x * _facing >= 0.0 or absf(x) <= 0.05:
		_behind_time = 0.0
		return
	_behind_time += delta
	if _behind_time >= TURN_TIME:
		_behind_time = 0.0
		_face(x)


func _face(x: float) -> void:
	if absf(x) > 0.05:
		_facing = signf(x)
	_sprite.flip_h = _facing > 0.0


func _parry(from_position: Vector2) -> void:
	parried += 1
	Sound.play(&"shield_block", 0.1)
	var sparks := Debris.new()
	sparks.color = SPARK_COLOR
	sparks.pieces = 8
	sparks.speed = 110.0
	sparks.lifetime = 0.3
	sparks.spread = Vector2(4, 4)
	sparks.position = position + Vector2(_facing * 18.0, -40)
	get_parent().add_child(sparks)
	_face(from_position.x - global_position.x)
	# Three blows parried in a row: Vex answers at once.
	if state == State.GUARD and parried % 3 == 0:
		_enter(State.RAISE)


func _attack() -> void:
	_attacks += 1
	if _attacks % 3 == 0:
		_enter(State.CROUCH)
	else:
		_enter(State.RAISE)


func _slash() -> void:
	slashes += 1
	_enter(State.SLASH)
	_slash_area.position = Vector2(_facing * SLASH_REACH, -34)
	_slash_shape.set_deferred(&"disabled", false)
	Sound.play(&"heavy_swing", 0.05)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(2.0, 0.15)


func _call_crew() -> void:
	Sound.play(&"boss_roar", 0.0, -4.0, 1.3)
	GameState.show_message("ALL HANDS! CREW, TO ME!")
	for side: float in [-1.0, 1.0]:
		var mate := CREW_SCENE.instantiate() as Enemy
		mate.position = _home + Vector2(CREW_OFFSET.x * side, CREW_OFFSET.y)
		mate.heart_drop_chance = 0.8
		get_parent().add_child.call_deferred(mate)
		crew_called += 1


func _show_frame(delta: float) -> void:
	_age += delta
	match state:
		State.GUARD:
			_sprite.frame = int(_age * 5.0) % 2 if velocity.length() > 5.0 else 0
		State.RAISE:
			_sprite.frame = RAISE_FRAME
		State.SLASH:
			_sprite.frame = SLASH_FRAME
		State.CROUCH, State.LUNGE:
			_sprite.frame = LUNGE_FRAME
		State.OPEN:
			_sprite.frame = 0
		State.KNEEL:
			_sprite.frame = KNEEL_FRAME


func _enter(new_state: State) -> void:
	state = new_state
	match new_state:
		State.GUARD:
			_state_timer = guard_time * (0.6 if _angry() else 1.0)
		State.RAISE:
			_state_timer = raise_time
			Sound.play(&"boss_charge", 0.05, -4.0)
		State.SLASH:
			_state_timer = slash_time
		State.CROUCH:
			_state_timer = crouch_time
			Sound.play(&"boss_charge", 0.05, -4.0)
		State.LUNGE:
			_state_timer = max_lunge_time
		State.OPEN:
			_state_timer = open_time
		State.KNEEL:
			_state_timer = kneel_time
			wind_up = 0.0
			velocity = Vector2.ZERO
			_slash_shape.set_deferred(&"disabled", true)
			_call_crew()
