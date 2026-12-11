class_name HeroSprint
extends Node
## Running on after a dash. A child of the hero (player.tscn). Every dash
## starts with a burst of wind streaks (dash_burst.gd). When a dash
## ends while a direction is held, the hero keeps SPRINTING: Sprint Factor
## times as fast as walking, legs moving faster, with a faint blue trail.
## Letting go of the direction, a swing, a shot or a hurt ends it.

const SPRINT_FACTOR := 1.45
## How much faster the legs move while sprinting.
const LEG_SPEED := 1.5
## Seconds between the copies of the hero left in the trail.
const TRAIL_EVERY := 0.06
const TRAIL_COLOR := Color(0.45, 0.78, 1.0, 0.55)

## True while sprinting.
var sprinting: bool = false

var _was_dashing: bool = false
var _trail_timer: float = 0.0

@onready var _hero: Player = get_parent() as Player
@onready var _sprite: AnimatedSprite2D = get_node(^"../Sprite") as AnimatedSprite2D


func _ready() -> void:
	# After the hero's own update, so the leg speed set here stays.
	process_physics_priority = 1
	_hero.attacked.connect(stop)
	_hero.arrow_shot.connect(stop)
	_hero.hurt.connect(stop)


## How many times as fast as walking the hero goes.
func factor() -> float:
	return SPRINT_FACTOR if sprinting else 1.0


func stop() -> void:
	sprinting = false


func _physics_process(delta: float) -> void:
	var dashing := _hero.is_dashing()
	if dashing and not _was_dashing:
		_burst()
	if _was_dashing and not dashing:
		sprinting = _holding()
	_was_dashing = dashing
	if not sprinting:
		return
	if not _holding() or _hero.is_dead() or _hero.is_wading():
		stop()
		return
	_sprite.speed_scale = LEG_SPEED
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = TRAIL_EVERY
		_leave_trail()


func _burst() -> void:
	var parent := _hero.get_parent()
	if parent == null or _hero.velocity == Vector2.ZERO:
		return
	var burst := DashBurst.new()
	burst.direction = _hero.velocity.normalized()
	parent.add_child(burst)
	burst.global_position = _hero.global_position


func _holding() -> bool:
	if not _hero.input_enabled:
		return false
	var held := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _hero.side_view:
		return absf(held.x) > 0.3
	return held.length() > 0.3


func _leave_trail() -> void:
	var frames := _sprite.sprite_frames
	var parent := _hero.get_parent()
	if frames == null or parent == null or not frames.has_animation(_sprite.animation):
		return
	var copy := AfterImage.new()
	copy.texture = frames.get_frame_texture(_sprite.animation, _sprite.frame)
	copy.offset = _sprite.offset
	copy.flip_h = _sprite.flip_h
	copy.tint = TRAIL_COLOR
	parent.add_child(copy)
	copy.global_position = _hero.global_position + Vector2(0, -1)
