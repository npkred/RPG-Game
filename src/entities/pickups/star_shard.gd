class_name StarShard
extends Area2D
## A shard of a fallen star, for Vesper the stargazer's quest. Three lie in
## the kingdom (SHARDS): in the fields, in the Whispering Woods and on the
## Sunny Shore. A shard shows, glows and can be picked up only at night
## (src/core/day_night.gd); by day there is nothing to see. Each is saved by
## its Pickup Id, and once all three are found the flag ALL_FOUND is set, so
## Vesper hands over the Moon Pendant (data/dialogue/vesper.json).

## The Pickup Id of every shard, and the flag set once all of them are found.
const SHARDS: Array[StringName] = [&"star_shard_fields", &"star_shard_woods", &"star_shard_shore"]
const ALL_FOUND := &"star_shards_all"
const CORE_COLOR := Color(1.0, 0.97, 0.8)
const RAY_COLOR := Color(0.75, 0.88, 1.0)
const GLOW_COLOR := Color(0.6, 0.8, 1.0)
## How far its light reaches at night (src/effects/night.gd).
const LIGHT_REACH := 40.0

## One of SHARDS.
@export var pickup_id: StringName = &""

## Its light at night, read by src/effects/darkness.gd: none while hidden.
var light_radius: float = 0.0
var light_offset: Vector2 = Vector2(0, -12)

var _age: float = 0.0


func _ready() -> void:
	if pickup_id != &"" and GameState.has_flag(pickup_id):
		queue_free()
		return
	add_to_group(&"lights")
	_age = fmod(position.x * 0.01, TAU)
	visible = is_shown()


func _process(delta: float) -> void:
	_age += delta
	visible = is_shown()
	light_radius = LIGHT_REACH if visible else 0.0
	if not visible:
		return
	queue_redraw()
	for body: Node2D in get_overlapping_bodies():
		if body.is_in_group(&"player"):
			_pick_up()
			return


## True while the shard can be seen and picked up: at night.
func is_shown() -> bool:
	return DayNight.is_night()


## How many of the shards the hero has found.
static func found() -> int:
	return SHARDS.filter(func(id: StringName) -> bool: return GameState.has_flag(id)).size()


func _pick_up() -> void:
	if pickup_id != &"":
		GameState.set_flag(pickup_id)
	Sound.play(&"item_get", 0.0)
	var count := found()
	var text := "A FALLEN STAR SHARD! %d OF %d.\n" % [count, SHARDS.size()]
	if count >= SHARDS.size():
		GameState.set_flag(ALL_FOUND)
		text += "THAT IS ALL OF THEM. VESPER, THE\nSTARGAZER, WILL WANT TO SEE THEM."
	else:
		text += "IT GLOWS ONLY IN THE DARK."
	GameState.show_message(text)
	queue_free()


func _draw() -> void:
	var bob := roundf(sin(_age * 2.4) * 2.0)
	# The middle pixel of the star (each pixel covers x to x + 1).
	var centre := Vector2(0, -12 + bob)
	var twinkle := 0.5 + 0.5 * sin(_age * 5.0)
	# A soft glow, then four rays that grow and shrink, then the bright core.
	var middle := centre + Vector2(0.5, 0.5)
	draw_circle(middle, 9.0, Color(GLOW_COLOR, 0.12 + 0.08 * twinkle))
	draw_circle(middle, 5.0, Color(GLOW_COLOR, 0.2 + 0.1 * twinkle))
	var reach := int(4.0 + 3.0 * twinkle)
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		for i: int in range(3, reach + 1):
			var fade := 1.0 - float(i) / (reach + 1.0)
			draw_rect(Rect2(centre + way * i, Vector2.ONE), Color(RAY_COLOR, fade))
	draw_rect(Rect2(centre - Vector2(1, 1), Vector2(3, 3)), CORE_COLOR)
	draw_rect(Rect2(centre - Vector2(0, 2), Vector2(1, 5)), CORE_COLOR)
	draw_rect(Rect2(centre - Vector2(2, 0), Vector2(5, 1)), CORE_COLOR)
