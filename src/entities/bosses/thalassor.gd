class_name Thalassor
extends Enemy
## Thalassor the Tidewyrm, the storm serpent and the last boss, coiled in the
## whirlpool at the Eye of the Storm. It sleeps under the water until the
## hero comes near, then rises. While its eye is shut its scales turn every
## blow (CLANG!); a bomb still hurts. It opens its eye to spit a fan of water
## orbs: strike then, or bat an orb back with the sword, which leaves it
## reeling, eye open. It raises its head (a shadow grows where it aims), then
## crashes down across the water onto the rock, and lies there dazed, eye
## open: strike hard. It also calls lightning: bright rings on the ground show
## where the bolts will fall (src/entities/projectiles/storm_bolt.gd). Each
## time a third of its health is gone it dives under the whirlpool and storm
## gulls come screeching. Beating it breaks the storm and wins the game
## (src/main/game.gd).
## The picture has 2 frames, facing left: guarded with the eye shut, open with
## the eye open and the jaws wide.

enum State { SUBMERGED, RISE, GUARD, SPIT, STORM, AIM, STRIKE, DAZED, RETURN, REEL, DIVE }

const SHUT_FRAME := 0
const OPEN_FRAME := 1
const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/water_orb.tscn")
const GULL_SCENE: PackedScene = preload("res://src/entities/enemies/gull.tscn")
const CLANG_COLOR := Color(0.75, 0.9, 1.0)
const MARK_COLOR := Color(0.05, 0.08, 0.2, 0.45)
const SPRAY_COLOR := Color(0.8, 0.92, 1.0)
const SWIRL_COLOR := Color(0.85, 0.95, 1.0)
## The attacks in turn, round and round.
const ATTACKS: Array[State] = [State.SPIT, State.AIM, State.STORM, State.AIM]
## How far the sprite sinks below the water while it is under (pixels).
const SINK_DEPTH := 70.0
## Where the gulls come from: this far to each side of the whirlpool.
const GULL_OFFSET := Vector2(170, -60)
## How far round the spot its crashing head hurts (pixels).
const STRIKE_RADIUS := 46.0

## A name that marks this boss as beaten in GameState.
@export var boss_id: StringName = &"thalassor"
## It rises when the hero comes this close (pixels).
@export var wake_distance: float = 230.0
@export var rise_time: float = 1.2
@export var guard_time: float = 1.6
## How long it holds its jaws open before the orbs fly, and after.
@export var spit_wind: float = 0.5
@export var spit_time: float = 1.1
## Water orbs in each fan, and in each fan once it is badly hurt.
@export var spit_orbs: int = 5
@export var angry_spit_orbs: int = 7
@export var orb_speed: float = 120.0
@export var aim_time: float = 0.9
@export var strike_speed: float = 420.0
## How far from the whirlpool its head can reach (pixels).
@export var strike_reach: float = 300.0
## Hearts its crashing head costs the hero.
@export var strike_damage: int = 2
@export var dazed_time: float = 1.8
@export var return_speed: float = 170.0
## Lightning bolts it calls each time, and once it is badly hurt.
@export var storm_bolts: int = 3
@export var angry_storm_bolts: int = 5
@export var storm_time: float = 1.5
## How long a batted orb leaves it reeling, eye open.
@export var reel_time: float = 1.6
## How long it stays under the whirlpool after each third of its health.
@export var dive_time: float = 5.0

## What it is doing now (the tests read it).
var state: State = State.SUBMERGED
## Blows that clanged off its scales so far (the tests read it).
var clanged: int = 0
## Fans of orbs, strikes and storms so far (the tests read them).
var fans: int = 0
var strikes: int = 0
var storms: int = 0
## Gulls called so far (the tests read it).
var gulls_called: int = 0

var _state_timer: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _target: Vector2 = Vector2.ZERO
var _attacks: int = 0
var _dives: int = 0
var _age: float = 0.0
var _sink: float = 1.0
# One fan of orbs for each SPIT begun.
var _spits_started: int = 0
var _strike_area: HarmfulArea = null
var _strike_shape: CollisionShape2D = null


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		# Beaten already: gone before it can stir.
		set_physics_process(false)
		queue_free()
		return
	_home = position
	_strike_area = HarmfulArea.new()
	_strike_area.name = "Strike"
	_strike_area.collision_layer = 16
	_strike_area.collision_mask = 0
	_strike_area.monitoring = false
	_strike_area.damage = strike_damage
	_strike_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = STRIKE_RADIUS
	_strike_shape.shape = circle
	_strike_shape.disabled = true
	_strike_area.position = Vector2(0, -12)
	_strike_area.add_child(_strike_shape)
	add_child(_strike_area)
	_enter(State.SUBMERGED)


## Its scales turn every blow while its eye is shut; a bomb still hurts. A
## batted orb always hurts and leaves it reeling, eye open. Under the water
## nothing reaches it. A third of its health gone sends it diving.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if not is_alive() or state in [State.SUBMERGED, State.RISE, State.DIVE]:
		return
	if kind == &"orb":
		# Its own orb, batted back: it reels, eye open, and the orb hurts.
		_enter(State.REEL)
	elif not is_eye_open() and kind != &"bomb":
		clanged += 1
		_flash_timer = 0.06
		Sound.play(&"armor_clang", 0.1)
		FloatText.spawn(self, body_centre() + Vector2(0, -40), "CLANG!", CLANG_COLOR)
		return
	super.take_hit(damage, from_position, kind)
	if health > 0 and _lost_thirds() > _dives:
		_dives = _lost_thirds()
		_enter(State.DIVE)


## True while its eye is open: then blows hurt it.
func is_eye_open() -> bool:
	return state in [State.SPIT, State.DAZED, State.REEL]


## True while it still sleeps under the whirlpool: the boss bar (and its
## title card) wait until it rises.
func is_asleep() -> bool:
	return state == State.SUBMERGED


## True while its eye is shut: the boss bar wears a pale frame then.
func is_shielded() -> bool:
	return not is_eye_open()


func is_harmful() -> bool:
	return (
		super.is_harmful()
		and not state in [State.SUBMERGED, State.RISE, State.DAZED, State.REEL, State.DIVE]
	)


## Rises out of the whirlpool now (the tests use it).
func wake() -> void:
	if state == State.SUBMERGED:
		_enter(State.RISE)


## Starts one attack now: SPIT, AIM (the strike) or STORM (the tests use it).
func start_attack(attack: State) -> void:
	_enter(attack)


func _move(delta: float) -> void:
	_state_timer -= delta
	_age += delta
	var hero := find_player()
	velocity = Vector2.ZERO
	match state:
		State.SUBMERGED:
			if hero != null and global_position.distance_to(hero.global_position) < wake_distance:
				_enter(State.RISE)
		State.RISE:
			_sink = clampf(_state_timer / rise_time, 0.0, 1.0)
			if _state_timer <= 0.0:
				_enter(State.GUARD)
		State.GUARD:
			if hero != null:
				_sprite.flip_h = hero.global_position.x > global_position.x
			if _state_timer <= 0.0:
				_attacks += 1
				_enter(ATTACKS[(_attacks - 1) % ATTACKS.size()])
		State.SPIT:
			wind_up = clampf(1.0 - (_state_timer - (spit_time - spit_wind)) / spit_wind, 0.0, 1.0)
			if wind_up >= 1.0 and fans < _spits_started:
				wind_up = 0.0
				_spit(hero)
			if _state_timer <= 0.0:
				wind_up = 0.0
				_enter(State.GUARD)
		State.STORM:
			if _state_timer <= 0.0:
				_enter(State.GUARD)
		State.AIM:
			wind_up = 1.0 - clampf(_state_timer / aim_time, 0.0, 1.0)
			if hero != null:
				var reach := (hero.global_position - global_position).limit_length(strike_reach)
				_target = _home + reach
				_sprite.flip_h = _target.x > global_position.x
			if _state_timer <= 0.0:
				wind_up = 0.0
				_enter(State.STRIKE)
		State.STRIKE:
			velocity = global_position.direction_to(_target) * strike_speed
			if position.distance_to(_target) <= strike_speed * delta or _state_timer <= 0.0:
				velocity = Vector2.ZERO
				position = _target
				_crash()
		State.DAZED:
			if _state_timer <= 0.0:
				_enter(State.RETURN)
			elif _state_timer < dazed_time - 0.15:
				_strike_shape.set_deferred(&"disabled", true)
		State.RETURN:
			velocity = global_position.direction_to(_home) * return_speed
			if position.distance_to(_home) <= return_speed * delta:
				velocity = Vector2.ZERO
				position = _home
				_enter(State.GUARD)
		State.REEL:
			if _state_timer <= 0.0:
				# Knocked off its strike, it swims home first.
				var home := position.distance_to(_home) < 4.0
				_enter(State.GUARD if home else State.RETURN)
		State.DIVE:
			_sink = clampf(1.0 - (_state_timer - (dive_time - 0.8)) / 0.8, 0.0, 1.0)
			if _state_timer <= 0.0:
				_enter(State.RISE)
	move_and_slide()
	_show_frame()
	queue_redraw()


func _draw() -> void:
	# The whirlpool round its home: white arcs turning round and round.
	var middle := _home - position
	draw_set_transform(middle, 0.0, Vector2(1.0, 0.45))
	for ring: int in 4:
		var radius := 26.0 + 22.0 * ring
		var start := _age * (2.4 - 0.4 * ring) + ring * 1.3
		var colour := Color(SWIRL_COLOR, 0.5 - 0.08 * ring)
		draw_arc(Vector2.ZERO, radius, start, start + 2.2, 14, colour, 2.0)
		draw_arc(Vector2.ZERO, radius, start + PI, start + PI + 2.2, 14, colour, 2.0)
	draw_set_transform(Vector2.ZERO)
	if state == State.AIM:
		# Its shadow, growing where the head will crash down.
		var spot := _target - position
		draw_set_transform(spot, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 10.0 + 34.0 * wind_up, MARK_COLOR)
		draw_set_transform(Vector2.ZERO)


func _on_death() -> void:
	_strike_shape.set_deferred(&"disabled", true)
	GameState.defeat_boss(boss_id)


func _angry() -> bool:
	return health * 2 <= max_health


# How many thirds of its health are gone (0 to 2).
func _lost_thirds() -> int:
	return mini(int(float(max_health - health) * 3.0 / float(max_health)), 2)


func _spit(hero: Player) -> void:
	fans += 1
	var count := angry_spit_orbs if _angry() else spit_orbs
	var aim := Vector2.DOWN
	if hero != null:
		aim = (hero.global_position - global_position).normalized()
	var mouth := position + Vector2(24.0 if _sprite.flip_h else -24.0, -72)
	for i: int in count:
		var shot := SHOT_SCENE.instantiate() as EnemyShot
		var turn := (float(i) - float(count - 1) / 2.0) * 0.32
		shot.direction = aim.rotated(turn)
		shot.speed = orb_speed
		shot.position = mouth
		get_parent().add_child(shot)
	Sound.play(&"orb_fire", 0.05)


func _crash() -> void:
	strikes += 1
	_enter(State.DAZED)
	_strike_shape.set_deferred(&"disabled", false)
	Sound.play(&"boss_stomp", 0.0)
	Sound.play(&"splash", 0.05)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(6.0, 0.3)
	_splash(position, 16)


func _call_storm() -> void:
	storms += 1
	Sound.play(&"boss_roar", 0.0, -6.0, 0.8)
	var hero := find_player()
	if hero == null:
		return
	var count := angry_storm_bolts if _angry() else storm_bolts
	for i: int in count:
		var bolt := StormBolt.new()
		# The first falls right where the hero stands; the rest round about.
		var spot := hero.global_position
		if i > 0:
			spot += Vector2.from_angle(TAU * i / (count - 1) + _age) * 56.0
		bolt.position = get_parent().to_local(spot)
		get_parent().add_child(bolt)


func _call_gulls() -> void:
	for side: float in [-1.0, 1.0]:
		var gull := GULL_SCENE.instantiate() as Enemy
		gull.position = _home + Vector2(GULL_OFFSET.x * side, GULL_OFFSET.y)
		gull.heart_drop_chance = 0.8
		get_parent().add_child.call_deferred(gull)
		gulls_called += 1


func _splash(spot: Vector2, pieces: int) -> void:
	var spray := Debris.new()
	spray.color = SPRAY_COLOR
	spray.pieces = pieces
	spray.speed = 110.0
	spray.lifetime = 0.5
	spray.spread = Vector2(18, 6)
	spray.position = spot
	get_parent().add_child(spray)


func _show_frame() -> void:
	_sprite.frame = OPEN_FRAME if is_eye_open() else SHUT_FRAME
	# Under the water it sinks out of sight; up, it sways a little.
	var sway := 0.0 if state in [State.STRIKE, State.DAZED] else sin(_age * 1.7) * 3.0
	_sprite.position = Vector2(sway, SINK_DEPTH * _sink)
	_sprite.self_modulate.a = 1.0 - _sink


func _enter(new_state: State) -> void:
	state = new_state
	if new_state != State.DAZED:
		_strike_shape.set_deferred(&"disabled", true)
	match new_state:
		State.SUBMERGED:
			_sink = 1.0
		State.RISE:
			_state_timer = rise_time
			_sink = 1.0
			Sound.play(&"boss_roar", 0.0)
			Sound.play(&"splash", 0.0)
			_splash(_home, 20)
			var hero := find_player()
			if hero != null:
				hero.shake_camera(5.0, 0.5)
		State.GUARD:
			_sink = 0.0
			_state_timer = guard_time * (0.6 if _angry() else 1.0)
		State.SPIT:
			_spits_started += 1
			_state_timer = spit_time
		State.STORM:
			_state_timer = storm_time
			_call_storm()
		State.AIM:
			_state_timer = aim_time
			Sound.play(&"boss_charge", 0.05, -4.0)
		State.STRIKE:
			_state_timer = 1.0
		State.DAZED:
			_state_timer = dazed_time
		State.REEL:
			_state_timer = reel_time
			Sound.play(&"enemy_hurt", 0.0)
		State.DIVE:
			_state_timer = dive_time
			wind_up = 0.0
			Sound.play(&"splash", 0.0)
			_splash(position, 16)
			position = _home
			_call_gulls()
