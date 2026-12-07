class_name Springboard
extends StaticBody2D
## A wooden board on an iron spring, for side-view rooms. A hero who lands on
## it (or walks onto it) is thrown high into the air, much higher than a
## jump: about five tiles, or about seven with the jump button held. Like a
## plank, it can be jumped through from below. Its position is the middle of
## its wooden foot, on the floor.

## Where the top of the board is, above the floor (pixels).
const BOARD_TOP := -19.0
const REST_FRAME := 0
const PRESSED_FRAME := 1
const SPRUNG_FRAME := 2
## Seconds the throw keeps pushing up, so a jump pressed at the moment of
## landing cannot make it smaller.
const PUSH_TIME := 0.1
## Seconds before it can throw again.
const COOLDOWN := 0.3

## How fast the hero is thrown up, in pixels per second (a jump is 480).
@export var bounce_speed: float = 620.0
## With the jump button held, the throw is this many times as fast.
@export var jump_boost: float = 1.2

## How many times it threw the hero (the tests read it).
var bounces: int = 0

var _hero: Player = null
var _push_speed: float = 0.0
var _push_timer: float = 0.0
var _cooldown: float = 0.0
var _since_throw: float = 1.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _top: Area2D = $Top


func _ready() -> void:
	# Runs after the hero has moved each frame, so the throw has the last word.
	process_physics_priority = 10


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	_since_throw += delta
	if _cooldown <= 0.0:
		var hero := _hero_landing()
		if hero != null:
			throw(hero)
	if _push_timer > 0.0:
		_push_timer -= delta
		if is_instance_valid(_hero) and _hero.velocity.y > -_push_speed:
			_hero.velocity.y = -_push_speed
	if _since_throw < 0.06:
		_sprite.frame = PRESSED_FRAME
	elif _since_throw < 0.3:
		_sprite.frame = SPRUNG_FRAME
	else:
		_sprite.frame = REST_FRAME


## Throws the hero up into the air.
func throw(hero: Player) -> void:
	_hero = hero
	_push_speed = bounce_speed
	if hero.input_enabled and Input.is_action_pressed(&"jump"):
		_push_speed *= jump_boost
	hero.velocity.y = -_push_speed
	_push_timer = PUSH_TIME
	_cooldown = COOLDOWN
	_since_throw = 0.0
	bounces += 1
	Sound.play(&"spring", 0.08)
	_sprite.scale = Vector2(1.2, 0.8)
	create_tween().tween_property(_sprite, ^"scale", Vector2.ONE, 0.25)


# The hero, when they are landing on the board or standing on it; else null.
func _hero_landing() -> Player:
	var top := global_position.y + BOARD_TOP
	for body: Node2D in _top.get_overlapping_bodies():
		var hero := body as Player
		if hero == null or not hero.side_view or hero.velocity.y < -1.0:
			continue
		var feet := hero.global_position.y
		if feet >= top - 14.0 and feet <= top + 3.0:
			return hero
	return null
