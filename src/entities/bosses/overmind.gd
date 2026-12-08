class_name Overmind
extends Enemy
## The final boss: a huge alien brain in a glass dome, the mind behind the
## invasion. It never moves. While its shield is up it fires rings, spirals
## and aimed volleys of orbs and calls up wisps. Then it tires: the shield
## drops and its eye opens for a few seconds, the time to strike with the
## sword, arrows or a bomb. Below half health it attacks faster.

enum State { SHIELDED, OPEN, DYING }

const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
const WISP_SCENE: PackedScene = preload("res://src/entities/enemies/wisp.tscn")
const EXPLOSION_SCENE: PackedScene = preload("res://src/effects/explosion.tscn")
## Where the orbs come from: the middle of the dome, from the boss's feet.
const DOME_CENTRE := Vector2(0, -72)
const SHIELD_RADIUS := 54.0
## Where the eye is, from the boss's feet: the target marks go round it.
const EYE_CENTRE := Vector2(0, -68)

## A name that marks this boss as beaten in GameState.
@export var boss_id: StringName = &"overmind"
## Seconds the shield stays up, and the eye stays open.
@export var shield_time: float = 5.0
@export var open_time: float = 2.4
## Seconds between two attacks while shielded.
@export var attack_gap: float = 1.1
@export var shot_speed: float = 120.0
## Wisps it keeps around at most.
@export var max_wisps: int = 2
## Seconds after a hit before the next one counts.
@export var hurt_cooldown: float = 0.35

var state: State = State.SHIELDED

var _state_timer: float = 0.0
var _attack_timer: float = 1.5
var _attack_index: int = 0
var _age: float = 0.0
var _shield_flash: float = 0.0
var _hurt_timer: float = 0.0
var _told_about_shield: bool = false
var _wisps: Array[Node] = []


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	# The shield is drawn by this node, in front of the picture.
	_sprite.show_behind_parent = true
	_enter(State.SHIELDED)


func _process(delta: float) -> void:
	_age += delta
	_shield_flash = maxf(_shield_flash - delta, 0.0)
	_hurt_timer = maxf(_hurt_timer - delta, 0.0)
	queue_redraw()


func _move(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	match state:
		State.SHIELDED:
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack()
				_attack_timer = attack_gap * (0.7 if is_enraged() else 1.0)
			if _state_timer <= 0.0:
				_enter(State.OPEN)
		State.OPEN:
			# Breathing heavily while the eye is open.
			_sprite.scale = Vector2(1.0, 1.0 + 0.03 * sin(_age * 9.0))
			if _state_timer <= 0.0:
				_enter(State.SHIELDED)


## True below half health: it attacks faster and calls more wisps.
func is_enraged() -> bool:
	return health * 2 <= max_health


func is_shielded() -> bool:
	return state == State.SHIELDED


## Drops the shield at once (for the tests).
func open_eye() -> void:
	_enter(State.OPEN)


## Called by swords, arrows and bombs. The shield stops them all.
func take_hit(damage: int, from_position: Vector2, kind: StringName) -> void:
	if state == State.DYING or _hurt_timer > 0.0:
		return
	if state == State.SHIELDED:
		_shield_flash = 0.25
		Sound.play(&"crystal_clink", 0.1)
		if not _told_about_shield:
			_told_about_shield = true
			GameState.show_message("THE SHIELD IS TOO STRONG.\nWAIT FOR THE EYE TO OPEN!")
		return
	_hurt_timer = hurt_cooldown
	super.take_hit(damage, from_position, kind)


## Blows up in a string of explosions, then counts as beaten.
func die() -> void:
	if state == State.DYING:
		return
	state = State.DYING
	_dead = true
	GameState.foes_defeated += 1
	for wisp: Node in _wisps:
		if is_instance_valid(wisp):
			wisp.queue_free()
	Sound.play(&"boss_roar", 0.0)
	for i: int in 7:
		var timer := get_tree().create_timer(i * 0.22, false)
		timer.timeout.connect(_explode_once.bind(i))
	var end := get_tree().create_timer(1.8, false)
	end.timeout.connect(_finish_dying)


func _enter(new_state: State) -> void:
	state = new_state
	_sprite.scale = Vector2.ONE
	match new_state:
		State.SHIELDED:
			_state_timer = shield_time * (0.8 if is_enraged() else 1.0)
			_sprite.frame = 0
			if _age > 0.0:
				Sound.play(&"orb_fire", 0.0)
		State.OPEN:
			_state_timer = open_time
			_sprite.frame = 1
			Sound.play(&"boss_stomp", 0.0)


func _attack() -> void:
	var pattern := _attack_index % 4
	_attack_index += 1
	match pattern:
		0:
			_ring(14 if is_enraged() else 10, 0.0)
		1:
			# A spiral: three quick rings, each turned a little further.
			for k: int in 3:
				var timer := get_tree().create_timer(k * 0.2, false)
				timer.timeout.connect(_ring.bind(7, k * 0.3))
		2:
			_aimed(5 if is_enraged() else 3)
		3:
			if not _summon():
				_ring(12, PI / 12.0)


func _ring(count: int, turn: float) -> void:
	if state == State.DYING:
		return
	for i: int in count:
		_shoot(Vector2.from_angle(turn + TAU * i / count))
	Sound.play(&"orb_fire", 0.05)


func _aimed(count: int) -> void:
	var hero := find_player()
	if hero == null:
		return
	var aim := (global_position + DOME_CENTRE).direction_to(hero.global_position)
	for i: int in count:
		_shoot(aim.rotated((i - (count - 1) / 2.0) * 0.22))
	Sound.play(&"orb_fire", 0.05)


func _shoot(direction: Vector2) -> void:
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = direction
	shot.speed = shot_speed
	shot.lifetime = 5.0
	shot.position = position + DOME_CENTRE + direction * 30.0
	get_parent().add_child(shot)


# Calls up a wisp on each side. Returns false when there are enough already.
func _summon() -> bool:
	var alive: Array[Node] = []
	for wisp: Node in _wisps:
		if is_instance_valid(wisp):
			alive.append(wisp)
	_wisps = alive
	var room_for := max_wisps + (1 if is_enraged() else 0) - _wisps.size()
	if room_for <= 0:
		return false
	for side: float in [-1.0, 1.0]:
		if room_for <= 0:
			break
		var wisp := WISP_SCENE.instantiate() as Node2D
		wisp.position = position + Vector2(side * 80.0, 20.0)
		get_parent().add_child.call_deferred(wisp)
		_wisps.append(wisp)
		room_for -= 1
	Sound.play(&"boss_roar", 0.1, -8.0)
	return true


func _explode_once(index: int) -> void:
	var explosion := EXPLOSION_SCENE.instantiate() as Node2D
	var angle := index * 2.4
	explosion.position = position + DOME_CENTRE + Vector2.from_angle(angle) * (10.0 + index * 5.0)
	get_parent().add_child(explosion)
	var spot := explosion.global_position
	Gore.burst(self, spot, spot + Vector2(0, 30), blood_color, 48.0)
	Sound.play(&"bomb_explode", 0.1, -4.0)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(6.0, 0.3)


func _finish_dying() -> void:
	GameState.defeat_boss(boss_id)
	if Gore.shows(blood_color):
		_burst()
	var poof := POOF_SCENE.instantiate() as Poof
	poof.end_scale = 8.0
	poof.position = position + DOME_CENTRE
	get_parent().add_child(poof)
	queue_free()


func _draw() -> void:
	if state == State.OPEN:
		_draw_target()
	if state != State.SHIELDED:
		return
	var pulse := 0.5 + 0.5 * sin(_age * 4.0)
	var bright := 1.0 if _shield_flash > 0.0 else 0.0
	var fill := Color(0.4, 1.0, 0.85, 0.12 + 0.06 * pulse + 0.25 * bright)
	draw_circle(DOME_CENTRE, SHIELD_RADIUS, fill)
	draw_arc(DOME_CENTRE, SHIELD_RADIUS, 0.0, TAU, 48, Color(0.6, 1.0, 0.9, 0.6 + 0.3 * pulse), 2.0)
	# Hexagon pattern sweeping round the shield.
	for i: int in 6:
		var angle := _age * 0.8 + i * TAU / 6.0
		var at := DOME_CENTRE + Vector2.from_angle(angle) * (SHIELD_RADIUS - 8.0)
		draw_arc(at, 5.0, 0.0, TAU, 6, Color(0.7, 1.0, 0.95, 0.5), 1.0)


# Pulsing yellow corners round the open eye: hit here!
func _draw_target() -> void:
	var spread := 2.0 + 2.0 * sin(_age * 10.0)
	var color := Color(1.0, 0.9, 0.3, 0.75 + 0.25 * sin(_age * 10.0))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := EYE_CENTRE + Vector2(24.0 + spread, 16.0 + spread) * corner
		draw_line(at, at - Vector2(7.0 * corner.x, 0.0), color, 2.0)
		draw_line(at, at - Vector2(0.0, 7.0 * corner.y), color, 2.0)
