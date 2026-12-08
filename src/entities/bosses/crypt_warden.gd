class_name CryptWarden
extends Enemy
## The boss of the Sunken Crypt (docs/STORY.md): Captain Aldric, the leader
## of the lost knights, taken over by an alien parasite. It kneels asleep in
## the middle of the crypt and cannot be hurt. Each brazier the hero lights
## makes it stir; once every one in Wakes After burns, it rises and the room
## seals its way out.
## Awake, it walks up to the hero and swings its sword (a red glint on the
## raised blade warns first), and when the hero keeps away it charges in a
## straight line. Charging into a wall or a pillar leaves it stunned on one
## knee: the best time to strike. Below half health the parasite on its arm
## spits out hatchlings.
## When it falls, the parasite dies and Captain Aldric wakes: a villager in
## the room whose Shown If is this Boss Id.
## Its picture has 6 frames: two walking, the sword raised, the swing, the
## charge, and down on one knee (asleep or stunned). The glint, the sweep of
## the blade and the glow of its growths are drawn by this script, over the
## picture (the Sprite's Show Behind Parent is on).

enum State { ASLEEP, RISING, WALK, WIND_UP, SWING, CHARGE_UP, CHARGE, STUNNED }

const RAISED_FRAME := 2
const SWING_FRAME := 3
const CHARGE_FRAME := 4
const KNEEL_FRAME := 5
const HATCHLING_SCENE: PackedScene = preload("res://src/entities/enemies/alien_hatchling.tscn")
const BOSS_MUSIC: AudioStream = preload("res://assets/audio/music/boss_theme.ogg")
const ASLEEP_MESSAGE := "A KNIGHT KNEELS HERE, WRAPPED IN\nPURPLE GROWTHS. IT DOES NOT STIR."
const STIR_MESSAGE := "THE KNEELING KNIGHT STIRS...\n%d %s STILL COLD."
const WAKE_MESSAGE := "THE KNEELING KNIGHT RISES, AND AN\nALIEN SEAL SHUTS THE WAY OUT!"
const BROOD_MESSAGE := "THE PARASITE ON ITS ARM\nSPITS OUT ITS YOUNG!"
## Where the raised sword's tip is, from the feet, facing right.
const GLINT_SPOT := Vector2(-34, -92)
const GLINT_COLOR := Color(1.0, 0.4, 0.4)
const SLASH_COLOR := Color(0.88, 0.75, 1.0)
const DUST_COLOR := Color(0.55, 0.5, 0.58)
## How close (pixels) the hero must come before it says it is asleep.
const NOTICE_RANGE := 70.0

## A name that marks this boss as beaten in GameState. Empty for a boss of
## the Champion's Trial: it is not remembered and wakes no knight.
@export var boss_id: StringName = &"crypt_warden"
## It sleeps until all of these have happened (the crypt's brazier ids).
## Empty: it is awake from the start.
@export var wakes_after: Array[StringName] = []
@export var walk_speed: float = 58.0
@export var charge_speed: float = 290.0
@export var walk_time: float = 2.2
@export var rise_time: float = 1.8
@export var wind_up_time: float = 0.5
@export var swing_time: float = 0.4
@export var charge_up_time: float = 0.6
@export var max_charge_time: float = 1.3
@export var stun_time: float = 1.8
## It raises its sword when the hero is this close (pixels)...
@export var swing_range: float = 62.0
## ...and the swing hits up to this far in front of it.
@export var swing_reach: float = 78.0
## Hearts a sword swing takes.
@export var swing_damage: int = 2
## Hatchlings the parasite keeps around below half health.
@export var brood_size: int = 2
## The faint glow of its visor in the dark (see src/effects/darkness.gd).
@export var light_radius: float = 30.0
@export var light_offset: Vector2 = Vector2(0, -74)

var state: State = State.ASLEEP

var _state_timer: float = 0.0
var _age: float = 0.0
var _facing: float = 1.0
var _charge_direction: Vector2 = Vector2.RIGHT
var _swung: bool = false
var _lit: int = 0
var _hint_cooldown: float = 0.0
var _noticed: bool = false
var _stir: float = 0.0
var _brood: Array[Node] = []


## Swords, arrows and bombs only clink off it while it sleeps.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if not is_awake():
		Sound.play(&"crystal_clink", 0.1)
		if state == State.ASLEEP and _hint_cooldown <= 0.0:
			_hint_cooldown = 3.0
			GameState.show_message(ASLEEP_MESSAGE)
		return
	var was_strong := health * 2 > max_health
	super.take_hit(damage, from_position, kind)
	if was_strong and is_alive() and health * 2 <= max_health:
		GameState.show_message(BROOD_MESSAGE)
		_call_brood()


func is_harmful() -> bool:
	return super.is_harmful() and is_awake()


## True once it has risen and fights.
func is_awake() -> bool:
	return state != State.ASLEEP and state != State.RISING


## How many of Wakes After have happened.
func count_lit() -> int:
	return wakes_after.filter(func(id: StringName) -> bool: return GameState.has_flag(id)).size()


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	add_to_group(&"lights")
	_lit = count_lit()
	if _lit >= wakes_after.size():
		_enter(State.WALK)
	else:
		# Not a boss yet: no health bar, and the room is not sealed.
		remove_from_group(&"bosses")
		_enter(State.ASLEEP)


func _move(delta: float) -> void:
	_state_timer -= delta
	_hint_cooldown = maxf(_hint_cooldown - delta, 0.0)
	var player := find_player()
	velocity = Vector2.ZERO
	match state:
		State.ASLEEP:
			_sleep(player, delta)
		State.RISING:
			_sprite.position.x = roundf(sin(_state_timer * 50.0) * 1.5)
			if _state_timer <= 0.0:
				_enter(State.WALK)
		State.WALK:
			_walk(player)
		State.WIND_UP:
			if _state_timer <= 0.0:
				_enter(State.SWING)
		State.SWING:
			if not _swung:
				_swung = true
				_strike(player)
			if _state_timer <= 0.0:
				_enter(State.WALK)
		State.CHARGE_UP:
			_sprite.position.x = roundf(sin(_state_timer * 60.0) * 2.0)
			if player != null:
				_charge_direction = global_position.direction_to(player.global_position)
				_face(_charge_direction.x)
			if _state_timer <= 0.0:
				_enter(State.CHARGE)
		State.CHARGE:
			velocity = _charge_direction * charge_speed
		State.STUNNED:
			_sprite.rotation = sin(_state_timer * 12.0) * 0.06
			if _state_timer <= 0.0:
				if health * 2 <= max_health:
					_call_brood()
				_enter(State.WALK)
	move_and_slide()
	if state == State.CHARGE:
		if get_slide_collision_count() > 0:
			_crash(player)
		elif _state_timer <= 0.0:
			_enter(State.WALK)
	_show_frame(delta)
	queue_redraw()


# Asleep: it stirs as braziers are lit, and rises when all of them burn.
func _sleep(player: Player, delta: float) -> void:
	_stir = maxf(_stir - delta, 0.0)
	_sprite.position.x = roundf(sin(_age * 40.0) * 1.5) if _stir > 0.0 else 0.0
	if player != null and not _noticed:
		if player.global_position.distance_to(global_position) < NOTICE_RANGE:
			_noticed = true
			GameState.show_message(ASLEEP_MESSAGE)
	var lit := count_lit()
	if lit == _lit:
		return
	_lit = lit
	if lit >= wakes_after.size():
		_enter(State.RISING)
		return
	_stir = 0.6
	var left := wakes_after.size() - lit
	GameState.show_message(STIR_MESSAGE % [left, "BRAZIER IS" if left == 1 else "BRAZIERS ARE"])
	Sound.play(&"boss_stomp", 0.1, -10.0)


func _walk(player: Player) -> void:
	if player != null:
		var to_hero := player.global_position - global_position
		velocity = to_hero.normalized() * walk_speed
		_face(to_hero.x)
		if to_hero.length() <= swing_range:
			_enter(State.WIND_UP)
			return
	if _state_timer <= 0.0:
		_enter(State.CHARGE_UP)


# The swing hurts the hero if they are in reach, in front of it.
func _strike(player: Player) -> void:
	Sound.play(&"sword_swing", 0.05, 3.0)
	if player == null:
		return
	var to_hero := player.global_position - global_position
	var in_front := signf(to_hero.x) == _facing or absf(to_hero.x) < 20.0
	if in_front and to_hero.length() <= swing_reach:
		player.take_damage(swing_damage, global_position)


# Ran into a wall or a pillar: stunned, in a cloud of dust.
func _crash(player: Player) -> void:
	_enter(State.STUNNED)
	if player != null:
		player.shake_camera(5.0, 0.3)
	var dust := Debris.new()
	dust.color = DUST_COLOR
	dust.pieces = 14
	dust.speed = 110.0
	dust.spread = Vector2(20, 6)
	dust.position = position + Vector2(_charge_direction.x * 20.0, -8)
	get_parent().add_child(dust)


# The parasite spits out hatchlings until Brood Size are about.
func _call_brood() -> void:
	_brood = _brood.filter(func(node: Node) -> bool: return is_instance_valid(node))
	var spots: Array[Vector2] = [Vector2(-40, -10), Vector2(40, -10), Vector2(0, 24)]
	for spot: Vector2 in spots:
		if _brood.size() >= brood_size:
			break
		var hatchling := HATCHLING_SCENE.instantiate() as Node2D
		hatchling.position = position + spot
		get_parent().add_child.call_deferred(hatchling)
		_brood.append(hatchling)
	Sound.play(&"egg_hatch", 0.1)


func _face(dx: float) -> void:
	if absf(dx) > 4.0:
		_facing = signf(dx)
	_sprite.flip_h = _facing < 0.0


func _show_frame(delta: float) -> void:
	_age += delta
	match state:
		State.ASLEEP, State.RISING, State.STUNNED:
			_sprite.frame = KNEEL_FRAME
		State.WALK:
			_sprite.frame = int(_age * 4.0) % 2
		State.WIND_UP:
			_sprite.frame = RAISED_FRAME
		State.SWING:
			_sprite.frame = SWING_FRAME
		State.CHARGE_UP, State.CHARGE:
			_sprite.frame = CHARGE_FRAME


func _enter(new_state: State) -> void:
	state = new_state
	_sprite.position.x = 0.0
	_sprite.rotation = 0.0
	match new_state:
		State.RISING:
			_state_timer = rise_time
			_wake()
		State.WALK:
			_state_timer = walk_time
		State.WIND_UP:
			_state_timer = wind_up_time
			Sound.play(&"spin_ready", 0.0, -4.0)
		State.SWING:
			_state_timer = swing_time
			_swung = false
		State.CHARGE_UP:
			_state_timer = charge_up_time
			Sound.play(&"boss_charge", 0.0)
		State.CHARGE:
			_state_timer = max_charge_time
		State.STUNNED:
			_state_timer = stun_time
			Sound.play(&"boss_stomp", 0.0)


# Rises: now a boss, with a health bar, the boss music and a sealed room.
func _wake() -> void:
	add_to_group(&"bosses")
	var room := Room.find_room(self)
	if room != null:
		room.seal_exits_for_boss(false)
	GameState.show_message(WAKE_MESSAGE)
	Sound.play(&"boss_roar", 0.0)
	Sound.play_music(BOSS_MUSIC)
	var player := find_player()
	if player != null:
		player.shake_camera(4.0, 0.6)


func _on_death() -> void:
	# The knight inside wakes where it fell.
	for node: Node in get_parent().get_children():
		var knight := node as Villager
		if knight != null and boss_id != &"" and knight.shown_if == boss_id:
			knight.position = position
	GameState.defeat_boss(boss_id)
	var room := Room.find_room(self)
	if room != null:
		Sound.play_music(room.music)


func _draw() -> void:
	if state == State.ASLEEP:
		# The growths pulse faintly in the dark.
		var glow := 0.25 + 0.15 * sin(_age * 2.5)
		draw_circle(Vector2(_facing * 18.0, -58.0), 14.0, Color(0.6, 0.25, 0.8, glow * 0.5))
	elif state == State.WIND_UP:
		# A red glint on the tip of the raised sword.
		var tip := Vector2(GLINT_SPOT.x * _facing, GLINT_SPOT.y)
		var size := 3.0 + 3.0 * absf(sin(_state_timer * 18.0))
		draw_line(tip - Vector2(size, 0), tip + Vector2(size, 0), GLINT_COLOR, 2.0)
		draw_line(tip - Vector2(0, size), tip + Vector2(0, size), GLINT_COLOR, 2.0)
	elif state == State.SWING and _state_timer > swing_time - 0.15:
		# The sweep of the blade.
		var fade := (_state_timer - (swing_time - 0.15)) / 0.15
		var start := -PI * 0.55 if _facing > 0.0 else -PI * 0.45
		var sweep := PI * 0.9 * _facing
		draw_arc(
			Vector2(0, -40),
			swing_reach - 18.0,
			start,
			start + sweep,
			16,
			Color(SLASH_COLOR, fade),
			6.0
		)
