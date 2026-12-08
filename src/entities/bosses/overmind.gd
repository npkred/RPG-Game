class_name Overmind
extends Enemy
## The final boss: a huge alien brain in a glass dome, the mind behind the
## invasion. It never moves. While its shield is up it fires rings, spirals
## and aimed volleys of orbs and calls up wisps. Then it tires: the shield
## drops and its eye opens for a few seconds, the time to strike with the
## sword, arrows or a bomb. Below half health it attacks faster.
##
## The Kingstones break the shield (docs/STORY.md): when the hero carries all
## three, they rise over the hero a moment after the fight starts, fly into
## the shield one by one, crack it and shatter it for good. From then on the
## eye stays shut while its wisps live: destroy them and the eye opens.

enum State { SHIELDED, OPEN, DYING }

const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
const WISP_SCENE: PackedScene = preload("res://src/entities/enemies/wisp.tscn")
const EXPLOSION_SCENE: PackedScene = preload("res://src/effects/explosion.tscn")
## Where the orbs come from: the middle of the dome, from the boss's feet.
const DOME_CENTRE := Vector2(0, -72)
const SHIELD_RADIUS := 54.0
## Where the eye is, from the boss's feet: the target marks go round it.
const EYE_CENTRE := Vector2(0, -68)
const STONES_TEXTURE: Texture2D = preload("res://assets/sprites/items/kingstones.png")
const STONE_SIZE := 22
## Seconds before the stones rise over the hero, before the first one flies,
## each flight, and between two stones.
const STONE_RISE := 0.6
const STONE_DELAY := 1.4
const STONE_FLIGHT := 0.6
const STONE_GAP := 0.5
## Where the stones hover over the hero, and where each hits the shield.
const STONE_SPOTS: Array[Vector2] = [Vector2(-20, -84), Vector2(0, -98), Vector2(20, -84)]
const STONE_ANGLES: Array[float] = [2.4, 1.57, 0.74]
const SHARD_COLOR := Color(0.6, 1.0, 0.9)
const SHATTER_MESSAGE := "THE KINGSTONES BLAZE, AND THE\nOVERMIND'S SHIELD SHATTERS FOR GOOD!"
const SHUT_MESSAGE := "ITS EYE IS SHUT TIGHT. DESTROY\nTHE WISPS THAT GUARD IT!"
## Seconds the eye waits to open once its last wisp is gone.
const WISP_GRACE := 0.6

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
var _told_about_eye: bool = false
var _wisps: Array[Node] = []
# Seconds since the Kingstones came out (below 0: none are flying).
var _stones_time: float = -1.0
var _stones_from: Vector2 = Vector2.ZERO
var _cracks: int = 0
var _shield_broken: bool = false
var _wisp_grace: float = WISP_GRACE


func _enemy_ready() -> void:
	if GameState.has_flag(boss_id):
		queue_free()
		return
	# The shield is drawn by this node, in front of the picture.
	_sprite.show_behind_parent = true
	if Items.kingstones_found() == Items.KINGSTONES.size():
		_stones_time = 0.0
	_enter(State.SHIELDED)


func _process(delta: float) -> void:
	_age += delta
	_shield_flash = maxf(_shield_flash - delta, 0.0)
	_hurt_timer = maxf(_hurt_timer - delta, 0.0)
	queue_redraw()


func _move(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _stones_time >= 0.0:
		_fly_stones(delta)
	match state:
		State.SHIELDED:
			if _stones_time >= 0.0:
				# It holds its fire while the stones come.
				return
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack()
				_attack_timer = attack_gap * (0.7 if is_enraged() else 1.0)
			if _shield_broken:
				_wait_for_wisps(delta)
			elif _state_timer <= 0.0:
				_enter(State.OPEN)
		State.OPEN:
			# Breathing heavily while the eye is open.
			_sprite.scale = Vector2(1.0, 1.0 + 0.03 * sin(_age * 9.0))
			if _state_timer <= 0.0:
				_enter(State.SHIELDED)


## True below half health: it attacks faster and calls more wisps.
func is_enraged() -> bool:
	return health * 2 <= max_health


## True while the shield is up (it stops every hit).
func is_shielded() -> bool:
	return state == State.SHIELDED and not _shield_broken


## True once the Kingstones have shattered the shield for good.
func is_shield_broken() -> bool:
	return _shield_broken


func is_eye_open() -> bool:
	return state == State.OPEN


## How many of its wisps are still about.
func living_wisps() -> int:
	var alive: Array[Node] = []
	for wisp: Node in _wisps:
		if is_instance_valid(wisp) and (not wisp is Enemy or (wisp as Enemy).is_alive()):
			alive.append(wisp)
	_wisps = alive
	return _wisps.size()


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
		if _shield_broken:
			if not _told_about_eye:
				_told_about_eye = true
				GameState.show_message(SHUT_MESSAGE)
		elif not _told_about_shield:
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
			if _shield_broken:
				# Its eye shuts behind a new guard of wisps.
				_wisp_grace = WISP_GRACE
				_summon()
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
			# Once the shield is gone, wisps come only when its eye shuts.
			if _shield_broken or not _summon():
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


# The Kingstones rise over the hero, then fly into the shield one by one.
func _fly_stones(delta: float) -> void:
	_stones_time += delta
	var hero := find_player()
	if hero != null and _stones_time < STONE_DELAY:
		_stones_from = to_local(hero.global_position)
	var landed := 0
	for i: int in Items.KINGSTONES.size():
		if _stones_time >= STONE_DELAY + STONE_FLIGHT + i * STONE_GAP:
			landed += 1
	while _cracks < landed:
		_crack()


func _crack() -> void:
	_cracks += 1
	_shield_flash = 0.3
	Sound.play(&"crystal_clink", 0.0)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(3.0, 0.2)
	if _cracks >= Items.KINGSTONES.size():
		_shatter()


func _shatter() -> void:
	_stones_time = -1.0
	_shield_broken = true
	Sound.play(&"crystal_break", 0.0)
	var shards := Debris.new()
	shards.color = SHARD_COLOR
	shards.pieces = 30
	shards.speed = 190.0
	shards.lifetime = 0.9
	shards.spread = Vector2(SHIELD_RADIUS, SHIELD_RADIUS) * 0.7
	shards.position = position + DOME_CENTRE
	get_parent().add_child.call_deferred(shards)
	var hero := find_player()
	if hero != null:
		hero.shake_camera(8.0, 0.5)
	GameState.show_message(SHATTER_MESSAGE)
	_attack_timer = 1.2
	if state == State.SHIELDED:
		_enter(State.SHIELDED)


# With the shield gone: the eye opens a moment after its last wisp falls.
func _wait_for_wisps(delta: float) -> void:
	if living_wisps() > 0:
		_wisp_grace = WISP_GRACE
		return
	_wisp_grace -= delta
	if _wisp_grace <= 0.0:
		_enter(State.OPEN)


# Calls up a wisp on each side. Returns false when there are enough already.
func _summon() -> bool:
	var room_for := max_wisps + (1 if is_enraged() else 0) - living_wisps()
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
	if _stones_time >= 0.0:
		_draw_stones()
	if state == State.OPEN:
		_draw_target()
	if state != State.SHIELDED:
		return
	if _shield_broken:
		_draw_tethers()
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
	# Cracks from each Kingstone that hit it.
	for i: int in _cracks:
		var hit := DOME_CENTRE + Vector2.from_angle(-STONE_ANGLES[i]) * SHIELD_RADIUS
		var inward := hit.direction_to(DOME_CENTRE)
		var crack := Color(1.0, 1.0, 1.0, 0.9)
		for k: int in 3:
			var bend := inward.rotated((k - 1) * 0.6)
			draw_line(hit, hit + bend * 14.0, crack, 1.0)
			draw_line(hit + bend * 14.0, hit + bend * 22.0 + bend.orthogonal() * 4.0, crack, 1.0)


# The Kingstones over the hero, then on their way to the shield.
func _draw_stones() -> void:
	for i: int in Items.KINGSTONES.size():
		var launch := STONE_DELAY + i * STONE_GAP
		var shown := clampf((_stones_time - STONE_DELAY + STONE_RISE) / STONE_RISE, 0.0, 1.0)
		var flight := clampf((_stones_time - launch) / STONE_FLIGHT, 0.0, 1.0)
		if shown <= 0.0 or flight >= 1.0:
			continue
		var start := _stones_from + STONE_SPOTS[i] + Vector2(0, 6.0 * (1.0 - shown))
		var hit := DOME_CENTRE + Vector2.from_angle(-STONE_ANGLES[i]) * SHIELD_RADIUS
		var at := start.lerp(hit, flight * flight).round()
		var glow: Color = Kingstone.GLOWS[Items.KINGSTONES[i]]
		draw_circle(at, 10.0 + 2.0 * sin(_age * 8.0 + i), Color(glow, 0.35 * shown))
		if flight > 0.0:
			var back := start.lerp(hit, maxf(flight - 0.25, 0.0) ** 2).round()
			draw_line(back, at, Color(glow, 0.6), 3.0)
		var half := Vector2(STONE_SIZE, STONE_SIZE) / 2.0
		var region := Rect2(i * STONE_SIZE, 0, STONE_SIZE, STONE_SIZE)
		draw_texture_rect_region(
			STONES_TEXTURE, Rect2(at - half, half * 2.0), region, Color(1, 1, 1, shown)
		)


# Purple threads from the shut eye to each wisp that keeps it shut.
func _draw_tethers() -> void:
	var pulse := 0.4 + 0.3 * sin(_age * 6.0)
	for wisp: Node in _wisps:
		var foe := wisp as Node2D
		if is_instance_valid(foe) and foe.is_inside_tree():
			var to := to_local(foe.global_position)
			draw_line(EYE_CENTRE, to, Color(0.75, 0.35, 1.0, pulse), 1.0)
	if _shield_flash > 0.0:
		draw_arc(EYE_CENTRE, 26.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, _shield_flash * 3.0), 2.0)


# Pulsing yellow corners round the open eye: hit here!
func _draw_target() -> void:
	var spread := 2.0 + 2.0 * sin(_age * 10.0)
	var color := Color(1.0, 0.9, 0.3, 0.75 + 0.25 * sin(_age * 10.0))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := EYE_CENTRE + Vector2(24.0 + spread, 16.0 + spread) * corner
		draw_line(at, at - Vector2(7.0 * corner.x, 0.0), color, 2.0)
		draw_line(at, at - Vector2(0.0, 7.0 * corner.y), color, 2.0)
