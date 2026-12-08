class_name Forge
extends StaticBody2D
## Hedda the smith's forge in Meadow Village: a stone hearth with glowing
## coals and an anvil on a stump (three pictures in
## assets/sprites/objects/forge.png, drawn by
## raw_assets/sprites/make_smithy_art.py). The coals flicker and light up the
## night round them (the "lights" group, src/effects/darkness.gd), and while
## the hero is near, the anvil rings now and then with a shower of sparks as
## Hedda works. Hedda herself (a villager) and the mail she sells (shop items,
## src/core/armor.gd) stand beside it in the room.

## Seconds each picture of the flickering coals shows, and their order.
const GLOW_TIME := 0.16
const GLOW_FRAMES: Array[int] = [0, 1, 0, 2, 0, 1, 2, 2]
## The anvil rings every this many seconds (at least, at most) while the hero
## is within HEAR_RANGE pixels, this loud (dB).
const RING_GAP := Vector2(2.5, 5.0)
const HEAR_RANGE := 220.0
const RING_DB := -10.0
const SPARK_COLOR := Color(1.0, 0.72, 0.3)
## Where the sparks fly from: the anvil's face, from the forge's feet.
const ANVIL_SPOT := Vector2(24, -34)

## How far the coals light up the night (pixels).
@export var light_radius: float = 90.0
## Where that light comes from (the mouth of the hearth), from the feet.
var light_offset: Vector2 = Vector2(-19, -27)
var light_warmth: float = 1.0

var _age: float = 0.0
var _ring_in: float = 0.0
var _rings: int = 0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group(&"lights")
	_ring_in = randf_range(RING_GAP.x, RING_GAP.y) * 0.5


func _process(delta: float) -> void:
	_age += delta
	_sprite.frame = GLOW_FRAMES[int(_age / GLOW_TIME) % GLOW_FRAMES.size()]
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if hero == null or hero.global_position.distance_to(global_position) > HEAR_RANGE:
		return
	_ring_in -= delta
	if _ring_in <= 0.0:
		_ring_in = randf_range(RING_GAP.x, RING_GAP.y)
		ring()


## The anvil rings once, with sparks flying up from it.
func ring() -> void:
	_rings += 1
	Sound.play(&"anvil", 0.08, RING_DB)
	var sparks := Debris.new()
	sparks.color = SPARK_COLOR
	sparks.pieces = 8
	sparks.speed = 90.0
	sparks.lifetime = 0.45
	sparks.spread = Vector2(4, 2)
	sparks.position = position + ANVIL_SPOT
	get_parent().add_child(sparks)


## How many times the anvil has rung (the tests).
func rings() -> int:
	return _rings
