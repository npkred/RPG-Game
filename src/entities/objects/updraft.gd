class_name Updraft
extends Node2D
## Warm wind rising from an alien vent, for side-view rooms. It carries a hero
## who glides with the feather cloak (src/entities/player/hero_glide.gd) up
## to its top; without the cloak it does nothing. The node's position is the
## vent, in the middle of the wind's bottom edge; the wind is Size wide and
## reaches Size.y pixels up. Rising streaks show where it blows. With Show Vent
## off and orange streaks it is heat rising from lava (the Old Mine).

## Streaks shown for every 1000 square pixels of wind.
const STREAKS_PER_AREA := 0.35

## Width and height of the wind, in pixels.
@export var size: Vector2 = Vector2(96, 640):
	set(value):
		size = value
		queue_redraw()
## How fast it carries a gliding hero up, in pixels a second.
@export var lift: float = 230.0
## Off: no vent is drawn (the wind rises from the floor itself).
@export var show_vent: bool = true
## The colour of the rising streaks.
@export var streak_color: Color = Color(1.0, 1.0, 1.0, 0.45)

var _time: float = 0.0
var _streaks: Array[Vector3] = []

@onready var _vent: Sprite2D = $Vent


## The strongest lift of the updrafts at this spot (0 when none blows there).
static func lift_at(tree: SceneTree, spot: Vector2) -> float:
	var best := 0.0
	for node: Node in tree.get_nodes_in_group(&"updrafts"):
		var draft := node as Updraft
		if draft != null and draft.covers(spot):
			best = maxf(best, draft.lift)
	return best


func _ready() -> void:
	add_to_group(&"updrafts")
	_vent.visible = show_vent
	var count := maxi(int(size.x * size.y / 1000.0 * STREAKS_PER_AREA), 4)
	for i: int in count:
		# x across the wind, where it starts (0 to 1 of the height), its speed.
		var x := randf_range(-size.x / 2.0 + 2.0, size.x / 2.0 - 2.0)
		_streaks.append(Vector3(x, randf(), randf_range(0.7, 1.3)))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## True when this spot (in the room) is inside the wind.
func covers(spot: Vector2) -> bool:
	var local := spot - global_position
	return absf(local.x) <= size.x / 2.0 and local.y <= 0.0 and local.y >= -size.y


func _draw() -> void:
	for streak: Vector3 in _streaks:
		var rise := fposmod(streak.y * size.y + _time * lift * 0.6 * streak.z, size.y)
		var length := 8.0 + 8.0 * streak.z
		# Faint near the vent and the top, clearest in between.
		var fade := minf(rise / 60.0, (size.y - rise) / 120.0)
		var colour := Color(streak_color, streak_color.a * clampf(fade, 0.0, 1.0))
		var sway := roundf(sin(_time * 2.0 + streak.x) * 2.0)
		draw_rect(Rect2(Vector2(streak.x + sway, -rise - length), Vector2(1, length)), colour)
