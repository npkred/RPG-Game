class_name BossBar
extends Node2D
## The health bar of the boss in the room, at the top middle of the screen,
## with its name above it. It finds the boss by itself (an enemy with a Boss
## Name) and stays hidden when there is none. Lost health first shows as a
## pale strip that shrinks after a moment. A shielded boss gets a cyan frame.

## A boss's bar has just come up (the HUD then shows the boss's title card).
signal boss_appeared(boss: Enemy)

const WIDTH := 120.0
const HEIGHT := 5.0
## Top of the bar, under the name.
const BAR_Y := 13.0
const FILL_COLOR := Color(0.93, 0.22, 0.42)
const TRAIL_COLOR := Color(1.0, 0.86, 0.75)
const SHIELD_COLOR := Color(0.55, 1.0, 0.9)

var _ratio: float = 1.0
var _trail: float = 1.0
var _trail_wait: float = 0.0
var _shielded: bool = false
# The boss whose bar is showing.
var _boss: Enemy = null

@onready var _name: PixelText = $Name


func _process(delta: float) -> void:
	var boss := _find_boss()
	visible = boss != null
	if boss != _boss:
		_boss = boss
		if boss != null:
			boss_appeared.emit(boss)
	if boss == null:
		_trail = 1.0
		return
	_name.text = boss.boss_name
	var ratio := clampf(float(boss.health) / maxf(boss.max_health, 1), 0.0, 1.0)
	if ratio < _ratio:
		_trail_wait = 0.5
	_ratio = ratio
	_trail_wait = maxf(_trail_wait - delta, 0.0)
	if _trail_wait <= 0.0:
		_trail = move_toward(_trail, _ratio, delta * 0.6)
	_trail = maxf(_trail, _ratio)
	_shielded = boss.has_method(&"is_shielded") and bool(boss.call(&"is_shielded"))
	queue_redraw()


## The name of the boss whose bar is showing, or "" when none is.
func boss_shown() -> String:
	var boss := _find_boss()
	return boss.boss_name if boss != null else ""


func _find_boss() -> Enemy:
	for node: Node in get_tree().get_nodes_in_group(&"bosses"):
		var boss := node as Enemy
		# A boss still asleep in a trial's wave is hidden: no bar for it yet.
		# Nor for one asleep in plain sight (it says so with is_asleep).
		if boss == null or boss.health <= 0 or not boss.is_visible_in_tree():
			continue
		if not (boss.has_method(&"is_asleep") and bool(boss.call(&"is_asleep"))):
			return boss
	return null


func _draw() -> void:
	var box := Rect2(-WIDTH / 2.0, BAR_Y, WIDTH, HEIGHT)
	draw_rect(box.grow(1.0), Color(0, 0, 0, 0.75))
	draw_rect(Rect2(box.position, Vector2(WIDTH * _trail, HEIGHT)), TRAIL_COLOR)
	draw_rect(Rect2(box.position, Vector2(WIDTH * _ratio, HEIGHT)), FILL_COLOR)
	# A lighter line along the top of the fill.
	draw_rect(Rect2(box.position, Vector2(WIDTH * _ratio, 1.0)), FILL_COLOR.lightened(0.4))
	var frame := SHIELD_COLOR if _shielded else Color(1, 1, 1, 0.7)
	draw_rect(box.grow(2.0), frame, false, 1.0)
