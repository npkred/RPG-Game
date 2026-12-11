class_name EnemyShot
extends HarmfulArea
## A glowing orb fired by enemies. Flies straight and vanishes on walls.
##
## A swing of the hero's sword (or a spin) that meets an orb bats it back the
## way it came, faster and golden (bat_back()). From then on it is the hero's:
## it flies past the hero and hurts the first creature it hits. Shockwaves
## along the ground (Can Bat Back off) cannot be batted back. A cannonball
## keeps its own picture when batted (Batted Picture), and flies back into
## the cannon that fired it, which it wrecks (src/entities/objects/cannon.gd).

## The collision layers of project.godot a batted orb moves to: it is one of
## the hero's attacks (layer 4), and stops at walls and creatures (1 and 3).
const BATTED_LAYER := 8
const BATTED_MASK := 5
## A batted orb flies this many times as fast...
const BATTED_SPEEDUP := 1.6
## ...for at least this many seconds...
const BATTED_LIFETIME := 2.0
## ...and a creature it hits loses this much (before a critical hit).
const BATTED_DAMAGE := 2
## The sparks where it is batted.
const BATTED_COLOR := Color(1.0, 0.86, 0.4)
## The golden orb, drawn by raw_assets/sprites/make_batted_orb_art.py.
const BATTED_TEXTURE: Texture2D = preload("res://assets/sprites/weapons/energy_orb_batted.png")

@export var speed: float = 130.0
## Seconds before the shot fades away on its own.
@export var lifetime: float = 3.0
## Off: the hero's sword cannot bat it back.
@export var can_bat_back: bool = true
## The picture once batted back. Empty: the golden orb.
@export var batted_picture: Texture2D = null

var direction: Vector2 = Vector2.RIGHT
## True once the hero has batted it back.
var batted: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


## Bats back every orb the hero's sword reaches: reach is the sword's hit
## box, whose Collision Mask must hold the enemy attacks' layer (5). Returns
## how many were batted back.
static func bat_back_all(reach: Area2D) -> int:
	var count := 0
	for area: Area2D in reach.get_overlapping_areas():
		var shot := area as EnemyShot
		if shot != null and shot.bat_back():
			count += 1
	return count


## Bats back every orb within radius of spot (the hero's spin attack).
## Returns how many.
static func bat_back_around(world: World2D, spot: Vector2, radius: float) -> int:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 16
	var count := 0
	for result: Dictionary in world.direct_space_state.intersect_shape(query, 32):
		var shot := result.get("collider") as EnemyShot
		if shot != null and shot.bat_back():
			count += 1
	return count


## Sends the orb back the way it came, on the hero's side, with a spark and a
## ting. False (and nothing happens) if it cannot be batted back, or already
## was.
func bat_back() -> bool:
	if batted or not can_bat_back:
		return false
	batted = true
	direction = -direction
	speed *= BATTED_SPEEDUP
	lifetime = maxf(lifetime, BATTED_LIFETIME)
	collision_layer = BATTED_LAYER
	collision_mask = BATTED_MASK
	var sprite := get_node_or_null(^"Sprite") as Sprite2D
	if sprite != null:
		sprite.texture = batted_picture if batted_picture != null else BATTED_TEXTURE
	modulate = Color.WHITE
	var sparks := Debris.new()
	sparks.color = BATTED_COLOR
	sparks.pieces = 7
	sparks.speed = 120.0
	sparks.lifetime = 0.3
	sparks.spread = Vector2(3, 3)
	sparks.position = position
	get_parent().add_child(sparks)
	Sound.play(&"orb_deflect", 0.1)
	return true


func _on_body_entered(body: Node2D) -> void:
	if batted and body is Cannon:
		(body as Cannon).wreck()
	elif batted and body.is_in_group(&"enemies") and body.has_method(&"take_hit"):
		var damage := HeroStats.strike(BATTED_DAMAGE, body)
		body.call(&"take_hit", damage, global_position, &"orb")
	# A wall, or (once batted) a creature: either stops it. Before it is
	# batted only walls are on its mask.
	queue_free()
