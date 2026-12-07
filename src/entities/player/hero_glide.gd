class_name HeroGlide
extends Node2D
## The feather cloak (Items.FEATHER_CLOAK) at work, in side-view rooms.
## Holding the jump button while falling spreads the cloak over the hero's
## head: the hero sinks slowly and can glide far. Inside rising wind (an
## updraft, src/entities/objects/updraft.gd) a gliding hero is carried up
## instead. Letting go of the jump button folds the cloak.
## A child of the hero (player.tscn), set to run just before the hero's own
## movement every physics frame (Process > Physics Priority -1).

## The fastest a gliding hero sinks, in pixels a second (a fall reaches 600).
const GLIDE_FALL_SPEED := 70.0
## How hard an updraft pushes a gliding hero up (pixels a second, each second).
const UPDRAFT_PUSH := 2600.0
## Seconds per picture of the cloak's flutter.
const FLUTTER_TIME := 0.15

## True while the cloak is spread (the tests read it).
var gliding: bool = false

var _age: float = 0.0

@onready var _hero: Player = get_parent() as Player
@onready var _cloak: Sprite2D = $Cloak


func _ready() -> void:
	_cloak.visible = false


func _physics_process(delta: float) -> void:
	var was_gliding := gliding
	gliding = can_glide()
	_cloak.visible = gliding
	if not gliding:
		return
	if not was_gliding:
		Sound.play(&"glide", 0.08)
	_age += delta
	var lift := Updraft.lift_at(get_tree(), _hero.global_position)
	if lift > 0.0:
		_hero.velocity.y = move_toward(_hero.velocity.y, -lift, UPDRAFT_PUSH * delta)
	else:
		_hero.velocity.y = minf(_hero.velocity.y, GLIDE_FALL_SPEED)
	_cloak.flip_h = _hero.facing.x < 0.0
	_cloak.frame = int(_age / FLUTTER_TIME) % 2


## True when the hero can spread the cloak now: side view, the cloak owned,
## in the air with the jump button held, and on the way down (or gliding
## already).
func can_glide() -> bool:
	if _hero == null or not _hero.side_view or not GameState.has_item(Items.FEATHER_CLOAK):
		return false
	if _hero.is_dead() or _hero.is_dashing() or not _hero.input_enabled:
		return false
	if _hero.is_on_floor() or not Input.is_action_pressed(&"jump"):
		return false
	return gliding or _hero.velocity.y >= 0.0
