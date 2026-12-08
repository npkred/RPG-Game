class_name CharacterMenu
extends CanvasLayer
## The CHARACTER page, opened from the pause menu: the hero on a pedestal,
## the level, the XP towards the next level, the points to spend and the four
## stats (HEALTH, STAMINA, ATTACK, DEFENSE; see src/autoload/hero_stats.gd),
## each with its icon, five gems for its rank and what it gives now.
##
## Up and down (or the mouse) choose a stat, Enter (or a click) spends a point
## on it: its new gem lights up with sparks and the hero swings the sword.
## Without a point the row shakes. Esc or the pause button goes back. Laid out
## on a 320 x 180 grid and drawn twice as big, like the HUD.

## The page was closed.
signal closed

const LABELS: Dictionary[StringName, String] = {
	HeroStats.HEALTH: "HEALTH",
	HeroStats.STAMINA: "STAMINA",
	HeroStats.ATTACK: "ATTACK",
	HeroStats.DEFENSE: "DEFENSE",
}
## What each stat does (one line, at most 37 letters).
const ABOUT: Dictionary[StringName, String] = {
	HeroStats.HEALTH: "ONE MORE HEART FOR EACH RANK.",
	HeroStats.STAMINA: "MORE DASHES AND SPIN ATTACKS.",
	HeroStats.ATTACK: "CHANCE OF A CRITICAL HIT: +1 DAMAGE.",
	HeroStats.DEFENSE: "CHANCE TO BLOCK A BLOW: NO DAMAGE.",
}
const ICONS: Dictionary[StringName, Texture2D] = {
	HeroStats.HEALTH: preload("res://assets/ui/icons/icon_heart_container.png"),
	HeroStats.STAMINA: preload("res://assets/ui/icons/icon_stamina.png"),
	HeroStats.ATTACK: preload("res://assets/ui/icons/icon_sword.png"),
	HeroStats.DEFENSE: preload("res://assets/ui/icons/icon_shield.png"),
}
## Each stat's colour: its gems, its frame when chosen, its sparks.
const STAT_COLORS: Dictionary[StringName, Color] = {
	HeroStats.HEALTH: Color(1.0, 0.36, 0.42),
	HeroStats.STAMINA: Color(0.4, 0.92, 0.45),
	HeroStats.ATTACK: Color(1.0, 0.78, 0.3),
	HeroStats.DEFENSE: Color(0.45, 0.72, 1.0),
}
## The panel with the hero, the XP bar, the first stat row (the others follow
## ROW_STEP lower) and the box that tells what the chosen stat does.
const CARD := Rect2(10, 26, 100, 124)
const XP_BAR := Rect2(120, 38, 190, 7)
const FIRST_ROW := Rect2(120, 66, 190, 15)
const ROW_STEP := 16.0
const ABOUT_BOX := Rect2(120, 132, 190, 21)
## Where the hero stands, and the gems of a row (left of the first, spacing).
const FEET := Vector2(60, 121)
const GEMS_X := 192.0
const GEM_STEP := 9.0
## Seconds the hero faces each way while turning, and how long the effects
## of a spent point and of a shaking row last.
const TURN_TIME := 1.4
const RAISE_TIME := 0.7
const SHAKE_TIME := 0.3
const BACK_TOP := Color(0.11, 0.07, 0.2)
const BACK_BOTTOM := Color(0.04, 0.03, 0.09)
const CARD_COLOR := Color(0.13, 0.09, 0.22)
const ROW_COLOR := Color(0.12, 0.09, 0.2)
const CHOSEN_COLOR := Color(0.21, 0.15, 0.33)
const EDGE_COLOR := Color(0.5, 0.4, 0.75)
const DARK_EDGE := Color(0.03, 0.02, 0.07)
const GOLD := Color(1.0, 0.82, 0.3)
const GOLD_LIGHT := Color(1.0, 0.95, 0.65)
const GOLD_DARK := Color(0.78, 0.52, 0.14)
const RIBBON_COLOR := Color(0.55, 0.16, 0.36)
const EMPTY_GEM := Color(0.07, 0.05, 0.12)
const MUTED := Color(0.62, 0.58, 0.78)
const TEXT_COLOR := Color(0.92, 0.9, 1.0)
const NEXT_COLOR := Color(0.55, 1.0, 0.6)
const FACINGS: Array[StringName] = [&"idle_down", &"idle_side", &"idle_up", &"idle_side"]

var _age: float = 0.0
var _turn: int = 0
var _turn_timer: float = TURN_TIME
## The stat whose gem was just lit, and for how much longer it shines.
var _raised: StringName = &""
var _raise_timer: float = 0.0
var _shaken: StringName = &""
var _shake_timer: float = 0.0
## Sparks of a spent point: where each is, where it goes, how old it is.
var _spark_spots := PackedVector2Array()
var _spark_speeds := PackedVector2Array()
var _spark_ages := PackedFloat32Array()
var _spark_color := Color.WHITE
## What each row shows: its label and value (text nodes made in _ready()).
var _row_labels: Dictionary[StringName, PixelText] = {}
var _row_values: Dictionary[StringName, PixelText] = {}

@onready var _list: MenuList = $Stats
@onready var _board: Node2D = $Board
@onready var _front: Node2D = $Front
@onready var _hero: AnimatedSprite2D = $Hero
@onready var _title: PixelText = $Title
@onready var _level: PixelText = $Level
@onready var _xp_label: PixelText = $XpLabel
@onready var _xp_value: PixelText = $XpValue
@onready var _points: PixelText = $Points
@onready var _about: PixelText = $About
@onready var _now: PixelText = $Now
@onready var _next: PixelText = $Next
@onready var _summary: PixelText = $Summary


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in HeroStats.STATS.size():
		var stat := HeroStats.STATS[i]
		_list.add_item(stat, LABELS[stat])
		var row := _row_rect(i)
		_row_labels[stat] = _add_text(row.position + Vector2(18, 4), TEXT_COLOR)
		_row_values[stat] = _add_text(row.position + Vector2(0, 4), TEXT_COLOR)
	_list.chosen.connect(_on_chosen)
	_board.draw.connect(_draw_board)
	_front.draw.connect(_draw_front)
	_hero.animation_finished.connect(_on_hero_animation_finished)
	_refresh()


func _process(delta: float) -> void:
	_age += delta
	_raise_timer = maxf(_raise_timer - delta, 0.0)
	_shake_timer = maxf(_shake_timer - delta, 0.0)
	_turn_timer -= delta
	if _turn_timer <= 0.0 and not _is_cheering():
		_turn_timer = TURN_TIME
		_turn = (_turn + 1) % FACINGS.size()
		_hero.play(FACINGS[_turn])
		_hero.flip_h = _turn == 3
	for i: int in _spark_ages.size():
		_spark_ages[i] += delta
		_spark_speeds[i] += Vector2(0, 160.0 * delta)
		_spark_spots[i] += _spark_speeds[i] * delta
	_place_row_texts()
	_board.queue_redraw()
	_front.queue_redraw()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
		return
	var before := _list.selected
	_list.handle_input(event)
	if _list.selected != before:
		_refresh()


func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## Spends a point on stat. Returns whether it worked (false: no point left,
## or the stat is at its highest rank; the row then shakes).
func raise_stat(stat: StringName) -> bool:
	if not HeroStats.raise(stat):
		Sound.play(&"locked", 0.0)
		_shaken = stat
		_shake_timer = SHAKE_TIME
		return false
	Sound.play(&"item_get", 0.0)
	_raised = stat
	_raise_timer = RAISE_TIME
	_burst(stat)
	_cheer()
	_refresh()
	return true


## Everything the page says, top to bottom (the tests read it). Each stat
## row reads like "HEALTH: 1/5 4 HEARTS" (the rank is shown as gems).
func shown_text() -> String:
	var lines := PackedStringArray([_level.text, _xp_label.text, _xp_value.text, _points.text])
	for stat: StringName in HeroStats.STATS:
		var rank := "%d/%d" % [HeroStats.rank(stat), HeroStats.MAX_RANK]
		lines.append("%s: %s %s" % [_row_labels[stat].text, rank, _row_values[stat].text])
	lines.append_array([_about.text, _now.text + " " + _next.text, _summary.text])
	return "\n".join(lines)


## The list of stats (for the tests).
func get_choices() -> MenuList:
	return _list


## Chooses a stat, as up and down would (for the screenshots).
func pick(stat: StringName) -> void:
	_list.select(stat)
	_refresh()


## True while the hero swings the sword for a spent point.
func is_cheering() -> bool:
	return _is_cheering()


func _on_chosen(stat: StringName) -> void:
	raise_stat(stat)


func _on_hero_animation_finished() -> void:
	_turn = 0
	_turn_timer = TURN_TIME
	_hero.flip_h = false
	_hero.play(FACINGS[0])


func _is_cheering() -> bool:
	return _hero.animation == &"attack_down" and _hero.is_playing()


# The hero swings the sword, facing the player.
func _cheer() -> void:
	_hero.flip_h = false
	_hero.play(&"attack_down")


# Sparks fly out of the gem a point was just spent on.
func _burst(stat: StringName) -> void:
	var spot := _gem_spot(HeroStats.STATS.find(stat), HeroStats.rank(stat) - 1)
	_spark_spots.clear()
	_spark_speeds.clear()
	_spark_ages.clear()
	_spark_color = STAT_COLORS[stat]
	for i: int in 18:
		var angle := TAU * i / 18.0 + 0.3
		var speed := 34.0 + 18.0 * float(i % 3)
		_spark_spots.append(spot)
		_spark_speeds.append(Vector2(cos(angle), sin(angle) - 0.6) * speed)
		_spark_ages.append(0.0)
	var plus := _add_text(spot + Vector2(-4, -14), STAT_COLORS[stat])
	plus.text = "+1"
	var tween := plus.create_tween()
	tween.tween_property(plus, ^"position:y", plus.position.y - 10.0, 0.6)
	tween.parallel().tween_property(plus, ^"modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.tween_callback(plus.queue_free)


func _refresh() -> void:
	_level.text = "LEVEL %d" % HeroStats.level
	_xp_label.text = "EXPERIENCE"
	if HeroStats.level < HeroStats.MAX_LEVEL:
		_xp_value.text = "%d / %d XP" % [HeroStats.xp, HeroStats.xp_to_next_level()]
	else:
		_xp_value.text = "HIGHEST LEVEL"
	_points.text = "POINTS TO SPEND: %d" % HeroStats.points
	_points.color = GOLD if HeroStats.points > 0 else MUTED
	for stat: StringName in HeroStats.STATS:
		_row_labels[stat].text = LABELS[stat]
		_row_values[stat].text = _value_text(stat, HeroStats.rank(stat))
	var chosen := _list.selected_id()
	_about.text = ABOUT.get(chosen, "")
	_now.text = "NOW " + _value_text(chosen, HeroStats.rank(chosen))
	if HeroStats.rank(chosen) >= HeroStats.MAX_RANK:
		_next.text = "TOP RANK!"
		_next.color = GOLD
	else:
		_next.text = "> NEXT " + _value_text(chosen, HeroStats.rank(chosen) + 1)
		_next.color = NEXT_COLOR
	_summary.text = (
		"FOES DEFEATED %d   TIME PLAYED %s"
		% [GameState.foes_defeated, PlayStats.time_text(GameState.play_time)]
	)
	if HeroMode.is_on():
		_summary.text = "HERO MODE   " + _summary.text
	_place_row_texts()


# What a stat gives at a rank, for example "40%" or "6 HEARTS".
func _value_text(stat: StringName, rank: int) -> String:
	match stat:
		HeroStats.HEALTH:
			return "%d HEARTS" % (GameState.max_health + rank - HeroStats.rank(stat))
		HeroStats.STAMINA:
			return str(roundi(HeroStats.BASE_STAMINA + HeroStats.STAMINA_PER_RANK * rank))
		HeroStats.ATTACK:
			return "%d%%" % roundi(HeroStats.CRITICAL_CHANCE * rank * 100.0)
		HeroStats.DEFENSE:
			return "%d%%" % roundi(HeroStats.BLOCK_CHANCE * rank * 100.0)
	return ""


# Puts the texts that are lined up on the right, or that shake, in place.
func _place_row_texts() -> void:
	_xp_value.position.x = XP_BAR.end.x - _xp_value.get_text_size().x
	_next.position.x = _now.position.x + _now.get_text_size().x + 5.0
	for i: int in HeroStats.STATS.size():
		var stat := HeroStats.STATS[i]
		var row := _row_rect(i)
		var value := _row_values[stat]
		value.position.x = row.end.x - 5.0 - value.get_text_size().x
		_row_labels[stat].position.x = row.position.x + 18.0
		var chosen := i == _list.selected
		_row_labels[stat].color = (
			STAT_COLORS[stat].lerp(Color.WHITE, 0.45) if chosen else TEXT_COLOR
		)
		var flash := stat == _raised and _raise_timer > 0.0
		value.color = GOLD_LIGHT if flash else (TEXT_COLOR if chosen else MUTED)


func _add_text(spot: Vector2, color: Color) -> PixelText:
	var words := PixelText.new()
	words.position = spot
	words.color = color
	add_child(words)
	return words


# The row of stat number index, moved sideways while it shakes.
func _row_rect(index: int) -> Rect2:
	var row := FIRST_ROW
	row.position.y += index * ROW_STEP
	if _shake_timer > 0.0 and index == HeroStats.STATS.find(_shaken):
		row.position.x += roundf(sin(_shake_timer * 60.0) * 2.0)
	return row


# The middle of gem number gem of stat row index.
func _gem_spot(index: int, gem: int) -> Vector2:
	var row := _row_rect(index)
	return Vector2(GEMS_X + gem * GEM_STEP, row.position.y + 7.0)


func _draw_board() -> void:
	_draw_background()
	_draw_title_flourish()
	_draw_card()
	_draw_xp_bar()
	if HeroStats.points > 0:
		# A gem that pulses next to the points.
		var pulse := 0.5 + 0.5 * sin(_age * 5.0)
		_draw_gem(Vector2(124, 56), 3.0 + pulse, GOLD.lerp(GOLD_LIGHT, pulse), true)
	for i: int in HeroStats.STATS.size():
		_draw_row(i)
	_draw_frame(ABOUT_BOX, ROW_COLOR, EDGE_COLOR.darkened(0.3))


func _draw_background() -> void:
	var bands := 18
	for band: int in bands:
		var color := BACK_TOP.lerp(BACK_BOTTOM, float(band) / (bands - 1))
		_board.draw_rect(Rect2(0, band * 10, 320, 10), color)
	# Faint stars that twinkle.
	for i: int in 26:
		var spot := Vector2((i * 97 + 13) % 320, (i * 53 + 7) % 180)
		var twinkle := 0.5 + 0.5 * sin(_age * 1.7 + i * 2.3)
		_board.draw_rect(Rect2(spot, Vector2.ONE), Color(0.8, 0.75, 1.0, 0.08 + 0.18 * twinkle))


# Golden lines with a gem at each end, either side of the title.
func _draw_title_flourish() -> void:
	var half := _title.get_text_size().x / 2.0
	var y := _title.position.y
	for side: float in [-1.0, 1.0]:
		var inner := _title.position.x + side * (half + 8.0)
		var outer := _title.position.x + side * (half + 58.0)
		_board.draw_line(Vector2(minf(inner, outer), y), Vector2(maxf(inner, outer), y), GOLD_DARK)
		_board.draw_line(
			Vector2(minf(inner, outer), y - 2),
			Vector2(maxf(inner, outer), y - 2),
			GOLD.darkened(0.6)
		)
		_draw_gem(Vector2(outer, y - 1), 3.0, GOLD, true)


func _draw_card() -> void:
	_draw_frame(CARD, CARD_COLOR, EDGE_COLOR)
	# A soft light behind the hero, slowly breathing.
	var glow_centre := Vector2(FEET.x, FEET.y - 36)
	var breath := sin(_age * 2.0) * 2.0
	for ring: int in 4:
		var color := Color(0.75, 0.6, 1.0, 0.05 + ring * 0.025)
		_board.draw_circle(glow_centre, 40.0 - ring * 9.0 + breath, color)
	# Motes of light rising inside the card.
	for i: int in 12:
		var x := CARD.position.x + 8.0 + float((i * 37) % 84)
		var rise := fmod(_age * (8.0 + i % 4 * 3.0) + i * 19.0, 90.0)
		var spot := Vector2(x, CARD.position.y + 98.0 - rise)
		var fade := 1.0 - rise / 90.0
		_board.draw_rect(Rect2(spot.round(), Vector2.ONE), Color(1.0, 0.9, 0.6, 0.55 * fade))
	# The stone pedestal under the hero.
	_draw_ellipse(FEET + Vector2(0, 4), Vector2(30, 7), Color(0.16, 0.13, 0.26))
	_draw_ellipse(FEET + Vector2(0, 1), Vector2(30, 7), Color(0.36, 0.32, 0.5))
	_draw_ellipse(FEET + Vector2(0, 1), Vector2(26, 5), Color(0.46, 0.42, 0.62))
	_draw_ellipse(FEET + Vector2(0, 1), Vector2(14, 3), Color(0.0, 0.0, 0.0, 0.35))
	# The ribbon with the level on it, its ends cut in a V.
	var ribbon := Rect2(CARD.position.x - 4, 130, CARD.size.x + 8, 15)
	for side: float in [0.0, 1.0]:
		var x := ribbon.position.x + side * ribbon.size.x
		var inward := 1.0 if side == 0.0 else -1.0
		var tail := PackedVector2Array(
			[
				Vector2(x - inward * 6.0, ribbon.position.y + 3),
				Vector2(x + inward * 10.0, ribbon.position.y + 3),
				Vector2(x + inward * 10.0, ribbon.end.y + 3),
				Vector2(x - inward * 6.0, ribbon.end.y + 3),
				Vector2(x, ribbon.position.y + 10.5),
			]
		)
		_board.draw_colored_polygon(tail, RIBBON_COLOR.darkened(0.45))
	_board.draw_rect(ribbon, RIBBON_COLOR)
	_board.draw_rect(
		Rect2(ribbon.position, Vector2(ribbon.size.x, 1)), RIBBON_COLOR.lightened(0.35)
	)
	_board.draw_rect(
		Rect2(ribbon.position.x, ribbon.end.y - 1, ribbon.size.x, 1), RIBBON_COLOR.darkened(0.4)
	)


func _draw_xp_bar() -> void:
	_board.draw_rect(XP_BAR.grow(1.0), DARK_EDGE)
	_board.draw_rect(XP_BAR, Color(0.08, 0.06, 0.14))
	var part := 1.0
	if HeroStats.level < HeroStats.MAX_LEVEL:
		part = float(HeroStats.xp) / float(HeroStats.xp_to_next_level())
	var full := roundf(XP_BAR.size.x * part)
	if full > 0.0:
		_board.draw_rect(Rect2(XP_BAR.position, Vector2(full, XP_BAR.size.y)), GOLD)
		_board.draw_rect(Rect2(XP_BAR.position, Vector2(full, 1)), GOLD_LIGHT)
		_board.draw_rect(
			Rect2(XP_BAR.position + Vector2(0, XP_BAR.size.y - 2), Vector2(full, 2)), GOLD_DARK
		)
		# A shine that sweeps along the filled part now and then.
		var sweep := fmod(_age * 90.0, full + 160.0) - 10.0
		if sweep < full:
			var shine := Rect2(
				XP_BAR.position.x + maxf(sweep, 0.0), XP_BAR.position.y + 1, 0, XP_BAR.size.y - 3
			)
			shine.size.x = clampf(sweep + 6.0, 0.0, full) - maxf(sweep, 0.0)
			_board.draw_rect(shine, Color(1, 1, 1, 0.45))
	# A notch every tenth of the way.
	for i: int in range(1, 10):
		var x := XP_BAR.position.x + roundf(XP_BAR.size.x * i / 10.0)
		_board.draw_rect(Rect2(x, XP_BAR.position.y + 1, 1, XP_BAR.size.y - 2), Color(0, 0, 0, 0.3))


func _draw_row(index: int) -> void:
	var stat := HeroStats.STATS[index]
	var row := _row_rect(index)
	var chosen := index == _list.selected
	var color := STAT_COLORS[stat]
	_draw_frame(
		row, CHOSEN_COLOR if chosen else ROW_COLOR, color if chosen else EDGE_COLOR.darkened(0.45)
	)
	if chosen:
		# A pointer that bobs left of the chosen row.
		var bob := roundf(sin(_age * 7.0))
		var tip := Vector2(row.position.x - 3 + bob, row.position.y + 7.5)
		_board.draw_colored_polygon(
			PackedVector2Array([tip, tip + Vector2(-4, -4), tip + Vector2(-4, 4)]), GOLD
		)
	_board.draw_texture(ICONS[stat], row.position + Vector2(4, 2.5))
	var rank := HeroStats.rank(stat)
	for gem: int in HeroStats.MAX_RANK:
		var spot := _gem_spot(index, gem)
		if gem < rank:
			_draw_gem(spot, 3.0, color, true)
		else:
			_draw_gem(spot, 3.0, EMPTY_GEM, false)
	if HeroStats.can_raise(stat):
		# A "+" that pulses where a point can go.
		var pulse := 0.6 + 0.4 * sin(_age * 6.0 + index)
		var plus := Vector2(_gem_spot(index, HeroStats.MAX_RANK).x + 1, row.position.y + 7.5)
		var plus_color := NEXT_COLOR
		plus_color.a = pulse
		_board.draw_rect(Rect2(plus.x - 2, plus.y - 0.5, 5, 1), plus_color)
		_board.draw_rect(Rect2(plus.x, plus.y - 2.5, 1, 5), plus_color)


# Drawn over everything: the gem that was just lit and its sparks.
func _draw_front() -> void:
	if _raise_timer > 0.0 and _raised != &"":
		var t := 1.0 - _raise_timer / RAISE_TIME
		var index := HeroStats.STATS.find(_raised)
		var spot := _gem_spot(index, HeroStats.rank(_raised) - 1)
		var ring := Color(1, 1, 1, 1.0 - t)
		_front.draw_arc(spot, 3.0 + 12.0 * t, 0.0, TAU, 20, ring, 1.0)
		var flash := Color.WHITE.lerp(STAT_COLORS[_raised], t)
		_draw_gem(spot, 3.0 + 2.0 * (1.0 - t), flash, true, _front)
	for i: int in _spark_ages.size():
		var life := _spark_ages[i] / RAISE_TIME
		if life >= 1.0:
			continue
		var color := _spark_color.lerp(Color.WHITE, 0.4 if i % 2 == 0 else 0.0)
		color.a = 1.0 - life
		var size := Vector2(2, 2) if i % 3 != 2 else Vector2.ONE
		_front.draw_rect(
			Rect2(_spark_spots[i].round() - Vector2.ONE, size + Vector2(2, 2)),
			Color(0, 0, 0, color.a * 0.5)
		)
		_front.draw_rect(Rect2(_spark_spots[i].round(), size), color)


# A panel: a dark line round it, a coloured inner edge and gold corner studs.
func _draw_frame(box: Rect2, fill: Color, edge: Color) -> void:
	_board.draw_rect(box.grow(1.0), DARK_EDGE)
	_board.draw_rect(box, fill)
	_board.draw_rect(box.grow(-0.5), edge, false, 1.0)
	_board.draw_rect(
		Rect2(box.position.x + 1, box.position.y + 1, box.size.x - 2, 1), Color(1, 1, 1, 0.06)
	)
	for corner: Vector2 in [
		box.position,
		Vector2(box.end.x - 2, box.position.y),
		Vector2(box.position.x, box.end.y - 2),
		box.end - Vector2(2, 2)
	]:
		_board.draw_rect(Rect2(corner, Vector2(2, 2)), GOLD_DARK)


# A diamond-shaped gem with a light top-left edge.
func _draw_gem(centre: Vector2, radius: float, color: Color, lit: bool, on: Node2D = null) -> void:
	var canvas := _board if on == null else on
	var points := PackedVector2Array(
		[
			centre + Vector2(0, -radius - 0.5),
			centre + Vector2(radius + 0.5, 0),
			centre + Vector2(0, radius + 0.5),
			centre + Vector2(-radius - 0.5, 0),
		]
	)
	var outline := points.duplicate()
	outline.append(points[0])
	canvas.draw_colored_polygon(points, color)
	if lit:
		canvas.draw_line(points[3], points[0], color.lerp(Color.WHITE, 0.6))
	canvas.draw_polyline(outline, DARK_EDGE if lit else EDGE_COLOR.darkened(0.35), 1.0)


func _draw_ellipse(centre: Vector2, radii: Vector2, color: Color) -> void:
	_board.draw_set_transform(centre, 0.0, Vector2(1.0, radii.y / radii.x))
	_board.draw_circle(Vector2.ZERO, radii.x, color)
	_board.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
