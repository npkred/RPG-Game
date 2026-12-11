class_name HeroCombo
extends Node
## What makes Hydra's sword fun to swing. A child of the hero (player.tscn);
## the hero asks it how hard each swing is, and tells it about every hit.
##
## - COMBO: a swing started soon after the last one is the next step of a
##   combo. The second swing sweeps the other way; the third is a FINISHER:
##   a wider, heavier swing that hits twice as hard, reaches further and
##   throws creatures back.
## - DASH STRIKE: the sword button during a dash, or right after it, makes a
##   lunging blow as heavy as a finisher.
## - PERFECT DODGE: dashing through a creature or a shot that would have hurt
##   slows the world for a moment, gives the dash's stamina back, keeps the
##   hero safe a moment longer and makes the next blow a COUNTER (twice as
##   hard).
## - STREAK: hits in a row without being hurt are counted (the HUD shows
##   them, see src/ui/hud/combo_meter.gd). Every hit gives a little stamina
##   back and rings a little higher. From Fury Hits on, the sword burns
##   (FURY): one more damage with every blow until the streak ends. Arrows
##   that hit a creature count in the streak too.
## - POWER SHOT: from Power Streak hits on, arrows glow gold, fly through
##   every creature in their way and hit one harder.

## The streak ended at this many hits (0: the hero was hurt).
signal streak_ended(hits: int)

## Swings in a combo; the last one is the finisher.
const STEPS := 3
## Seconds after a swing in which the next swing goes on with the combo.
const COMBO_WINDOW := 0.42
## Seconds after a dash in which a swing is still a dash strike.
const DASH_STRIKE_GRACE := 0.14
## A heavy blow (finisher, dash strike): times the damage, the lunge, the
## reach, and how much harder and longer it throws a creature back.
const HEAVY_DAMAGE := 2
const HEAVY_LUNGE := 2.1
const DASH_STRIKE_LUNGE := 2.8
const HEAVY_REACH := 1.25
const HEAVY_THROW := 2.3
const HEAVY_THROW_TIME := 0.2
## How much stronger the shake and the freeze of a heavy blow are, and of a
## blow that beats a creature.
const HEAVY_WEIGHT := 1.9
const KILL_WEIGHT := 1.4
## Seconds without a hit after which the streak ends.
const STREAK_TIME := 3.0
## The streak at which FURY starts, and its extra damage.
const FURY_HITS := 8
const FURY_DAMAGE := 1
## The streak from which arrows are power shots, and their extra damage.
const POWER_STREAK := 5
const POWER_DAMAGE := 1
## Stamina a hit gives back.
const STAMINA_PER_HIT := 5.0
## How much higher each hit of a streak rings, and the highest it gets.
const PITCH_STEP := 0.035
const PITCH_STEPS := 12
## How slow the world gets for a moment (a perfect dodge, the last creature
## of a fight), and the seconds before it may slow again.
const SLOW := 0.45
const SLOW_REST := 1.2
## A perfect dodge: the (real) seconds the world is slow, how long the
## counter waits for a blow, and how hard it hits.
const DODGE_SLOW_TIME := 0.2
const DODGE_SAFE_TIME := 0.45
const COUNTER_TIME := 2.0
const COUNTER_DAMAGE := 2
## The last creature of a fight (no other one within Last Blow Range of the
## hero, in pixels), beaten in a streak of at least Last Blow Streak hits:
## the (real) seconds the world is slow.
const LAST_BLOW_SLOW_TIME := 0.3
const LAST_BLOW_STREAK := 3
const LAST_BLOW_RANGE := 240.0
const DODGE_COLOR := Color(0.55, 0.95, 1.0)
const COUNTER_COLOR := Color(1.0, 0.75, 0.3)
const FURY_COLOR := Color(1.0, 0.45, 0.2)
const FURY_GLOW := Color(1.0, 0.4, 0.12, 0.6)
const FURY_CORE := Color(1.0, 0.86, 0.45, 0.95)

## The step of the swing now (0, 1 or 2).
var step: int = 0
## True during a finisher or a dash strike.
var heavy: bool = false
## Hits in a row.
var streak: int = 0
## The longest streak since the game was started.
var best_streak: int = 0

var _idle: float = INF
var _since_dash: float = INF
var _dash_strike_asked: bool = false
var _dash_strike: bool = false
var _dodged_this_dash: bool = false
var _streak_timer: float = 0.0
var _counter_timer: float = 0.0
var _slowed: bool = false
var _slow_rest: float = 0.0

@onready var _hero: Player = get_parent() as Player
@onready var _hurtbox: Area2D = get_node(^"../Hurtbox") as Area2D
@onready var _sword_pivot: Node2D = get_node(^"../SwordPivot") as Node2D


func _ready() -> void:
	_hero.hurt.connect(_on_hero_hurt)


func _exit_tree() -> void:
	if _slowed:
		Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	# A hit's freeze ends by setting the speed back to 1: while the world is
	# slowed, the slow speed is put back.
	if _slowed and is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = SLOW


func _physics_process(delta: float) -> void:
	_counter_timer = maxf(_counter_timer - delta, 0.0)
	_slow_rest = maxf(_slow_rest - delta, 0.0)
	if _hero.is_attacking():
		_idle = 0.0
	else:
		_idle += delta
		heavy = false
	if streak > 0:
		_streak_timer -= delta
		if _streak_timer <= 0.0:
			_end_streak(streak)
	if _hero.is_dashing():
		_since_dash = 0.0
		_check_dodge()
		if Input.is_action_just_pressed(&"attack") and _hero.input_enabled:
			_dash_strike_asked = true
		return
	_since_dash += delta
	_dodged_this_dash = false
	if _dash_strike_asked:
		_dash_strike_asked = false
		if GameState.has_item(Items.SWORD) and not _hero.is_dead():
			_hero.start_attack()


## The hero starts a swing: picks its step, shapes its slash of light and
## returns how many times as far as a plain swing the hero lunges.
func begin_swing(slash: SwordSlash) -> float:
	_dash_strike = _since_dash <= DASH_STRIKE_GRACE
	if _dash_strike:
		step = STEPS - 1
	elif _idle <= COMBO_WINDOW:
		step = (step + 1) % STEPS
	else:
		step = 0
	_idle = 0.0
	_since_dash = INF
	heavy = _dash_strike or step == STEPS - 1
	slash.mirrored = step == 1
	_sword_pivot.scale = Vector2.ONE * (HEAVY_REACH if heavy else 1.0)
	if is_fury():
		slash.glow_color = FURY_GLOW
		slash.core_color = FURY_CORE
	if not heavy:
		return 1.0
	slash.radius *= 1.3
	slash.thickness *= 1.5
	slash.half_angle = 1.55
	slash.sweep_time = 0.1
	slash.fade_time = 0.18
	if _dash_strike:
		# A thrust: narrow and long.
		slash.half_angle = 0.8
		slash.radius *= 1.2
	Sound.play(&"heavy_swing", 0.05)
	return DASH_STRIKE_LUNGE if _dash_strike else HEAVY_LUNGE


## The damage of this swing's blow, from the sword's own damage.
func damage(base: int) -> int:
	var total := base
	if heavy:
		total *= HEAVY_DAMAGE
	if _counter_timer > 0.0:
		total *= COUNTER_DAMAGE
	if is_fury():
		total += FURY_DAMAGE
	return total


## The sword hit body (a swing or a spin). Counts the streak, gives stamina
## back and throws the creature. Returns how heavy the blow feels: 1 for a
## plain one, more for a finisher and for a blow that beats a creature.
func on_hit(body: Node2D) -> float:
	var weight := HEAVY_WEIGHT if heavy else 1.0
	var foe := body as Enemy
	var spot := body.global_position + Vector2(0, -20)
	if foe != null:
		spot = foe.body_centre()
		if not foe.is_alive():
			weight *= KILL_WEIGHT
		elif heavy:
			foe.launch(_hero.global_position, HEAVY_THROW, HEAVY_THROW_TIME)
	_add_sparks(spot, heavy)
	if heavy:
		Sound.play(&"heavy_hit", 0.05)
	if _counter_timer > 0.0:
		_counter_timer = 0.0
		weight = maxf(weight, HEAVY_WEIGHT)
		FloatText.spawn(_hero, spot + Vector2(0, -30), "COUNTER!", COUNTER_COLOR)
	if foe == null:
		# A pot, a gong, a pod: no streak.
		return weight
	_count_hit(foe)
	return weight


## An arrow hit foe: it counts in the streak like a sword blow (no throw and
## no freeze).
func on_arrow_hit(foe: Enemy) -> void:
	_count_hit(foe)


## True when the next arrow is a power shot.
func is_power_shot() -> bool:
	return streak >= POWER_STREAK


func _count_hit(foe: Enemy) -> void:
	var was_fury := is_fury()
	streak += 1
	best_streak = maxi(best_streak, streak)
	_streak_timer = STREAK_TIME
	HeroStats.stamina = minf(HeroStats.stamina + STAMINA_PER_HIT, HeroStats.max_stamina())
	if is_fury() and not was_fury:
		var over_head := _hero.global_position + Vector2(0, -92)
		FloatText.spawn(_hero, over_head, "FURY!", FURY_COLOR, true)
		Sound.play(&"fury", 0.0)
		_add_ring(FURY_COLOR)
	if not foe.is_alive() and streak >= LAST_BLOW_STREAK and _is_last(foe):
		slow_world(LAST_BLOW_SLOW_TIME)


## How much higher than normal the sound of a hit plays (1: as it is).
func pitch() -> float:
	return 1.0 + PITCH_STEP * mini(streak, PITCH_STEPS)


## True while the streak is long enough for the sword to burn.
func is_fury() -> bool:
	return streak >= FURY_HITS


## True while the next blow is a counter (after a perfect dodge).
func is_counter_ready() -> bool:
	return _counter_timer > 0.0


## How much of the time to go on with the streak is left (1 to 0).
func streak_left() -> float:
	return clampf(_streak_timer / STREAK_TIME, 0.0, 1.0) if streak > 0 else 0.0


## A perfect dodge: the world slows, the dash is free and the next blow is a
## counter. (The dash itself keeps the hero safe; this only rewards it.)
func perfect_dodge() -> void:
	_dodged_this_dash = true
	_counter_timer = COUNTER_TIME
	# Safe for a moment more, so the dash may end inside the creature.
	_hero.protect(DODGE_SAFE_TIME)
	HeroStats.stamina = minf(HeroStats.stamina + HeroStats.DASH_COST, HeroStats.max_stamina())
	FloatText.spawn(_hero, _hero.global_position + Vector2(0, -86), "DODGE!", DODGE_COLOR)
	Sound.play(&"perfect_dodge", 0.03)
	_add_ring(DODGE_COLOR)
	slow_world(DODGE_SLOW_TIME)


## Slows the whole game for seconds of real time (not again within Slow
## Rest of the last time).
func slow_world(seconds: float) -> void:
	if _slow_rest > 0.0 or _slowed:
		return
	_slow_rest = SLOW_REST
	_slowed = true
	Engine.time_scale = SLOW
	# Counts real time, and goes on while the game is paused: the world never
	# stays slow. If the hero is gone first, _exit_tree has set the speed back.
	get_tree().create_timer(seconds, true, false, true).timeout.connect(_end_slow)


func _end_slow() -> void:
	_slowed = false
	Engine.time_scale = 1.0


# During a dash: is the hero inside something that would have hurt?
func _check_dodge() -> void:
	if _dodged_this_dash or _hero.is_invincible() or _hero.is_dead():
		return
	for body: Node2D in _hurtbox.get_overlapping_bodies():
		var enemy := body as Enemy
		if enemy != null and enemy.is_harmful() and enemy.contact_damage > 0:
			perfect_dodge()
			return
	for area: Area2D in _hurtbox.get_overlapping_areas():
		if area is HarmfulArea:
			perfect_dodge()
			return


# True when no other creature near the hero is alive.
func _is_last(beaten: Enemy) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Enemy
		if other == null or other == beaten or not other.is_alive():
			continue
		if other.global_position.distance_to(_hero.global_position) < LAST_BLOW_RANGE:
			return false
	return true


func _on_hero_hurt() -> void:
	_counter_timer = 0.0
	if streak > 0:
		_end_streak(0)


func _end_streak(hits: int) -> void:
	streak = 0
	_streak_timer = 0.0
	streak_ended.emit(hits)


func _add_sparks(spot: Vector2, big: bool) -> void:
	var sparks := HitSparks.new()
	sparks.direction = _hero.facing
	sparks.big = big
	if is_fury():
		sparks.color = FURY_CORE
	_add_effect(sparks, spot)


func _add_ring(color: Color) -> void:
	var ring := ShockRing.new()
	ring.color = color
	_add_effect(ring, _hero.global_position + Vector2(0, -4))


func _add_effect(effect: Node2D, spot: Vector2) -> void:
	var room := _hero.get_parent()
	if room == null:
		effect.free()
		return
	room.add_child(effect)
	effect.global_position = spot
