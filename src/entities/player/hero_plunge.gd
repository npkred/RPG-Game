class_name HeroPlunge
extends Area2D
## The plunge: in a side-view room, down and the sword button in the air turn
## Hydra's sword down, and Hydra drops like a stone. A child of the hero
## (player.tscn): the hero asks start() at the start of every swing.
##
## A creature under the blade is hit twice as hard as by a plain swing, and
## Hydra bounces off it, high enough to plunge again. Landing on the ground
## shakes it: creatures standing close are hit and thrown back. The hits count
## in the sword's streak (hero_combo.gd).

## How fast Hydra falls during a plunge, and bounces up off a creature
## (pixels per second).
const FALL_SPEED := 560.0
const BOUNCE_SPEED := 380.0
## How much harder than a plain swing the blade hits.
const DAMAGE_FACTOR := 2
## Landing: how far (pixels) the shake reaches along the ground.
const QUAKE_REACH := 56.0
const QUAKE_COLOR := Color(1.0, 0.85, 0.5)
## The size of the blade's hit box under the hero's feet.
const BLADE_SIZE := Vector2(22, 26)

## True while plunging.
var plunging: bool = false

var _hit: Array[Node2D] = []

@onready var _hero: Player = get_parent() as Player
@onready var _sprite: AnimatedSprite2D = get_node(^"../Sprite") as AnimatedSprite2D
@onready var _combo: HeroCombo = get_node(^"../Combo") as HeroCombo


func _ready() -> void:
	# After the hero's own update: the plunge sets the fall and the picture.
	process_physics_priority = 1
	collision_layer = 0
	collision_mask = 21
	monitoring = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = BLADE_SIZE
	shape.shape = box
	shape.position = Vector2(0.0, -BLADE_SIZE.y / 2.0 + 8.0)
	add_child(shape)


## Starts a plunge when the hero is in the air in a side-view room and holds
## down. True when it started (the hero then does not swing).
func start() -> bool:
	if plunging or not _hero.side_view or _hero.is_on_floor() or not _hero.input_enabled:
		return false
	if Input.get_axis(&"move_up", &"move_down") < 0.5:
		return false
	plunging = true
	_hit.clear()
	monitoring = true
	_hero.velocity = Vector2(0.0, FALL_SPEED)
	Sound.play(&"heavy_swing", 0.05)
	return true


func _physics_process(_delta: float) -> void:
	if not plunging:
		return
	if _hero.is_dead() or not _hero.side_view:
		_stop()
		return
	if _hero.is_on_floor():
		_land()
		return
	_hero.velocity.y = maxf(_hero.velocity.y, FALL_SPEED)
	_hero.velocity.x *= 0.5
	_sprite.play(&"plunge_side")
	for body: Node2D in get_overlapping_bodies():
		if body in _hit or not body.has_method(&"take_hit"):
			continue
		_hit.append(body)
		_strike(body, _hero.sword_damage * DAMAGE_FACTOR * Items.sword_factor())
		if body is Enemy:
			_bounce()
			return


func _strike(body: Node2D, damage: int) -> void:
	var from := body.global_position + Vector2(0.0, -40.0)
	body.call(&"take_hit", HeroStats.strike(damage, body), from, &"sword")
	var weight := _combo.on_hit(body)
	_hero.shake_camera(2.5 * weight, 0.14)
	Sound.play(&"sword_hit", 0.05, 0.0, _combo.pitch())


func _bounce() -> void:
	_stop()
	_hero.velocity.y = -BOUNCE_SPEED
	var ring := ShockRing.new()
	ring.color = QUAKE_COLOR
	ring.reach = 26.0
	_hero.get_parent().add_child(ring)
	ring.global_position = _hero.global_position


func _land() -> void:
	_stop()
	_hero.shake_camera(4.0, 0.2)
	Sound.play(&"heavy_hit", 0.05)
	var ring := ShockRing.new()
	ring.color = QUAKE_COLOR
	ring.reach = QUAKE_REACH
	_hero.get_parent().add_child(ring)
	ring.global_position = _hero.global_position
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var foe := node as Enemy
		if foe == null or not foe.is_alive():
			continue
		var gap := foe.global_position - _hero.global_position
		if absf(gap.x) < QUAKE_REACH and absf(gap.y) < 24.0:
			foe.take_hit(1, _hero.global_position, &"sword")
			_combo.on_hit(foe)


func _stop() -> void:
	plunging = false
	set_deferred(&"monitoring", false)
