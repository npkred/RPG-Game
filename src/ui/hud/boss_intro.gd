class_name BossIntro
extends Node2D
## The title card of a boss fight: when a boss's health bar first shows, its
## name and its Boss Title (a few words about it) slide in across the middle
## of the screen between two lines, stay for a moment and fade away. The
## fight does not stop for it. It waits while the screen is still dark from a
## room change, and goes at once if the boss falls or the hero does.
##
## Part of the HUD (src/ui/hud/hud.tscn), so laid out on its 320 x 180 grid.

## Seconds the card takes to come in, to stay, and to fade away.
const IN_TIME := 0.3
const STAY_TIME := 1.9
const OUT_TIME := 0.5
## The band behind the words: its top and height, and its colour.
const BAND_TOP := 84.0
const BAND_HEIGHT := 38.0
const BAND_COLOR := Color(0.03, 0.02, 0.06, 0.6)
## The lines along the top and bottom of the band, as wide as this at most
## on each side of the middle.
const LINE_REACH := 150.0
const LINE_COLOR := Color(1.0, 0.45, 0.6)
## How far the name and the title slide in from.
const SLIDE := 12.0

## Off: no cards (the screenshot script turns them off so that its pictures
## show the fights).
static var enabled: bool = true

var _boss: Enemy = null
# Seconds since the card came in; below zero while there is no card.
var _time: float = -1.0
var _waiting: bool = false

@onready var _name: PixelText = $Name
@onready var _title: PixelText = $Title


func _ready() -> void:
	stop()


func _process(delta: float) -> void:
	if _time < 0.0:
		return
	# (A boss that has been freed counts as null, so this is checked first.)
	if not is_instance_valid(_boss) or _boss.health <= 0 or _hero_down():
		stop()
		return
	if _waiting:
		# Not while the screen is still dark from a room change.
		var hud := get_parent() as Hud
		if hud != null and hud.fade_amount() > 0.05:
			return
		_waiting = false
		visible = true
		Sound.play(&"gong", 0.0, -6.0)
	_time += delta
	if _time >= IN_TIME + STAY_TIME + OUT_TIME:
		stop()
		return
	_place()


## Shows the card of this boss (the boss bar calls it when the boss shows).
func play(boss: Enemy) -> void:
	if not enabled or boss == null or boss.boss_name == "":
		return
	_boss = boss
	_name.text = boss.boss_name
	_title.text = boss.boss_title
	_time = 0.0
	_waiting = true
	visible = false


## Takes the card away.
func stop() -> void:
	_boss = null
	_time = -1.0
	_waiting = false
	visible = false


## The boss name on the card, or "" when no card is showing.
func shown_name() -> String:
	return _name.text if visible else ""


## The words under the name on the card, or "" when no card is showing.
func shown_title() -> String:
	return _title.text if visible else ""


func _hero_down() -> bool:
	var hud := get_parent() as Hud
	return hud != null and hud.current_big_text() != ""


# Moves and fades the card for the time it has been showing.
func _place() -> void:
	var coming := clampf(_time / IN_TIME, 0.0, 1.0)
	var going := clampf((_time - IN_TIME - STAY_TIME) / OUT_TIME, 0.0, 1.0)
	modulate.a = coming * (1.0 - going)
	var slide := roundf(SLIDE * pow(1.0 - coming, 2.0))
	_name.position.x = -slide
	_title.position.x = slide
	queue_redraw()


func _draw() -> void:
	if _time < 0.0:
		return
	var open := 1.0 - pow(1.0 - clampf(_time / (IN_TIME + 0.05), 0.0, 1.0), 3.0)
	var reach := roundf(LINE_REACH * open)
	draw_rect(Rect2(-reach, BAND_TOP, reach * 2.0, BAND_HEIGHT), BAND_COLOR)
	for y: float in [BAND_TOP, BAND_TOP + BAND_HEIGHT - 1.0]:
		draw_rect(Rect2(-reach, y, reach * 2.0, 1.0), LINE_COLOR)
		# A small diamond at each end of the line.
		for x: float in [-reach, reach]:
			draw_rect(Rect2(x - 1.0, y, 3.0, 1.0), LINE_COLOR.lightened(0.3))
			draw_rect(Rect2(x, y - 1.0, 1.0, 3.0), LINE_COLOR.lightened(0.3))
