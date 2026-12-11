class_name Player
extends CharacterBody2D
## The hero. Works in both kinds of rooms:
## - top-down rooms: walks and shoots arrows in eight directions and swings
##   the sword in four (a diagonal faces left or right);
## - side-view rooms: runs, jumps and falls, and swings left or right.
## In both he can dash (a quick dodge that cannot be hurt) and wades slowly
## through water. Hearts and items are kept in GameState, so they survive room
## changes. Dashing and the spin attack use stamina; the level stats (see
## src/autoload/hero_stats.gd) add critical hits and blocked blows.
##
## Mouse: a click on the sword or bow button aims at the mouse pointer (the
## sword in the nearest of four directions, arrows exactly at it, at any
## angle). Keys and gamepad buttons swing the way the hero faces and shoot the
## way he aims (see hero_bow.gd: diagonals too). In top-down rooms the jump
## button dashes. Walking into the corner of a wall slides the hero around it,
## and diagonal steps stay smooth (see hero_walk.gd).
##
## The pictures are animations in assets/sprites/player/hero_frames.tres, one
## set per direction: idle_down, idle_up, idle_side, walk_down, walk_up,
## walk_side, attack_down, attack_up, attack_side, shoot_down, shoot_up,
## shoot_side, plus jump_side and fall_side. Side pictures face right; the hero
## mirrors them to face left.

## The sword was swung.
signal attacked
## An arrow was shot.
signal arrow_shot
## A bomb was set down.
signal bomb_placed
## The hero lost a heart.
signal hurt
## The hero dashed.
signal dashed

const SPARK_SCENE: PackedScene = preload("res://src/effects/poof.tscn")
const BOMB_SCENE: PackedScene = preload("res://src/entities/projectiles/bomb.tscn")
## The water line value that means "not in water" (see wading.gdshader).
const NO_WATER_LINE := 100000.0
## In top-down rooms the water reaches this far up the hero (pixels above the
## feet).
const WADING_DEPTH := 10.0
## The middle of the hero's body, from his feet. Aiming starts here.
const BODY_CENTRE := Vector2(0, -30)
## Seconds the spin attack takes to go once round.
const SPIN_TIME := 0.24
## What the spin attack hits: objects (layer 1) and enemies (layer 3), like
## the sword.
const SPIN_MASK := 1 | 4
## A swing cuts tall grass and bushes within CUT_RADIUS of a point this far
## in front of the hero.
const CUT_REACH := 24.0
const CUT_RADIUS := 20.0

@export_group("Top-down rooms")
## Walking speed in pixels per second (the wind boots make it faster).
@export var walk_speed: float = 150.0
## How fast the hero gets up to speed, and how fast he stops (pixels per
## second, per second). Lower = more slippery.
@export var acceleration: float = 2600.0
@export var friction: float = 3200.0

@export_group("Side-view rooms")
@export var run_speed: float = 160.0
@export var ground_acceleration: float = 2800.0
@export var ground_friction: float = 3400.0
@export var air_acceleration: float = 1800.0
@export var air_friction: float = 1000.0
## Starting speed of a jump. Higher = higher jumps.
@export var jump_speed: float = 480.0
@export var gravity: float = 1100.0
## Gravity is this many times stronger while falling: snappier jumps.
@export var fall_gravity_multiplier: float = 1.35
## Near the top of a jump (slower than this) gravity is weaker while jump is
## held, so the hero hangs in the air for a moment.
@export var apex_speed: float = 70.0
@export var apex_gravity_multiplier: float = 0.55
@export var max_fall_speed: float = 600.0
## A jump still works this many seconds after walking off a ledge.
@export var coyote_time: float = 0.1
## A jump pressed this many seconds before landing still happens on landing.
@export var jump_buffer_time: float = 0.12

@export_group("Dash")
@export var dash_speed: float = 400.0
## How long one dash lasts, in seconds. Distance = speed x time.
@export var dash_time: float = 0.16
## Seconds before the next dash.
@export var dash_cooldown: float = 0.4

@export_group("Water")
## Speed while wading, as a part of the normal speed (0.65 = 65 %).
@export_range(0.1, 1.0) var water_speed_factor: float = 0.65

@export_group("Combat")
@export var sword_damage: int = 1
## How long one sword swing lasts, in seconds.
@export var attack_time: float = 0.22
## A small step forward at the start of a swing (top-down rooms).
@export var attack_lunge_speed: float = 80.0
## Walking speed while swinging, as a part of the normal speed (top-down).
@export_range(0.0, 1.0) var attack_move_factor: float = 0.55
## Seconds the whole game freezes when the sword hits something. Makes hits
## feel solid. 0 = off.
@export var hit_stop_time: float = 0.03
## Keep holding the sword button after a swing for this many seconds, then
## let go: the hero spins the sword once round, hitting everything near him.
@export var spin_charge_time: float = 0.6
@export var spin_damage: int = 2
## Reach of the spin attack, in pixels from the middle of the hero.
@export var spin_radius: float = 52.0
## Seconds between two arrows.
@export var shoot_cooldown: float = 0.35
## Seconds the hero holds the bow out after a shot.
@export var shoot_pose_time: float = 0.25
## Seconds between two bombs.
@export var bomb_cooldown: float = 0.5
## Seconds the hero blinks and cannot be hurt after a hit.
@export var invincible_time: float = 1.0
@export var knockback_speed: float = 200.0
@export var knockback_time: float = 0.15

## True in side-view rooms. The Game sets it before the hero enters a room.
var side_view: bool = false
## When false the hero ignores the controls (room changes, game over).
var input_enabled: bool = true
## The direction the hero looks at, one of four. Swings go this way.
## Setting it aims the bow the same way.
var facing: Vector2 = Vector2.DOWN:
	set(value):
		facing = value
		aim = value
## Where arrows go: like facing, but one of eight directions, as the hero
## walks (set by the Bow child, hero_bow.gd).
var aim: Vector2 = Vector2.DOWN

var _attack_timer: float = 0.0
var _attack_queued: bool = false
var _shoot_timer: float = 0.0
var _bomb_timer: float = 0.0
var _invincible_timer: float = 0.0
var _knockback_timer: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _jumping: bool = false
var _shoot_pose_timer: float = 0.0
var _dead: bool = false
var _hit_this_swing: Array[Node2D] = []
## Seconds the sword button has been held after a swing; below 0: not held.
var _charge_timer: float = -1.0
var _spin_timer: float = 0.0
var _facing_before_spin: Vector2 = Vector2.DOWN
# Top-down: the walking part of the velocity, and the extra push of a swing.
var _walk_velocity: Vector2 = Vector2.ZERO
var _lunge: Vector2 = Vector2.ZERO
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _air_dash_used: bool = false
var _trail_timer: float = 0.0
var _dust_timer: float = 0.0
var _wading: bool = false
var _ripple_timer: float = 0.0
var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _shake_timer: float = 0.0
var _squash_tween: Tween = null
# True when the last sword or bow press came from a mouse button.
var _aim_with_mouse: bool = false

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _top_down_shape: CollisionShape2D = $TopDownShape
@onready var _side_view_shape: CollisionShape2D = $SideViewShape
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _sword_pivot: Node2D = $SwordPivot
@onready var _sword_hitbox: Area2D = $SwordPivot/SwordHitbox
@onready var _camera: Camera2D = $Camera2D
@onready var _bow: HeroBow = $Bow
@onready var _walk: HeroWalk = $Walk
@onready var _combo: HeroCombo = $Combo


func _ready() -> void:
	add_to_group(&"player")
	_top_down_shape.disabled = side_view
	_side_view_shape.disabled = not side_view
	if side_view:
		motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
		facing = Vector2.RIGHT
	else:
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_sword_hitbox.monitoring = false
	_play(_animation_name(&"idle"))
	_camera.make_current()


func _exit_tree() -> void:
	# Never leave the game frozen by a hit stop.
	Engine.time_scale = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"attack") or event.is_action_pressed(&"shoot"):
		_aim_with_mouse = event is InputEventMouseButton


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_update_timers(delta)
	_update_wading()
	if _dash_timer > 0.0:
		_dash_movement(delta)
	elif side_view:
		_side_view_movement(delta)
	else:
		_top_down_movement(delta)
	var was_on_floor := is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if side_view and is_on_floor() and not was_on_floor:
		_on_landed(fall_speed)
	if _knockback_timer <= 0.0:
		_walk.after_move(_input_vector(), delta)
	_handle_buttons()
	FishingLine.update_prompt(self)
	_hit_with_sword()
	_check_hazards()
	_check_hurtbox()
	_update_effects(delta)
	_update_looks(delta)


## Keeps the camera inside the room. A room smaller than the screen (a house)
## is shown in the middle of the screen, with the background colour around it.
func set_camera_limits(bounds: Rect2) -> void:
	var screen := get_viewport_rect().size / _camera.zoom
	var margin := ((screen - bounds.size) / 2.0).max(Vector2.ZERO)
	bounds = bounds.grow_individual(margin.x, margin.y, margin.x, margin.y)
	_camera.limit_left = floori(bounds.position.x)
	_camera.limit_top = floori(bounds.position.y)
	_camera.limit_right = floori(bounds.end.x)
	_camera.limit_bottom = floori(bounds.end.y)
	_camera.reset_smoothing()


func is_attacking() -> bool:
	return _attack_timer > 0.0


## True while the sword button is held after a swing, charging a spin.
func is_charging() -> bool:
	return _charge_timer >= 0.0


## True once the charge is full: letting go of the button spins the sword.
func is_spin_ready() -> bool:
	return _charge_timer >= spin_charge_time


## Spins the sword once round, hitting everything within Spin Radius.
func spin_attack() -> void:
	_charge_timer = -1.0
	_attack_timer = SPIN_TIME
	_spin_timer = SPIN_TIME
	_attack_queued = false
	_facing_before_spin = facing
	_shoot_pose_timer = 0.0
	_sprite.stop()
	_sprite.play(_animation_name(&"attack"))
	for turn: float in [0.0, PI]:
		var slash := SwordSlash.new()
		slash.half_angle = PI * 0.55
		slash.radius = spin_radius - 6.0
		slash.thickness = 12.0
		slash.sweep_time = SPIN_TIME * 0.8
		slash.position = BODY_CENTRE
		slash.rotation = facing.angle() + turn
		_gild(slash)
		add_child(slash)
	_cut_plants(global_position + Vector2(0, -8), spin_radius)
	EnemyShot.bat_back_around(get_world_2d(), global_position + BODY_CENTRE, spin_radius)
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = spin_radius
	query.shape = circle
	query.transform = Transform2D(0.0, global_position + BODY_CENTRE)
	query.collision_mask = SPIN_MASK
	var hit: Array[Object] = []
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var thing: Object = result.get("collider")
		if thing == null or thing in hit or not thing.has_method(&"take_hit"):
			continue
		hit.append(thing)
		var damage := HeroStats.strike(
			spin_damage * _damage_factor() + DayNight.moon_bonus(self), thing
		)
		thing.call(&"take_hit", damage, global_position, &"sword")
		if thing is Node2D:
			_on_sword_hit(thing as Node2D)
	shake_camera(3.0, 0.2)
	_squash(Vector2(1.15, 0.9))
	Sound.play(&"sword_spin", 0.05)
	attacked.emit()


func is_invincible() -> bool:
	return _invincible_timer > 0.0


## Keeps the hero from being hurt for this many seconds (they blink). The
## Game does it each time the hero arrives in a room, so a foe standing near
## the way in cannot hit them before they can move.
func protect(seconds: float) -> void:
	_invincible_timer = maxf(_invincible_timer, seconds)


func is_dashing() -> bool:
	return _dash_timer > 0.0


## True while the hero stands in water.
func is_wading() -> bool:
	return _wading


func is_dead() -> bool:
	return _dead


## Shakes the screen for a moment (unless SCREEN SHAKE is off in the pause
## menu). strength is in pixels.
func shake_camera(strength: float, duration: float) -> void:
	if not Settings.screen_shake:
		return
	if strength >= _shake_strength * (_shake_timer / maxf(_shake_time, 0.001)):
		_shake_strength = strength
		_shake_time = duration
		_shake_timer = duration


## Swings the sword in the facing direction (needs the sword item).
func start_attack() -> void:
	_attack_timer = attack_time
	_attack_queued = false
	_hit_this_swing.clear()
	_sword_pivot.rotation = facing.angle() + PI / 2.0
	_sword_hitbox.set_deferred(&"monitoring", true)
	_shoot_pose_timer = 0.0
	var slash := SwordSlash.new()
	slash.position = Vector2(0, -44) if side_view else Vector2(0, -26)
	slash.rotation = facing.angle()
	_gild(slash)
	# The combo (hero_combo.gd) shapes the slash and says how far to lunge.
	var push := _combo.begin_swing(slash)
	if not side_view:
		_lunge = facing * attack_lunge_speed * push
	add_child(slash)
	# stop() first, so a swing right after another one starts at frame 0.
	_sprite.stop()
	_sprite.play(_animation_name(&"attack"))
	Sound.play(&"sword_swing", 0.08)
	_cut_plants(global_position + Vector2(0, -8) + facing * CUT_REACH, CUT_RADIUS)
	attacked.emit()


## Shoots an arrow (needs the bow item): the way the hero aims (see
## hero_bow.gd), or in direction when one is given.
func shoot_arrow(direction: Vector2 = Vector2.ZERO) -> void:
	_shoot_timer = shoot_cooldown
	_bow.shoot(_bow.shot_direction() if direction == Vector2.ZERO else direction.normalized())
	_shoot_pose_timer = shoot_pose_time
	Sound.play(&"arrow_shoot")
	arrow_shot.emit()


## Sets a lit bomb down in front of the hero, using up one bomb. Returns the
## bomb, or null when the hero has none left.
func place_bomb() -> Bomb:
	_bomb_timer = bomb_cooldown
	if not GameState.use_bomb():
		Sound.play(&"locked", 0.0)
		GameState.show_message("YOU HAVE NO BOMBS.\nTOBIN'S STORE IN THE HARBOR SELLS THEM.")
		return null
	var bomb := BOMB_SCENE.instantiate() as Bomb
	bomb.side_view = side_view
	var spot := _bomb_spot()
	get_parent().add_child(bomb)
	bomb.global_position = spot
	bomb_placed.emit()
	return bomb


## Swings the sword towards a point in the room (mouse aiming): in top-down
## rooms in the nearest of the four directions, in side-view rooms left or
## right.
func attack_towards(target: Vector2) -> void:
	_face_towards(target)
	start_attack()


## Shoots an arrow towards a point in the room (mouse aiming): exactly
## there, at any angle. The hero turns the nearest of the four ways (left or
## right in side-view rooms).
func shoot_towards(target: Vector2) -> void:
	var exact := _bow.direction_to(target)
	_face_towards(target)
	if not side_view:
		aim = HeroBow.eighth_of(exact)
	shoot_arrow(exact)


## A quick burst of speed in the direction held (or the facing direction).
## The hero cannot be hurt while dashing.
func start_dash() -> void:
	var direction := _input_vector()
	if side_view:
		var side := signf(direction.x) if direction.x != 0.0 else facing.x
		direction = Vector2(side, 0.0)
		if not is_on_floor():
			_air_dash_used = true
	elif direction == Vector2.ZERO:
		direction = facing
	_dash_direction = direction.normalized()
	_dash_timer = dash_time
	var boots := GameState.has_item(Items.WIND_BOOTS)
	_dash_cooldown_timer = dash_cooldown * (Items.WIND_BOOTS_DASH_COOLDOWN if boots else 1.0)
	_trail_timer = 0.0
	_end_attack()
	_attack_queued = false
	_charge_timer = -1.0
	_bow.face(_dash_direction)
	_spawn_effect(_make_dust(5, 14.0), global_position)
	Sound.play(&"dash")
	dashed.emit()


## Loses hearts and gets pushed away from from_position.
func take_damage(amount: int, from_position: Vector2) -> void:
	if _dead or _invincible_timer > 0.0 or _dash_timer > 0.0:
		return
	if HeroStats.blocks(self):
		# DEFENSE: the blow is blocked, and the hero is safe for a moment.
		_invincible_timer = invincible_time * 0.5
		Sound.play(&"shield_block")
		return
	_invincible_timer = invincible_time
	# Twice the hearts in Hero Mode (src/core/hero_mode.gd); the plates of the
	# hero's mail take what they can first (src/core/armor.gd).
	var hearts := Armor.soak(self, HeroMode.blow(amount))
	var away := from_position.direction_to(global_position)
	if away == Vector2.ZERO:
		away = -facing
	if side_view:
		var side := signf(away.x)
		if side == 0.0:
			side = -facing.x
		_knockback = Vector2(side * knockback_speed, 0.0)
		velocity.y = -jump_speed * 0.6
		_jumping = false
	else:
		_knockback = away * knockback_speed
	_knockback_timer = knockback_time
	_walk_velocity = Vector2.ZERO
	_lunge = Vector2.ZERO
	if hearts <= 0:
		# The mail took all of it: pushed back, but no blood.
		shake_camera(2.0, 0.15)
		return
	Gore.spurt(self, global_position + BODY_CENTRE, global_position, away, Gore.RED, 8)
	shake_camera(4.0, 0.25)
	Sound.play(&"player_hurt")
	hurt.emit()
	FloatText.spawn_damage(self, global_position + Vector2(0, -82), hearts, true)
	GameState.damage(hearts)


## Throws the hero back from from_position without hurting them (a burning
## portal does this).
func push_away(from_position: Vector2) -> void:
	var away := from_position.direction_to(global_position)
	if away == Vector2.ZERO:
		away = -facing
	_knockback = away * knockback_speed * 1.5
	_knockback_timer = knockback_time * 1.5
	_walk_velocity = Vector2.ZERO
	_lunge = Vector2.ZERO


## Stops the hero for good (game over). The Game reloads the room after it.
func die() -> void:
	_dead = true
	input_enabled = false
	velocity = Vector2.ZERO
	_end_attack()
	_sprite.visible = true
	_sprite.flip_h = facing.x < 0.0
	_sprite.play(&"fall_side")
	Gore.spurt(self, global_position + BODY_CENTRE, global_position, Vector2.ZERO, Gore.RED, 24)
	Gore.pool(self, global_position, Gore.RED, 18.0)
	# Falls over backwards (around the feet) and fades away.
	var backwards := -1.0 if facing.x >= 0.0 else 1.0
	var tween := create_tween()
	tween.tween_property(_sprite, ^"rotation", backwards * PI / 2.0, 0.4)
	tween.parallel().tween_property(_sprite, ^"modulate:a", 0.0, 1.0)


func _update_timers(delta: float) -> void:
	_shoot_timer = maxf(_shoot_timer - delta, 0.0)
	_bomb_timer = maxf(_bomb_timer - delta, 0.0)
	_invincible_timer = maxf(_invincible_timer - delta, 0.0)
	_knockback_timer = maxf(_knockback_timer - delta, 0.0)
	_coyote_timer = maxf(_coyote_timer - delta, 0.0)
	_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)
	_shoot_pose_timer = maxf(_shoot_pose_timer - delta, 0.0)
	_dash_cooldown_timer = maxf(_dash_cooldown_timer - delta, 0.0)
	_lunge = _lunge.move_toward(Vector2.ZERO, 900.0 * delta)
	if _dash_timer > 0.0:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_end_dash()
	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_end_attack()
			if _attack_queued and input_enabled:
				start_attack()
			elif _spin_timer <= 0.0 and input_enabled and Input.is_action_pressed(&"attack"):
				_charge_timer = 0.0
	_update_spin(delta)


# Charging and spinning. Letting go of a full charge spins; letting go
# early does nothing. During the spin the hero turns round once.
func _update_spin(delta: float) -> void:
	if _spin_timer > 0.0:
		_spin_timer -= delta
		if _spin_timer <= 0.0:
			facing = _facing_before_spin
			return
		var quarter := mini(floori((1.0 - _spin_timer / SPIN_TIME) * 4.0), 3)
		var turns: Array[Vector2] = [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]
		if side_view:
			turns = [Vector2.RIGHT, Vector2.LEFT, Vector2.RIGHT, Vector2.LEFT]
		var start := maxi(turns.find(_facing_before_spin), 0)
		var new_facing := turns[(start + quarter) % 4]
		if new_facing != facing:
			facing = new_facing
			_sprite.stop()
			_sprite.play(_animation_name(&"attack"))
		return
	if _charge_timer < 0.0:
		return
	if not input_enabled or _dead or _dash_timer > 0.0:
		_charge_timer = -1.0
		return
	if Input.is_action_pressed(&"attack"):
		var was_ready := is_spin_ready()
		_charge_timer += delta
		if is_spin_ready() and not was_ready:
			Sound.play(&"spin_ready", 0.0)
			var sparkle := SPARK_SCENE.instantiate() as Poof
			sparkle.end_scale = 1.2
			_spawn_effect(sparkle, global_position + BODY_CENTRE)
		return
	if is_spin_ready() and HeroStats.use_stamina(HeroStats.SPIN_COST):
		spin_attack()
	_charge_timer = -1.0


# 2 with the Golden Edge (bought in the cottage), 3 once Hedda the smith has
# tempered it into the Starmetal Edge, otherwise 1.
func _damage_factor() -> int:
	if not GameState.has_item(Items.SWORD_UPGRADE):
		return 1
	return 3 if GameState.has_flag(Items.SWORD_TEMPERED_FLAG) else 2


# Cuts tall grass and bushes around centre (see Room.cut_plants).
func _cut_plants(centre: Vector2, radius: float) -> void:
	var room := Room.find_room(self)
	if room != null and not side_view:
		room.cut_plants(centre, radius)


# With the Golden Edge, the sword's trail of light is gold instead of cyan;
# with the Starmetal Edge, pale violet.
func _gild(slash: SwordSlash) -> void:
	if _damage_factor() > 2:
		slash.glow_color = Color(0.6, 0.36, 1.0, 0.62)
		slash.core_color = Color(0.82, 0.72, 1.0, 0.95)
	elif _damage_factor() > 1:
		slash.glow_color = Color(1.0, 0.72, 0.2, 0.5)
		slash.core_color = Color(1.0, 0.94, 0.6, 0.9)


func _input_vector() -> Vector2:
	if not input_enabled:
		return Vector2.ZERO
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _speed_factor() -> float:
	var boots := Items.WIND_BOOTS_SPEED if GameState.has_item(Items.WIND_BOOTS) else 1.0
	return (water_speed_factor if _wading else 1.0) * boots


func _top_down_movement(delta: float) -> void:
	if _knockback_timer > 0.0:
		velocity = _knockback
		return
	var direction := _input_vector()
	var top_speed := walk_speed * _speed_factor()
	if _attack_timer > 0.0 or is_charging():
		top_speed *= attack_move_factor
	else:
		_bow.follow(direction, delta)
	var rate := acceleration if direction != Vector2.ZERO else friction
	_walk_velocity = _walk_velocity.move_toward(direction * top_speed, rate * delta)
	velocity = _walk_velocity + _lunge


func _side_view_movement(delta: float) -> void:
	var direction := _input_vector()
	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = coyote_time
		_jumping = false
		_air_dash_used = false
	if input_enabled and Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = jump_buffer_time
	if _knockback_timer > 0.0:
		velocity.x = _knockback.x
	else:
		var rate: float
		if direction.x != 0.0:
			rate = ground_acceleration if on_floor else air_acceleration
			# Turning around is quicker than speeding up.
			if signf(direction.x) != signf(velocity.x):
				rate *= 1.5
		else:
			rate = ground_friction if on_floor else air_friction
		var target := direction.x * run_speed * _speed_factor()
		velocity.x = move_toward(velocity.x, target, rate * delta)
		if direction.x != 0.0 and _attack_timer <= 0.0 and not is_charging():
			facing = Vector2(signf(direction.x), 0.0)
	var holding_jump := input_enabled and Input.is_action_pressed(&"jump")
	var pull := gravity
	if velocity.y > 0.0:
		pull *= fall_gravity_multiplier
	elif _jumping and holding_jump and absf(velocity.y) < apex_speed:
		pull *= apex_gravity_multiplier
	velocity.y = minf(velocity.y + pull * delta, max_fall_speed)
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = -jump_speed
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_jumping = true
		_squash(Vector2(0.85, 1.15))
		_spawn_effect(_make_dust(3, 8.0), global_position)
		Sound.play(&"jump")
	# Letting go of the jump button early makes a smaller jump.
	if _jumping and velocity.y < 0.0 and not holding_jump:
		velocity.y = maxf(velocity.y, -jump_speed * 0.35)
		_jumping = false


func _dash_movement(delta: float) -> void:
	velocity = _dash_direction * dash_speed * _speed_factor()
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.03
		_leave_after_image()


func _end_dash() -> void:
	_dash_timer = 0.0
	if side_view:
		velocity.x = _dash_direction.x * run_speed
		velocity.y = 0.0
	else:
		_walk_velocity = _dash_direction * walk_speed * _speed_factor()


func _on_landed(fall_speed: float) -> void:
	if fall_speed > 250.0:
		_squash(Vector2(1.2, 0.82))
		_spawn_effect(_make_dust(4, 12.0), global_position)
		Sound.play(&"land")


func _handle_buttons() -> void:
	if not input_enabled or _knockback_timer > 0.0:
		return
	# In top-down rooms there is nothing to jump on, so jump dashes too.
	var dash_pressed := Input.is_action_just_pressed(&"dash")
	if not side_view and Input.is_action_just_pressed(&"jump"):
		dash_pressed = true
	if dash_pressed and _can_dash() and HeroStats.use_stamina(HeroStats.DASH_COST):
		start_dash()
		return
	if _dash_timer > 0.0 or is_charging():
		return
	if _attack_timer > 0.0:
		# A press in the second half of a swing starts the next swing at once.
		var late := _attack_timer < attack_time * 0.5
		if late and Input.is_action_just_pressed(&"attack"):
			_attack_queued = true
		return
	if Input.is_action_just_pressed(&"bomb") and _bomb_timer <= 0.0:
		place_bomb()
		return
	if Input.is_action_just_pressed(&"attack") and _talk_or_fish():
		return
	if Input.is_action_just_pressed(&"attack") and GameState.has_item(Items.SWORD):
		if _aim_with_mouse:
			attack_towards(get_global_mouse_position())
		else:
			start_attack()
	elif Input.is_action_just_pressed(&"shoot") and GameState.has_item(Items.BOW):
		if _shoot_timer <= 0.0:
			if _aim_with_mouse:
				shoot_towards(get_global_mouse_position())
			else:
				shoot_arrow()


# Next to a villager the sword button talks; by any water with the fishing
# rod it casts a line. True when it did one of these.
func _talk_or_fish() -> bool:
	var villager := Villager.next_to(self)
	if villager != null:
		villager.start_talking()
		return true
	var aim := get_global_mouse_position() if _aim_with_mouse else Vector2.INF
	return FishingLine.try_cast(self, aim)


# In front of the hero's feet, but never inside a wall.
func _bomb_spot() -> Vector2:
	var start := global_position + (Vector2(0, -10) if side_view else Vector2(0, -2))
	var reach := Vector2(signf(facing.x) if facing.x != 0.0 else 1.0, 0.0) if side_view else facing
	reach *= 18.0
	var query := PhysicsRayQueryParameters2D.create(start, start + reach, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var spot := start + reach
	if not hit.is_empty():
		spot = (hit["position"] as Vector2) - reach.normalized() * 8.0
	if side_view:
		spot.y = global_position.y - 2.0
	return spot


func _face_towards(target: Vector2) -> void:
	var aim := target - (global_position + BODY_CENTRE)
	if side_view:
		if absf(aim.x) > 0.5:
			facing = Vector2(signf(aim.x), 0.0)
	elif aim.length() > 0.5:
		if absf(aim.x) >= absf(aim.y):
			facing = Vector2(signf(aim.x), 0.0)
		else:
			facing = Vector2(0.0, signf(aim.y))


func _can_dash() -> bool:
	if _dash_cooldown_timer > 0.0 or _dash_timer > 0.0:
		return false
	return not side_view or is_on_floor() or not _air_dash_used


func _hit_with_sword() -> void:
	if _attack_timer <= 0.0 or not _sword_hitbox.monitoring:
		return
	if EnemyShot.bat_back_all(_sword_hitbox) > 0:
		_hit_stop()
	for body: Node2D in _sword_hitbox.get_overlapping_bodies():
		if body in _hit_this_swing or not body.has_method(&"take_hit"):
			continue
		_hit_this_swing.append(body)
		var base := _combo.damage(sword_damage * _damage_factor())
		var damage := HeroStats.strike(base + DayNight.moon_bonus(self), body)
		body.call(&"take_hit", damage, global_position, &"sword")
		_on_sword_hit(body)


func _on_sword_hit(body: Node2D) -> void:
	var spark := SPARK_SCENE.instantiate() as Poof
	spark.end_scale = 1.6
	var chest := global_position + Vector2(0, -30)
	_spawn_effect(spark, chest.lerp(body.global_position + Vector2(0, -20), 0.6))
	var weight := _combo.on_hit(body)
	shake_camera(2.0 * weight, 0.12 * weight)
	Sound.play(&"sword_hit", 0.05, 0.0, _combo.pitch())
	_hit_stop(weight)


# Freezes the whole game for a moment (it still counts real time), but only
# for a heavy blow: a finisher, a counter or the blow that beats a creature.
# A plain hit never stops the game, so a fight keeps flowing. weight: how
# many times as long as Hit Stop Time; 1 or less is a plain hit.
func _hit_stop(weight: float = 1.0) -> void:
	if hit_stop_time <= 0.0 or weight <= 1.0:
		return
	Engine.time_scale = 0.05
	# A method, not await: if the hero is gone before the timer ends (a room
	# change), the connection simply disappears and _exit_tree has already
	# reset the time.
	var timer := get_tree().create_timer(hit_stop_time * weight, true, false, true)
	timer.timeout.connect(_end_hit_stop)


func _end_hit_stop() -> void:
	Engine.time_scale = 1.0


func _end_attack() -> void:
	_attack_timer = 0.0
	_sword_hitbox.set_deferred(&"monitoring", false)


func _check_hazards() -> void:
	if _invincible_timer > 0.0 or _dash_timer > 0.0:
		return
	var room := Room.find_room(self)
	if room == null:
		return
	var feet := global_position + Vector2(0, -3)
	var points: Array[Vector2] = [feet]
	if side_view:
		points.append(global_position + Vector2(0, -24))
	for point: Vector2 in points:
		if room.is_hazard_at(point):
			var source := point + Vector2(0, 8)
			if not side_view:
				source = point + velocity.normalized() * 8.0
			take_damage(1, source)
			return


func _check_hurtbox() -> void:
	if _invincible_timer > 0.0 or _dash_timer > 0.0 or _dead:
		return
	for body: Node2D in _hurtbox.get_overlapping_bodies():
		var enemy := body as Enemy
		if enemy != null and enemy.is_harmful():
			take_damage(enemy.contact_damage, enemy.global_position)
			return
	for area: Area2D in _hurtbox.get_overlapping_areas():
		var harmful := area as HarmfulArea
		if harmful != null and not HeroShield.try_block(self, harmful):
			take_damage(harmful.damage, harmful.global_position)
			harmful.on_hit_player()
			return


# Notices stepping into and out of water, and moves the water line.
func _update_wading() -> void:
	var room := Room.find_room(self)
	var line := NO_WATER_LINE
	var surface_spot := global_position
	if room != null:
		if side_view:
			var surface := room.water_surface_y(global_position + Vector2(0, -4))
			if surface != INF:
				line = surface - global_position.y
				surface_spot = Vector2(global_position.x, surface)
		elif room.is_water_at(global_position + Vector2(0, -3)):
			line = -WADING_DEPTH
	var now_wading := line != NO_WATER_LINE
	if now_wading and not _wading:
		_spawn_effect(Splash.new(), surface_spot)
		Sound.play(&"splash")
		_ripple_timer = 0.0
	_wading = now_wading
	var water_material := _sprite.material as ShaderMaterial
	if water_material != null:
		water_material.set_shader_parameter(&"water_line", line)
	if _wading:
		_ripple_timer -= get_physics_process_delta_time()
		if _ripple_timer <= 0.0:
			var moving := absf(velocity.x) > 20.0 or (not side_view and velocity.length() > 20.0)
			_ripple_timer = 0.22 if moving else 0.7
			# A little above the feet, so the hero is drawn over the ring.
			_spawn_effect(Ripple.new(), surface_spot + Vector2(0, -1))


func _update_effects(delta: float) -> void:
	# Dust from the hero's feet while running on solid ground.
	_dust_timer -= delta
	var running := not _wading and velocity.length() > 120.0 and _dash_timer <= 0.0
	if side_view:
		running = running and is_on_floor()
	if running and _dust_timer <= 0.0:
		_dust_timer = 0.28
		_spawn_effect(_make_dust(2, 6.0), global_position)
	# Screen shake.
	if _shake_timer > 0.0:
		_shake_timer = maxf(_shake_timer - delta, 0.0)
		var strength := _shake_strength * _shake_timer / _shake_time
		var jolt := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength
		_camera.offset = jolt.round()
	else:
		_camera.offset = Vector2.ZERO


func _make_dust(puffs: int, spread: float) -> Dust:
	var dust := Dust.new()
	dust.puffs = puffs
	dust.spread = spread
	return dust


func _spawn_effect(effect: Node2D, at: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		effect.free()
		return
	parent.add_child(effect)
	effect.global_position = at


func _leave_after_image() -> void:
	var frames := _sprite.sprite_frames
	if frames == null or not frames.has_animation(_sprite.animation):
		return
	var copy := AfterImage.new()
	copy.texture = frames.get_frame_texture(_sprite.animation, _sprite.frame)
	copy.offset = _sprite.offset
	copy.flip_h = _sprite.flip_h
	# A little above the feet, so the hero is drawn over his own trail.
	_spawn_effect(copy, global_position + Vector2(0, -1))


func _squash(amount: Vector2) -> void:
	if _squash_tween != null:
		_squash_tween.kill()
	_sprite.scale = amount
	_squash_tween = create_tween()
	_squash_tween.tween_property(_sprite, ^"scale", Vector2.ONE, 0.14)


func _update_looks(_delta: float) -> void:
	if facing.x != 0.0:
		_sprite.flip_h = facing.x < 0.0
	elif not side_view:
		# Front and back pictures are never mirrored.
		_sprite.flip_h = false
	_sprite.speed_scale = 2.0 if _dash_timer > 0.0 else 1.0
	if _attack_timer <= 0.0:
		_play(_movement_animation())
	# Blinks while it cannot be hurt; with FLASHING off in OPTIONS it is see-
	# through instead.
	var blinking := _invincible_timer > 0.0
	_sprite.visible = not blinking or not Settings.flashing or fmod(_invincible_timer, 0.12) > 0.06
	_sprite.modulate.a = 0.45 if blinking and not Settings.flashing else 1.0
	# Charging a spin: the hero glows brighter, then flashes when it is ready
	# (glows steadily with FLASHING off).
	if is_spin_ready():
		var flash := Settings.flashing and fmod(_charge_timer, 0.16) < 0.08
		_sprite.self_modulate = Color(1.7, 1.7, 1.3) if flash else Color(1.35, 1.35, 1.4)
	elif is_charging():
		var glow := _charge_timer / spin_charge_time
		_sprite.self_modulate = Color.WHITE.lerp(Color(1.25, 1.25, 1.5), glow)
	else:
		_sprite.self_modulate = Color.WHITE


# "attack" -> "attack_up", "attack_down" or "attack_side" for the facing.
func _animation_name(action: StringName) -> StringName:
	if side_view or facing.x != 0.0:
		return StringName(String(action) + "_side")
	return StringName(String(action) + ("_up" if facing.y < 0.0 else "_down"))


func _movement_animation() -> StringName:
	if _shoot_pose_timer > 0.0:
		return _animation_name(&"shoot")
	if side_view and not is_on_floor() and _dash_timer <= 0.0:
		return &"jump_side" if velocity.y < 0.0 else &"fall_side"
	var moving := velocity.length() > 10.0 if not side_view else absf(velocity.x) > 10.0
	if _dash_timer > 0.0 or (moving and _knockback_timer <= 0.0):
		return _animation_name(&"walk")
	return _animation_name(&"idle")


func _play(animation_name: StringName) -> void:
	if _sprite.animation != animation_name:
		_sprite.play(animation_name)
	elif not _sprite.is_playing() and _sprite.sprite_frames.get_animation_loop(animation_name):
		# A looping animation that was stopped starts again; one that plays
		# once (a swing, a shot) stays on its last frame.
		_sprite.play(animation_name)
