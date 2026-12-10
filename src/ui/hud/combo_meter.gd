class_name ComboMeter
extends Node2D
## The hero's hit streak in the HUD, under the item slots: "7 HITS" and a
## bar that runs out as the streak's time does (src/entities/player/
## hero_combo.gd counts it). Each hit makes the number jump; a long streak
## turns it gold, FURY makes it burn. When a good streak ends, a word of
## praise stays for a moment. The Hud adds it by itself.

## The streak is shown from this many hits on.
const SHOW_FROM := 2
## The right end of the words, on the HUD's 320 x 180 grid.
const SPOT := Vector2(316, 40)
const BAR_SIZE := Vector2(44, 2)
## Pixels the number jumps on a hit, and how fast it settles.
const JUMP := 4.0
const SETTLE := 22.0
## Seconds the word of praise stays, and the last of them it fades in.
const PRAISE_TIME := 1.6
const PRAISE_FADE := 0.4
## A word of praise for a streak of at least this many hits.
const PRAISE: Dictionary[int, String] = {
	5: "NICE!",
	10: "GREAT!",
	15: "SUPERB!",
	25: "UNSTOPPABLE!",
}
const PLAIN_COLOR := Color(1.0, 1.0, 1.0)
const GOLD_COLOR := Color(1.0, 0.86, 0.35)
const BAR_BACK := Color(0.055, 0.03, 0.095, 0.75)
## The streak at which the number turns gold.
const GOLD_FROM := 4

var _combo: HeroCombo = null
var _shown: int = 0
var _jump: float = 0.0
var _praise_timer: float = 0.0
var _age: float = 0.0
var _count: PixelText = null
var _label: PixelText = null


func _ready() -> void:
	position = SPOT
	_count = PixelText.new()
	_count.big = true
	add_child(_count)
	_label = PixelText.new()
	add_child(_label)
	visible = false


func _process(delta: float) -> void:
	_age += delta
	_find_combo()
	var hits := _combo.streak if _combo != null else 0
	if hits != _shown:
		if hits > _shown:
			_jump = JUMP
			_praise_timer = 0.0
		_shown = hits
	_jump = move_toward(_jump, 0.0, SETTLE * delta)
	_praise_timer = maxf(_praise_timer - delta, 0.0)
	if _shown >= SHOW_FROM:
		_show_streak()
	elif _praise_timer > 0.0:
		modulate.a = clampf(_praise_timer / PRAISE_FADE, 0.0, 1.0)
	else:
		visible = false
	queue_redraw()


func _draw() -> void:
	if _shown < SHOW_FROM or _combo == null:
		return
	var left := _combo.streak_left()
	var bar := Rect2(Vector2(-BAR_SIZE.x, 17), BAR_SIZE)
	draw_rect(bar.grow(1.0), BAR_BACK)
	var filled := roundf(BAR_SIZE.x * left)
	draw_rect(Rect2(bar.end.x - filled, bar.position.y, filled, bar.size.y), _color())


## What the meter shows now: "7 HITS", "9 HITS FURY!", a word of praise, or
## "" while it is hidden (the tests read it).
func shown_text() -> String:
	if not visible:
		return ""
	return (_count.text + " " + _label.text).strip_edges()


func _show_streak() -> void:
	visible = true
	modulate.a = 1.0
	var fury := _combo != null and _combo.is_fury()
	_count.text = str(_shown)
	_label.text = "HITS FURY!" if fury else "HITS"
	var color := _color()
	_count.color = color
	_label.color = color
	var label_width := _label.get_text_size().x
	_label.position = Vector2(-label_width, 6)
	_count.position = Vector2(-label_width - 3 - _count.get_text_size().x, -roundf(_jump))


func _color() -> Color:
	if _combo != null and _combo.is_fury():
		# Burns: between orange and gold.
		return HeroCombo.FURY_COLOR.lerp(GOLD_COLOR, 0.5 + 0.5 * sin(_age * 14.0))
	return GOLD_COLOR if _shown >= GOLD_FROM else PLAIN_COLOR


# The combo of the hero in the room now (a new game makes a new hero).
func _find_combo() -> void:
	if _combo != null and is_instance_valid(_combo):
		return
	_combo = null
	var hero := get_tree().get_first_node_in_group(&"player")
	if hero == null:
		return
	_combo = hero.get_node_or_null(^"Combo") as HeroCombo
	if _combo != null:
		_combo.streak_ended.connect(_on_streak_ended)


func _on_streak_ended(hits: int) -> void:
	var word := ""
	for needed: int in PRAISE:
		if hits >= needed:
			word = PRAISE[needed]
	if word == "":
		return
	_count.text = ""
	_label.text = "%s %d HITS" % [word, hits]
	_label.color = GOLD_COLOR
	_label.position = Vector2(-_label.get_text_size().x, 6)
	_praise_timer = PRAISE_TIME
	visible = true
