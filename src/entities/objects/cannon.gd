class_name Cannon
extends StaticBody2D
## A corsair cannon on its carriage (Blackgale Fort). It fires a cannonball
## straight ahead every Interval seconds while the hero is near; the fuse
## fizzes for a moment before each shot. A cannonball hurts the hero for two
## hearts and stops at walls, crates and barrels. A swing of the sword bats
## it back the way it came, straight into the cannon, which it wrecks; a
## bomb's blast wrecks a cannon too. A wrecked cannon is back on the next
## visit (the corsairs mend it).
##
## The node's position is the bottom middle of its tile. Aim says which way
## it fires (down, up, left or right); the picture
## (assets/sprites/objects/cannon.png, drawn by
## raw_assets/sprites/make_fort_art.py) is turned to match.

const BALL_SCENE: PackedScene = preload("res://src/entities/projectiles/cannonball.tscn")
const POOF_SCENE: PackedScene = preload("res://src/effects/poof.tscn")
const FIRE_FRAME := 1
## How long the fuse fizzes before a shot (seconds).
const FUSE_TIME := 0.6
const KICK_TIME := 0.18
const SMOKE_COLOR := Color(0.78, 0.8, 0.88)
const SPARK_COLOR := Color(1.0, 0.85, 0.35)
const WOOD_COLOR := Color(0.67, 0.39, 0.25)
const IRON_COLOR := Color(0.35, 0.39, 0.56)

## The way it fires: Vector2.DOWN, UP, LEFT or RIGHT.
@export var aim: Vector2 = Vector2.DOWN
## Seconds between two shots.
@export var interval: float = 2.4
## Seconds before its first shot, so cannons side by side take turns.
@export var delay: float = 0.0
@export var shot_speed: float = 190.0
## It only fires while the hero is this close (pixels).
@export var reach: float = 420.0

## Shots fired so far (the tests read it).
var shots: int = 0

var _timer: float = 0.0
var _kick: float = 0.0
var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	_timer = interval + delay
	_sprite.rotation = aim.angle() - PI / 2.0


func _physics_process(delta: float) -> void:
	_age += delta
	_kick = maxf(_kick - delta, 0.0)
	_sprite.frame = FIRE_FRAME if _kick > 0.0 else 0
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	var near := hero != null and global_position.distance_to(hero.global_position) < reach
	if not near:
		_timer = maxf(_timer, FUSE_TIME + 0.2)
		queue_redraw()
		return
	_timer -= delta
	if _timer <= 0.0:
		fire()
	queue_redraw()


## Wrecks the cannon: it bursts into splinters and fires no more.
func wreck() -> void:
	if is_queued_for_deletion():
		return
	var parent := get_parent()
	var centre := position + Vector2(0, -16)
	var poof := POOF_SCENE.instantiate() as Poof
	poof.end_scale = 3.5
	poof.position = centre
	parent.add_child.call_deferred(poof)
	for colour: Color in [WOOD_COLOR, IRON_COLOR]:
		var bits := Debris.new()
		bits.color = colour
		bits.pieces = 10
		bits.spread = Vector2(10, 10)
		bits.position = centre
		parent.add_child.call_deferred(bits)
	Sound.play(&"bomb_explode", 0.05, -4.0)
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	if hero != null:
		hero.shake_camera(3.0, 0.2)
	queue_free()


## A bomb's blast wrecks it; nothing else harms it.
func take_hit(_damage: int, _from_position: Vector2, kind: StringName) -> void:
	if kind == &"bomb":
		wreck()


## Fires one cannonball now (the tests call it).
func fire() -> void:
	_timer = interval
	_kick = KICK_TIME
	shots += 1
	var muzzle := position + Vector2(0, -16) + aim * 22.0
	var ball := BALL_SCENE.instantiate() as EnemyShot
	ball.direction = aim
	ball.speed = shot_speed
	ball.position = muzzle + Vector2(0, 6)
	get_parent().add_child(ball)
	var poof := POOF_SCENE.instantiate() as Poof
	poof.position = muzzle
	get_parent().add_child(poof)
	var smoke := Debris.new()
	smoke.color = SMOKE_COLOR
	smoke.pieces = 6
	smoke.speed = 50.0
	smoke.lifetime = 0.5
	smoke.spread = Vector2(4, 4)
	smoke.position = muzzle
	get_parent().add_child(smoke)
	Sound.play(&"bomb_explode", 0.1, -10.0, 1.35)


func _draw() -> void:
	if _timer > FUSE_TIME:
		return
	# The fuse fizzing at the back of the barrel.
	var fuse := Vector2(0, -16) - aim * 13.0
	var flicker := 1.5 + 1.5 * absf(sin(_age * 40.0))
	draw_circle(fuse, flicker, SPARK_COLOR)
	draw_circle(fuse + Vector2(sin(_age * 23.0), -cos(_age * 31.0)) * 3.0, 1.0, Color.WHITE)
