class_name Player
extends CharacterBody2D
## The hero. Works in both kinds of rooms:
## - top-down rooms: walks in eight directions and swings the sword in four;
## - side-view rooms: runs, jumps and falls, and swings left or right.
## Hearts and items are kept in GameState, so they survive room changes.
## The pictures are animations in assets/sprites/player/hero_frames.tres:
## idle, run, jump, fall, attack_side, attack_up, attack_down and shoot.
## They face right; the hero mirrors them to face left.

## The sword was swung.
signal attacked
## An arrow was shot.
signal arrow_shot
## The hero lost a heart.
signal hurt

const ARROW_SCENE: PackedScene = preload("res://src/entities/projectiles/arrow.tscn")

@export_group("Top-down rooms")
## Walking speed in pixels per second.
@export var walk_speed: float = 115.0

@export_group("Side-view rooms")
@export var run_speed: float = 130.0
## Starting speed of a jump. Higher = higher jumps.
@export var jump_speed: float = 430.0
@export var gravity: float = 1100.0
@export var max_fall_speed: float = 520.0
## A jump still works this many seconds after walking off a ledge.
@export var coyote_time: float = 0.1
## A jump pressed this many seconds before landing still happens on landing.
@export var jump_buffer_time: float = 0.12

@export_group("Combat")
@export var sword_damage: int = 1
## How long one sword swing lasts, in seconds.
@export var attack_time: float = 0.22
## Seconds between two arrows.
@export var shoot_cooldown: float = 0.35
## Seconds the hero holds the bow out after a shot.
@export var shoot_pose_time: float = 0.25
## Seconds the hero blinks and cannot be hurt after a hit.
@export var invincible_time: float = 1.0
@export var knockback_speed: float = 200.0
@export var knockback_time: float = 0.15

## True in side-view rooms. The Game sets it before the hero enters a room.
var side_view: bool = false
## When false the hero ignores the controls (room changes, game over).
var input_enabled: bool = true
## The direction the hero looks at. Swings and arrows go this way.
var facing: Vector2 = Vector2.DOWN

var _attack_timer: float = 0.0
var _shoot_timer: float = 0.0
var _invincible_timer: float = 0.0
var _knockback_timer: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _jumping: bool = false
var _shoot_pose_timer: float = 0.0
var _dead: bool = false
var _hit_this_swing: Array[Node2D] = []

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _top_down_shape: CollisionShape2D = $TopDownShape
@onready var _side_view_shape: CollisionShape2D = $SideViewShape
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _sword_pivot: Node2D = $SwordPivot
@onready var _sword_hitbox: Area2D = $SwordPivot/SwordHitbox
@onready var _camera: Camera2D = $Camera2D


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
	_sprite.play(&"idle")
	_camera.make_current()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_update_timers(delta)
	if side_view:
		_side_view_movement(delta)
	else:
		_top_down_movement()
	move_and_slide()
	_handle_buttons()
	_hit_with_sword()
	_check_hazards()
	_check_hurtbox()
	_update_looks(delta)


## Keeps the camera inside the room.
func set_camera_limits(bounds: Rect2) -> void:
	_camera.limit_left = floori(bounds.position.x)
	_camera.limit_top = floori(bounds.position.y)
	_camera.limit_right = floori(bounds.end.x)
	_camera.limit_bottom = floori(bounds.end.y)
	_camera.reset_smoothing()


func is_attacking() -> bool:
	return _attack_timer > 0.0


func is_invincible() -> bool:
	return _invincible_timer > 0.0


func is_dead() -> bool:
	return _dead


## Swings the sword in the facing direction (needs the sword item).
func start_attack() -> void:
	_attack_timer = attack_time
	_hit_this_swing.clear()
	_sword_pivot.rotation = facing.angle() + PI / 2.0
	_sword_hitbox.set_deferred(&"monitoring", true)
	_shoot_pose_timer = 0.0
	# stop() first, so a swing right after another one starts at frame 0.
	_sprite.stop()
	_sprite.play(_attack_animation())
	attacked.emit()


## Shoots an arrow in the facing direction (needs the bow item).
func shoot_arrow() -> void:
	_shoot_timer = shoot_cooldown
	var arrow := ARROW_SCENE.instantiate() as Arrow
	arrow.direction = facing
	if side_view:
		# Side view: the arrow really flies at chest height.
		arrow.position = position + Vector2(0, -44) + facing * 14.0
	else:
		# Top-down: it flies along the ground, where the walls are, and is
		# drawn at chest height.
		arrow.position = position + Vector2(0, -8) + facing * 14.0
		arrow.visual_height = 34.0
	get_parent().add_child(arrow)
	if facing.x != 0.0:
		_shoot_pose_timer = shoot_pose_time
	arrow_shot.emit()


## Loses hearts and gets pushed away from from_position.
func take_damage(amount: int, from_position: Vector2) -> void:
	if _dead or _invincible_timer > 0.0:
		return
	_invincible_timer = invincible_time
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
	hurt.emit()
	GameState.damage(amount)


## Stops the hero for good (game over). The Game reloads the room after it.
func die() -> void:
	_dead = true
	input_enabled = false
	velocity = Vector2.ZERO
	_end_attack()
	_sprite.visible = true
	_sprite.play(&"fall")
	# Falls over backwards (around the feet) and fades away.
	var backwards := -1.0 if facing.x >= 0.0 else 1.0
	var tween := create_tween()
	tween.tween_property(_sprite, ^"rotation", backwards * PI / 2.0, 0.4)
	tween.parallel().tween_property(_sprite, ^"modulate:a", 0.0, 1.0)


func _update_timers(delta: float) -> void:
	_shoot_timer = maxf(_shoot_timer - delta, 0.0)
	_invincible_timer = maxf(_invincible_timer - delta, 0.0)
	_knockback_timer = maxf(_knockback_timer - delta, 0.0)
	_coyote_timer = maxf(_coyote_timer - delta, 0.0)
	_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)
	_shoot_pose_timer = maxf(_shoot_pose_timer - delta, 0.0)
	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_end_attack()


func _input_vector() -> Vector2:
	if not input_enabled:
		return Vector2.ZERO
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _top_down_movement() -> void:
	if _knockback_timer > 0.0:
		velocity = _knockback
		return
	var direction := _input_vector()
	var speed := walk_speed
	if _attack_timer > 0.0:
		speed *= 0.25
	else:
		_update_facing(direction)
	velocity = direction * speed


func _side_view_movement(delta: float) -> void:
	var direction := _input_vector()
	if is_on_floor():
		_coyote_timer = coyote_time
		_jumping = false
	if input_enabled and Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = jump_buffer_time
	if _knockback_timer > 0.0:
		velocity.x = _knockback.x
	else:
		velocity.x = direction.x * run_speed
		if direction.x != 0.0 and _attack_timer <= 0.0:
			facing = Vector2(signf(direction.x), 0.0)
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = -jump_speed
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_jumping = true
	# Letting go of the jump button early makes a smaller jump.
	var holding_jump := input_enabled and Input.is_action_pressed(&"jump")
	if _jumping and velocity.y < 0.0 and not holding_jump:
		velocity.y = maxf(velocity.y, -jump_speed * 0.35)
		_jumping = false


func _update_facing(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	if absf(direction.x) > absf(direction.y) + 0.01:
		facing = Vector2(signf(direction.x), 0.0)
	elif absf(direction.y) > absf(direction.x) + 0.01:
		facing = Vector2(0.0, signf(direction.y))
	elif facing.dot(direction) <= 0.0:
		# Exactly diagonal: keep the old facing if it still points that way.
		facing = Vector2(signf(direction.x), 0.0)


func _handle_buttons() -> void:
	if not input_enabled or _knockback_timer > 0.0 or _attack_timer > 0.0:
		return
	if Input.is_action_just_pressed(&"attack") and GameState.has_item(Items.SWORD):
		start_attack()
	elif Input.is_action_just_pressed(&"shoot") and GameState.has_item(Items.BOW):
		if _shoot_timer <= 0.0:
			shoot_arrow()


func _hit_with_sword() -> void:
	if _attack_timer <= 0.0 or not _sword_hitbox.monitoring:
		return
	for body: Node2D in _sword_hitbox.get_overlapping_bodies():
		if body in _hit_this_swing or not body.has_method(&"take_hit"):
			continue
		_hit_this_swing.append(body)
		body.call(&"take_hit", sword_damage, global_position, &"sword")


func _end_attack() -> void:
	_attack_timer = 0.0
	_sword_hitbox.set_deferred(&"monitoring", false)


func _check_hazards() -> void:
	if _invincible_timer > 0.0:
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
	if _invincible_timer > 0.0 or _dead:
		return
	for body: Node2D in _hurtbox.get_overlapping_bodies():
		var enemy := body as Enemy
		if enemy != null and enemy.is_harmful():
			take_damage(enemy.contact_damage, enemy.global_position)
			return
	for area: Area2D in _hurtbox.get_overlapping_areas():
		var harmful := area as HarmfulArea
		if harmful != null:
			take_damage(harmful.damage, harmful.global_position)
			harmful.on_hit_player()
			return


func _update_looks(_delta: float) -> void:
	if facing.x != 0.0:
		_sprite.flip_h = facing.x < 0.0
	if _attack_timer <= 0.0:
		_play(_movement_animation())
	if _invincible_timer > 0.0:
		_sprite.visible = fmod(_invincible_timer, 0.12) > 0.06
	else:
		_sprite.visible = true


func _attack_animation() -> StringName:
	if facing.y < 0.0:
		return &"attack_up"
	if facing.y > 0.0:
		return &"attack_down"
	return &"attack_side"


func _movement_animation() -> StringName:
	if _shoot_pose_timer > 0.0:
		return &"shoot"
	if side_view and not is_on_floor():
		return &"jump" if velocity.y < 0.0 else &"fall"
	if velocity.length() > 1.0 and _knockback_timer <= 0.0:
		return &"run"
	return &"idle"


func _play(animation_name: StringName) -> void:
	if _sprite.animation != animation_name or not _sprite.is_playing():
		_sprite.play(animation_name)
