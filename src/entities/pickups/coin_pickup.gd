class_name CoinPickup
extends Area2D
## A spinning coin. Touching it adds its value to the hero's coins. When the
## hero comes close, the coin flies to them, faster and faster. A coin left
## by a creature or a pot hops out of it. Coins picked up one right after
## another ring higher and higher.

## Seconds a dropped coin takes to hop out, and how high it hops, in pixels.
const HOP_TIME := 0.32
const HOP_HEIGHT := 14.0
## Coins picked up within this many seconds of the last one ring higher: by
## this much each, for at most this many coins.
const CHAIN_TIME := 0.8
const CHAIN_STEP := 0.06
const CHAIN_LENGTH := 12
## How much faster a coin flies for each second it has been flying.
const PULL_GAIN := 5.0
const GLINT_COLOR := Color(1.0, 0.9, 0.45)

static var _chain: int = 0
static var _chain_time: int = -100000

## Coins given.
@export var value: int = 1
## Seconds before it disappears. 0 = it stays forever.
@export var lifetime: float = 0.0
## The coin starts flying to the hero from this far away, in pixels.
@export var pull_distance: float = 56.0
@export var pull_speed: float = 240.0

var _age: float = 0.0
var _pulled: float = 0.0
var _taken: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_sprite.frame = int(_age * 8.0) % _sprite.hframes
	_sprite.position.y = roundf(sin(_age * 4.0) * 2.0) - 8.0 - hop_height(_age, lifetime)
	if lifetime > 0.0:
		var left := lifetime - _age
		if left <= 0.0:
			queue_free()
			return
		if left < 2.0:
			# Blink during the last two seconds.
			_sprite.visible = fmod(left, 0.2) > 0.1
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero != null and _age > 0.3:
		var target := hero.global_position + Vector2(0, -16)
		if global_position.distance_to(target) < pull_distance:
			_pulled += delta
			var speed := pull_speed * (1.0 + PULL_GAIN * _pulled)
			global_position = global_position.move_toward(target, speed * delta)
			if global_position.distance_to(target) < 2.0:
				# There: picked up, even if it never touched the hero's feet.
				_on_body_entered(hero)
		else:
			_pulled = 0.0


## How high a dropped thing (one with a lifetime) is in its hop out of a
## beaten creature, age seconds after it appeared.
static func hop_height(age: float, lifetime_given: float) -> float:
	if lifetime_given <= 0.0 or age >= HOP_TIME:
		return 0.0
	return roundf(sin(PI * age / HOP_TIME) * HOP_HEIGHT)


## How high the next coin of a chain rings (1: as it is), counting it.
static func chain_pitch() -> float:
	var now := Time.get_ticks_msec()
	_chain = _chain + 1 if now - _chain_time < CHAIN_TIME * 1000.0 else 0
	_chain_time = now
	return 1.0 + CHAIN_STEP * mini(_chain, CHAIN_LENGTH)


## A little burst of sparks where something was picked up (at spot, in the
## room of node).
static func glint(node: Node2D, spot: Vector2, color: Color) -> void:
	var room := node.get_parent()
	if room == null:
		return
	var sparks := HitSparks.new()
	sparks.direction = Vector2.UP
	sparks.color = color
	sparks.flash = false
	room.add_child(sparks)
	sparks.global_position = spot


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group(&"player"):
		return
	_taken = true
	_collect()
	queue_free()


# What picking it up gives (the scrap pickup gives scrap instead).
func _collect() -> void:
	GameState.add_coins(value)
	Sound.play(&"coin", 0.0, 0.0, chain_pitch())
	glint(self, global_position + Vector2(0, -8), GLINT_COLOR)
