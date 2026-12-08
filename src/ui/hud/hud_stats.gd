class_name HudStats
extends Node2D
## Draws, under the counters: the hero's level ("LV3", gold with a "+" while
## there are points to spend), the stamina bar (green; it gets longer with
## STAMINA ranks and flashes red when there is too little stamina for a dash
## or a spin) and the XP bar (gold) towards the next level. The Hud places it
## below the hearts and counters. See src/autoload/hero_stats.gd.

## Where the bars start (right of the level), and their width at rank 0.
const BAR_X := 32.0
const BAR_WIDTH := 40.0
const BACK_COLOR := Color(0, 0, 0, 0.6)
const STAMINA_COLOR := Color(0.4, 0.92, 0.45)
const SHORT_COLOR := Color(1.0, 0.3, 0.3)
const XP_COLOR := Color(1.0, 0.82, 0.3)
const LEVEL_COLOR := Color(0.9, 0.9, 1.0)
const POINTS_COLOR := Color(1.0, 0.85, 0.3)
## Seconds the bar flashes red when stamina runs short.
const FLASH_TIME := 0.45

var _flash: float = 0.0
var _level_text: PixelText = null


func _ready() -> void:
	_level_text = PixelText.new()
	add_child(_level_text)
	HeroStats.stamina_short.connect(_on_stamina_short)
	HeroStats.xp_changed.connect(_refresh_level)
	_refresh_level()


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


## True while the stamina bar flashes red (the tests read it).
func is_flashing() -> bool:
	return _flash > 0.0


## What the level shows, for example "LV3+" (the tests read it).
func level_text() -> String:
	return _level_text.text


func _draw() -> void:
	var longest := HeroStats.max_stamina()
	var width := roundf(BAR_WIDTH * longest / HeroStats.BASE_STAMINA)
	draw_rect(Rect2(BAR_X - 1.0, 0.0, width + 2.0, 5.0), BACK_COLOR)
	var red := is_flashing() and fmod(_flash, 0.15) > 0.075
	var full := roundf(width * HeroStats.stamina / longest)
	draw_rect(Rect2(BAR_X, 1.0, full, 3.0), SHORT_COLOR if red else STAMINA_COLOR)
	draw_rect(Rect2(BAR_X - 1.0, 5.0, BAR_WIDTH + 2.0, 4.0), BACK_COLOR)
	var part := float(HeroStats.xp) / float(HeroStats.xp_to_next_level())
	draw_rect(Rect2(BAR_X, 6.0, roundf(BAR_WIDTH * part), 2.0), XP_COLOR)


func _refresh_level() -> void:
	var spare := HeroStats.points > 0
	_level_text.text = "LV%d%s" % [HeroStats.level, "+" if spare else ""]
	_level_text.color = POINTS_COLOR if spare else LEVEL_COLOR
	queue_redraw()


func _on_stamina_short() -> void:
	_flash = FLASH_TIME
