class_name DayClock
extends Node2D
## A small picture in the HUD, under the level bar, for the time of day
## (src/core/day_night.gd): a sun by day, a sun on the skyline at dusk and
## dawn, a moon and stars at night. The Hud adds it by itself; it is hidden
## while the day and night are switched off (the tests).

## Each picture, a row of text for each line of pixels: # the main colour,
## + the second colour, . nothing.
const SUN: PackedStringArray = [
	"....+....",
	".+.....+.",
	"...###...",
	"..#####..",
	"+.#####.+",
	"..#####..",
	"...###...",
	".+.....+.",
	"....+....",
]
const LOW_SUN: PackedStringArray = [
	".........",
	".........",
	".+..+..+.",
	"...###...",
	"..#####..",
	".#######.",
	"+++++++++",
	".........",
	".........",
]
const MOON: PackedStringArray = [
	"..###....",
	".###...+.",
	"###......",
	"###......",
	"###....+.",
	"###......",
	"###.+....",
	".###.....",
	"..###....",
]
const SIZE := 9
const BACK_COLOR := Color(0, 0, 0, 0.6)
const SUN_COLORS: Array[Color] = [Color(1.0, 0.85, 0.3), Color(1.0, 0.7, 0.25)]
const LOW_SUN_COLORS: Array[Color] = [Color(1.0, 0.55, 0.25), Color(0.6, 0.3, 0.45)]
const MOON_COLORS: Array[Color] = [Color(0.85, 0.9, 1.0), Color(0.7, 0.8, 1.0)]

var _shown: String = ""


func _process(_delta: float) -> void:
	visible = DayNight.enabled
	var now := shown()
	if now != _shown:
		_shown = now
		queue_redraw()


## Which picture the clock shows now: "sun", "low_sun" or "moon".
func shown() -> String:
	match DayNight.part_of_day():
		"NIGHT":
			return "moon"
		"DUSK", "DAWN":
			return "low_sun"
	return "sun"


func _draw() -> void:
	draw_rect(Rect2(-1, -1, SIZE + 2, SIZE + 2), BACK_COLOR)
	var picture := SUN
	var colours := SUN_COLORS
	match _shown:
		"moon":
			picture = MOON
			colours = MOON_COLORS
		"low_sun":
			picture = LOW_SUN
			colours = LOW_SUN_COLORS
	for y: int in picture.size():
		var row := picture[y]
		for x: int in row.length():
			var mark := row[x]
			if mark == "#":
				draw_rect(Rect2(x, y, 1, 1), colours[0])
			elif mark == "+":
				draw_rect(Rect2(x, y, 1, 1), colours[1])
