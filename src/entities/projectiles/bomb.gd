class_name Bomb
extends CharacterBody2D
## A lit bomb. It stays where the hero put it down (in side-view rooms it
## drops to the floor), blinks faster and faster, then blows up. Everything
## within the blast is hit: enemies lose blast_damage, cracked walls break.
## The hero loses a heart too if he is still that close.

const EXPLOSION_SCENE: PackedScene = preload("res://src/effects/explosion.tscn")
## How the blast finds things to hit: walls and objects (layer 1) and
## enemies (layer 3).
const BLAST_MASK := 1 | 4

## Seconds from setting the bomb down to the blast.
@export var fuse_time: float = 1.6
## Reach of the blast, in pixels from the bomb.
@export var blast_radius: float = 54.0
@export var blast_damage: int = 2
## Hearts the hero loses when he is caught in the blast.
@export var self_damage: int = 1
@export var gravity: float = 1100.0

## True in side-view rooms: the bomb falls.
var side_view: bool = false

var _time: float = 0.0
var _exploded: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group(&"bombs")
	Sound.play(&"bomb_fuse", 0.05)


func _physics_process(delta: float) -> void:
	_time += delta
	if side_view:
		velocity.y = minf(velocity.y + gravity * delta, 600.0)
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		move_and_slide()
	# Blinks red, faster and faster, and swells a little before the blast.
	var left := maxf(fuse_time - _time, 0.0)
	var blink := lerpf(0.08, 0.45, clampf(left / fuse_time, 0.0, 1.0))
	_sprite.frame = 1 if fmod(_time, blink) < blink * 0.45 else 0
	_sprite.scale = Vector2.ONE * (1.0 + 0.25 * maxf(0.0, 1.0 - left / 0.4))
	if _time >= fuse_time:
		explode()


## Seconds left until the blast.
func time_left() -> float:
	return maxf(fuse_time - _time, 0.0)


## Blows up now: hits everything in reach, then disappears.
func explode() -> void:
	if _exploded:
		return
	_exploded = true
	var centre := global_position + Vector2(0, -6)
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = blast_radius
	query.shape = circle
	query.transform = Transform2D(0.0, centre)
	query.collision_mask = BLAST_MASK
	var hit: Array[Object] = []
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var thing: Object = result.get("collider")
		if thing == null or thing in hit or not thing.has_method(&"take_hit"):
			continue
		hit.append(thing)
		thing.call(&"take_hit", blast_damage, centre, &"bomb")
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	if hero != null:
		if (hero.global_position + Vector2(0, -16)).distance_to(centre) <= blast_radius:
			hero.take_damage(self_damage, centre)
		hero.shake_camera(7.0, 0.4)
	var explosion := EXPLOSION_SCENE.instantiate() as Node2D
	explosion.position = position + Vector2(0, -14)
	get_parent().add_child.call_deferred(explosion)
	Sound.play(&"bomb_explode", 0.08)
	queue_free()
