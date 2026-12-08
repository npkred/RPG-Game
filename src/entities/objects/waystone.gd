class_name Waystone
extends StaticBody2D
## An old standing stone with a carved rune. Walking up to it wakes it for
## good: its rune glows, and from then on the map in the pause menu can send
## the hero to it from anywhere (src/ui/menus/world_map.gd), except while a
## boss is fighting.
##
## Every waystone needs its own Stone Id. List it as the "waystone" of its
## place in data/world/world_map.json, and give its room an entry point named
## Waystone in front of it (a tile below and one to the side, so the hero
## does not hide it): that is where the hero arrives.

## The name of the entry point where the hero arrives.
const ENTRY := &"Waystone"
const GLOW_COLOR := Color(0.47, 1.0, 0.9)
const MESSAGE := (
	"THE WAYSTONE WAKES! OPEN THE MAP\nIN THE PAUSE MENU TO TRAVEL TO\n"
	+ "ANY WAYSTONE YOU HAVE WOKEN."
)

## A name no other waystone uses, such as &"village".
@export var stone_id: StringName = &""

## The light of a woken stone at night (src/effects/night.gd), in pixels.
var light_radius: float = 44.0
var light_offset: Vector2 = Vector2(0, -16)

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _wake_zone: Area2D = $WakeZone


func _ready() -> void:
	_sprite.frame = 1 if is_awake() else 0
	if is_awake():
		add_to_group(&"lights")
	_wake_zone.body_entered.connect(_on_wake_zone_body_entered)


func _process(delta: float) -> void:
	if is_awake():
		_age += delta
		queue_redraw()


func _draw() -> void:
	if not is_awake():
		return
	# A soft glow on the ground, breathing slowly, and specks of light that
	# drift up past the rune.
	var pulse := 0.5 + 0.5 * sin(_age * 2.5)
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 22.0, Color(GLOW_COLOR, 0.1 + 0.12 * pulse))
	draw_circle(Vector2.ZERO, 14.0, Color(GLOW_COLOR, 0.08 + 0.1 * pulse))
	draw_set_transform(Vector2.ZERO)
	for i: int in 3:
		var rise := fposmod(_age * 0.5 + i / 3.0, 1.0)
		var x := roundf(sin(_age * 1.7 + i * 2.1) * 9.0)
		var speck := Vector2(x, -14.0 - rise * 40.0).round()
		draw_rect(Rect2(speck, Vector2(2, 2)), Color(GLOW_COLOR, 1.0 - rise))


## True once the hero has woken this stone.
func is_awake() -> bool:
	return stone_id != &"" and GameState.has_flag(flag_of(stone_id))


## Wakes the stone (once): saved in GameState, with a sound and a message.
func wake() -> void:
	if stone_id == &"" or is_awake():
		return
	GameState.set_flag(flag_of(stone_id))
	_sprite.frame = 1
	add_to_group(&"lights")
	Sound.play(&"waystone_wake", 0.0)
	GameState.show_message(MESSAGE)
	var sparks := Debris.new()
	sparks.color = GLOW_COLOR
	sparks.pieces = 14
	sparks.speed = 90.0
	sparks.lifetime = 0.8
	sparks.spread = Vector2(10, 20)
	sparks.position = position + Vector2(0, -28)
	get_parent().add_child(sparks)


## The flag GameState keeps once the waystone with this id is awake.
static func flag_of(id: StringName) -> StringName:
	return StringName("waystone_" + id)


## Whether the hero may travel by waystone now: not while a boss is still
## fighting in the room, nor during the escape from the falling ship.
static func can_travel(tree: SceneTree) -> bool:
	if ShipEscape.find(tree) != null:
		return false
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.boss_name != "" and enemy.is_alive():
			return false
	return true


func _on_wake_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		wake()
