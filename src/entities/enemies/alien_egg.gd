class_name AlienEgg
extends Enemy
## A crystal egg (a cocoon of pink crystal) in the hatchery. It never moves
## and touching it does not hurt, but while the hero is near it swells, cracks
## and lets out a hatchling every few seconds, with only a few of its brood
## out at once.
## A few hits burst it for good.

const HATCHLING_SCENE: PackedScene = preload("res://src/entities/enemies/alien_hatchling.tscn")
const GOO_COLOR := Color(0.55, 0.3, 0.7)
## Seconds before a hatch that the egg starts to swell, and that it shows
## its crack after one.
const SWELL_TIME := 0.8
const CRACK_TIME := 0.3

## Seconds between two hatchlings.
@export var hatch_time: float = 4.0
## Seconds before the first hatchling once the hero comes near.
@export var first_hatch: float = 1.5
## Hatchlings of this egg that may be out at the same time.
@export var max_brood: int = 2
## The egg only hatches while the hero is closer than this (pixels).
@export var wake_distance: float = 260.0

## Hatchlings let out so far (the tests read it).
var hatched: int = 0

var _timer: float = 0.0
var _crack_timer: float = 0.0
var _brood: Array[AlienHatchling] = []


func _enemy_ready() -> void:
	_timer = first_hatch


func _move(delta: float) -> void:
	velocity = Vector2.ZERO
	_crack_timer = maxf(_crack_timer - delta, 0.0)
	var hero := find_player()
	var near := hero != null and global_position.distance_to(hero.global_position) < wake_distance
	if near and brood().size() < max_brood:
		_timer -= delta
		if _timer <= 0.0:
			hatch()
	# Resting, swelling (with a throb) or showing its crack.
	var swelling := near and _timer < SWELL_TIME and brood().size() < max_brood
	_sprite.frame = 2 if _crack_timer > 0.0 else (1 if swelling else 0)
	var throb := 1.0 + (0.04 * sin(_timer * 30.0) if swelling else 0.0)
	_sprite.scale = Vector2(throb, 2.0 - throb)


## Touching an egg does not hurt.
func is_harmful() -> bool:
	return false


## Lets out a hatchling now (the tests use it).
func hatch() -> AlienHatchling:
	_timer = hatch_time
	_crack_timer = CRACK_TIME
	var worm := HATCHLING_SCENE.instantiate() as AlienHatchling
	worm.position = position + Vector2(randf_range(-8.0, 8.0), 16.0)
	get_parent().add_child(worm)
	_brood.append(worm)
	hatched += 1
	Sound.play(&"egg_hatch", 0.1)
	_splash(6)
	return worm


## The hatchlings of this egg that are still alive.
func brood() -> Array[AlienHatchling]:
	var alive: Array[AlienHatchling] = []
	for worm: AlienHatchling in _brood:
		if is_instance_valid(worm) and worm.is_alive():
			alive.append(worm)
	_brood = alive
	return alive


func _on_death() -> void:
	_splash(16)


func _splash(pieces: int) -> void:
	var goo := Debris.new()
	goo.color = GOO_COLOR
	goo.pieces = pieces
	goo.speed = 110.0
	goo.lifetime = 0.5
	goo.spread = Vector2(10, 8)
	goo.position = position + Vector2(0, -18)
	get_parent().add_child.call_deferred(goo)
