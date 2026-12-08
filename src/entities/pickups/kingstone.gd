class_name Kingstone
extends Area2D
## One of the three Kingstones of the story (docs/STORY.md): the Earth, Sea
## or Sun stone. It floats in a soft glow; walking into it takes it, and its
## message says how many of the three the hero carries. With Appears After
## set (a boss id such as &"great_hopper"), it stays hidden until that has
## happened, then appears with a flash. Once the hero has it, it is gone for
## good: the hero keeps it (GameState.items), so it needs no id of its own.

## Seconds the stone takes to grow when it appears.
const GROW_TIME := 0.6
## Its glow and the light around it, one colour per stone.
const GLOWS: Dictionary[StringName, Color] = {
	Items.EARTH_STONE: Color(0.5, 1.0, 0.45),
	Items.SEA_STONE: Color(0.45, 0.8, 1.0),
	Items.SUN_STONE: Color(1.0, 0.65, 0.25),
}

## Which stone: earth_stone, sea_stone or sun_stone (see src/core/items.gd).
@export var item_id: StringName = Items.EARTH_STONE:
	set(value):
		item_id = value
		if is_node_ready():
			_show_stone()
## Empty: there from the start. Otherwise the id it waits for (a boss id).
@export var appears_after: StringName = &""

var _age: float = 0.0
var _grow: float = 1.0
var _shown: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	if GameState.has_item(item_id):
		queue_free()
		return
	add_to_group(&"kingstones")
	_show_stone()
	_shown = appears_after == &"" or GameState.has_flag(appears_after)
	visible = _shown
	monitoring = _shown
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	if not _shown:
		if GameState.has_flag(appears_after):
			appear()
		return
	_grow = minf(_grow + delta / GROW_TIME, 1.0)
	_sprite.position.y = roundf(sin(_age * 2.5) * 3.0) - 16.0
	_sprite.scale = Vector2.ONE * _grow
	queue_redraw()


## Shows the stone with a flash and lets the hero take it.
func appear() -> void:
	if _shown:
		return
	_shown = true
	_grow = 0.0
	visible = true
	set_deferred(&"monitoring", true)
	Sound.play(&"secret", 0.0)


## True while the stone can be seen and taken.
func is_shown() -> bool:
	return _shown


func _draw() -> void:
	var glow: Color = GLOWS.get(item_id, Color.WHITE)
	var centre := _sprite.position
	var pulse := 0.5 + 0.5 * sin(_age * 3.0)
	# A glow on the ground under it, and a halo with turning rays.
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 12.0 * _grow, Color(glow, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(centre, (15.0 + pulse * 2.0) * _grow, Color(glow, 0.12))
	draw_circle(centre, (11.0 + pulse) * _grow, Color(glow, 0.18))
	for ray: int in 8:
		var angle := _age * 0.6 + ray * TAU / 8.0
		var reach := (17.0 + 3.0 * sin(_age * 2.0 + ray)) * _grow
		var start := centre + Vector2.from_angle(angle) * 9.0 * _grow
		draw_line(start, centre + Vector2.from_angle(angle) * reach, Color(glow, 0.35), 1.0)
	# A white flash while it appears.
	if _grow < 1.0:
		draw_circle(centre, 26.0 * (1.0 - _grow), Color(1, 1, 1, 0.6 * (1.0 - _grow)))


func _show_stone() -> void:
	_sprite.frame = maxi(Items.KINGSTONES.find(item_id), 0)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player") or not _shown:
		return
	Sound.play(&"fanfare", 0.0)
	GameState.give_item(item_id)
	queue_free()
