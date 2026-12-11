class_name HeroPage
extends ScreenPage
## The HERO page of the HERO screen: Hydra on a pedestal with the level on a
## ribbon, the experience towards the next level, the points to spend and
## the four stats (HEALTH, STAMINA, ATTACK, DEFENSE; see
## src/autoload/hero_stats.gd), each with its icon, five gems for its rank
## and what it gives now. A row of pictures along the bottom shows the
## hearts, the steel plates of the mail, the stamina, the coins, the foes
## defeated and the time played. Every one of these has a tip.
##
## Enter or a click on a stat spends a point on it: its new gem lights up
## with sparks and the hero swings the sword. Without a point the row
## shakes.

const LABELS: Dictionary[StringName, String] = {
	HeroStats.HEALTH: "HEALTH",
	HeroStats.STAMINA: "STAMINA",
	HeroStats.ATTACK: "ATTACK",
	HeroStats.DEFENSE: "DEFENSE",
}
## What each stat does.
const ABOUT: Dictionary[StringName, String] = {
	HeroStats.HEALTH: "ONE MORE HEART FOR EACH RANK.",
	HeroStats.STAMINA: "MORE DASHES AND SPIN ATTACKS BEFORE YOU TIRE.",
	HeroStats.ATTACK: "A CHANCE OF A CRITICAL HIT: ONE MORE DAMAGE.",
	HeroStats.DEFENSE: "A CHANCE TO BLOCK A BLOW AND TAKE NO DAMAGE.",
}
const HEART_ICON: Texture2D = preload("res://assets/ui/icons/icon_heart_container.png")
const STAMINA_ICON: Texture2D = preload("res://assets/ui/icons/icon_stamina.png")
const ICONS: Dictionary[StringName, Texture2D] = {
	HeroStats.HEALTH: HEART_ICON,
	HeroStats.STAMINA: STAMINA_ICON,
	HeroStats.ATTACK: preload("res://assets/ui/icons/icon_sword.png"),
	HeroStats.DEFENSE: preload("res://assets/ui/icons/icon_shield.png"),
}
## Each stat's colour: its gems, its frame when in focus, its sparks.
const STAT_COLORS: Dictionary[StringName, Color] = {
	HeroStats.HEALTH: Color(1.0, 0.36, 0.42),
	HeroStats.STAMINA: Color(0.4, 0.92, 0.45),
	HeroStats.ATTACK: Color(1.0, 0.78, 0.3),
	HeroStats.DEFENSE: Color(0.45, 0.72, 1.0),
}
const HERO_FRAMES: SpriteFrames = preload("res://assets/sprites/player/hero_frames.tres")
const STAR_ICON: Texture2D = preload("res://assets/ui/icons/icon_star.png")
const GEM_ICON: Texture2D = preload("res://assets/ui/icons/icon_gem.png")
## The pictures along the bottom, in order.
const CHIPS: Array[StringName] = [&"hearts", &"plates", &"stamina", &"coins", &"foes", &"time"]
const CHIP_ICONS: Array[Texture2D] = [
	HEART_ICON,
	preload("res://assets/ui/icons/icon_mail.png"),
	STAMINA_ICON,
	preload("res://assets/ui/icons/icon_coins.png"),
	preload("res://assets/ui/icons/icon_skull.png"),
	preload("res://assets/ui/icons/icon_clock.png"),
]
## The names and words of the tips of the pictures along the bottom.
const CHIP_TITLES: Dictionary[StringName, String] = {
	&"hearts": "HEARTS",
	&"plates": "MAIL PLATES",
	&"stamina": "STAMINA",
	&"coins": "COINS",
	&"foes": "FOES DEFEATED",
	&"time": "TIME PLAYED",
}
const CHIP_WORDS: Dictionary[StringName, String] = {
	&"hearts": "WHEN THE LAST ONE IS LOST, A POTION SAVES YOU. FOUR PIECES OF HEART MAKE ONE MORE.",
	&"plates": "STEEL PLATES TAKE BLOWS BEFORE YOUR HEARTS AND MEND BY THEMSELVES.",
	&"stamina": "A DASH OR A SPIN ATTACK USES SOME. IT FILLS UP AGAIN BY ITSELF.",
	&"coins": "SPEND THEM IN THE SHOPS, AT THE TAVERN AND THE INN.",
	&"foes": "EVERY FOE YOU HAVE DEFEATED ON THIS ADVENTURE.",
	&"time": "HOW LONG THIS ADVENTURE HAS LASTED.",
}
const NO_MAIL_WORDS := "HEDDA THE SMITH IN SUNHAVEN FORGES MAIL FOR COINS AND SCRAP."
## The spots before the stats: the experience and the points.
const XP_SPOT := 0
const POINTS_SPOT := 1
const FIRST_STAT_SPOT := 2
## The panel with the hero, the experience (its spot and its bar), the
## points, the first stat row (the others follow ROW_STEP lower) and the
## first picture along the bottom (the others follow CHIP_STEP to the right).
const CARD := Rect2(10, 29, 100, 116)
const XP_BOX := Rect2(118, 27, 194, 23)
const XP_BAR := Rect2(120, 40, 190, 7)
const POINTS_BOX := Rect2(118, 52, 194, 12)
const FIRST_ROW := Rect2(120, 68, 190, 15)
const ROW_STEP := 18.0
const FIRST_CHIP := Rect2(10, 152, 46, 14)
const CHIP_STEP := 50.0
## Where the hero stands, and the gems of a row (left of the first, spacing).
const FEET := Vector2(60, 116)
const GEMS_X := 192.0
const GEM_STEP := 9.0
## Seconds the hero faces each way while turning, and how long the effects
## of a spent point and of a shaking row last.
const TURN_TIME := 1.4
const RAISE_TIME := 0.7
const SHAKE_TIME := 0.3
const CARD_COLOR := Color(0.13, 0.09, 0.22)
const ROW_COLOR := Color(0.12, 0.09, 0.2)
const CHOSEN_COLOR := Color(0.21, 0.15, 0.33)
const RIBBON_COLOR := Color(0.55, 0.16, 0.36)
const EMPTY_GEM := Color(0.07, 0.05, 0.12)
const FACINGS: Array[StringName] = [&"idle_down", &"idle_side", &"idle_up", &"idle_side"]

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
var _hero := AnimatedSprite2D.new()
var _level: PixelText = null
var _xp_value: PixelText = null
var _points: PixelText = null
var _row_labels: Dictionary[StringName, PixelText] = {}
var _row_values: Dictionary[StringName, PixelText] = {}
var _chip_texts: Array[PixelText] = []


func _ready() -> void:
	_hero.name = "Hero"
	_hero.sprite_frames = HERO_FRAMES
	_hero.offset = Vector2(0, -46)
	_hero.position = FEET + Vector2(0, 2)
	_hero.material = Outfits.dyed_material(Outfits.worn)
	add_child(_hero)
	_hero.play(FACINGS[0])
	_hero.animation_finished.connect(_on_hero_animation_finished)
	var hero_mode := _add_text(Vector2(60, 37), Color(1.0, 0.5, 0.45), "HERO MODE")
	hero_mode.centered = true
	hero_mode.visible = HeroMode.is_on()
	_level = _add_text(Vector2(60, 136), Color(1, 0.86, 0.35))
	_level.centered = true
	_level.big = true
	_add_text(XP_BOX.position + Vector2(16, 3), MUTED, "EXPERIENCE")
	_xp_value = _add_text(XP_BOX.position + Vector2(0, 3), GOLD)
	_points = _add_text(POINTS_BOX.position + Vector2(16, 2), MUTED)
	for i: int in HeroStats.STATS.size():
		var stat := HeroStats.STATS[i]
		var row := _row_rect(i)
		_row_labels[stat] = _add_text(row.position + Vector2(18, 4), TEXT_COLOR, LABELS[stat])
		_row_values[stat] = _add_text(row.position + Vector2(0, 4), TEXT_COLOR)
	for i: int in CHIPS.size():
		var chip := _chip_rect(i)
		_chip_texts.append(_add_text(chip.position + Vector2(15, 3), TEXT_COLOR))
	refresh()


func _process(delta: float) -> void:
	super(delta)
	_raise_timer = maxf(_raise_timer - delta, 0.0)
	_shake_timer = maxf(_shake_timer - delta, 0.0)
	_turn_timer -= delta
	if _turn_timer <= 0.0 and not is_cheering():
		_turn_timer = TURN_TIME
		_turn = (_turn + 1) % FACINGS.size()
		_hero.play(FACINGS[_turn])
		_hero.flip_h = _turn == 3
	for i: int in _spark_ages.size():
		_spark_ages[i] += delta
		_spark_speeds[i] += Vector2(0, 160.0 * delta)
		_spark_spots[i] += _spark_speeds[i] * delta
	_place_row_texts()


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
	_hero.flip_h = false
	_hero.play(&"attack_down")
	refresh()
	return true


## True while the hero swings the sword for a spent point.
func is_cheering() -> bool:
	return _hero.animation == &"attack_down" and _hero.is_playing()


func spot_count() -> int:
	return FIRST_STAT_SPOT + HeroStats.STATS.size() + CHIPS.size()


func spot_rect(index: int) -> Rect2:
	if index == XP_SPOT:
		return XP_BOX
	if index == POINTS_SPOT:
		return POINTS_BOX
	var stat := index - FIRST_STAT_SPOT
	if stat < HeroStats.STATS.size():
		return _row_rect(stat)
	return _chip_rect(stat - HeroStats.STATS.size())


func spot_id(index: int) -> StringName:
	if index == XP_SPOT:
		return &"xp"
	if index == POINTS_SPOT:
		return &"points"
	var stat := index - FIRST_STAT_SPOT
	if stat >= 0 and stat < HeroStats.STATS.size():
		return HeroStats.STATS[stat]
	var chip := stat - HeroStats.STATS.size()
	return CHIPS[chip] if chip >= 0 and chip < CHIPS.size() else &""


func tip(index: int) -> Dictionary:
	var id := spot_id(index)
	if id in HeroStats.STATS:
		return _stat_tip(id)
	match id:
		&"xp":
			var words := "DEFEAT FOES TO EARN EXPERIENCE. EACH NEW LEVEL GIVES A POINT."
			var title := "LEVEL %d   %s" % [HeroStats.level, _xp_value.text]
			return {"icon": STAR_ICON, "title": title, "text": words, "color": GOLD}
		&"points":
			var words := "EACH NEW LEVEL GIVES ONE POINT. SPEND IT ON A STAT BELOW."
			return {"icon": GEM_ICON, "title": _points.text, "text": words, "color": GOLD}
	return _chip_tip(id)


func use(index: int) -> bool:
	var id := spot_id(index)
	if id in HeroStats.STATS:
		raise_stat(id)
		return true
	return false


func use_words() -> String:
	return "SPEND"


func start_spot() -> int:
	for i: int in HeroStats.STATS.size():
		if HeroStats.can_raise(HeroStats.STATS[i]):
			return FIRST_STAT_SPOT + i
	return FIRST_STAT_SPOT


func refresh() -> void:
	_level.text = "LEVEL %d" % HeroStats.level
	if HeroStats.level < HeroStats.MAX_LEVEL:
		_xp_value.text = "%d / %d XP" % [HeroStats.xp, HeroStats.xp_to_next_level()]
	else:
		_xp_value.text = "HIGHEST LEVEL"
	_points.text = "POINTS TO SPEND: %d" % HeroStats.points
	_points.color = GOLD if HeroStats.points > 0 else MUTED
	for stat: StringName in HeroStats.STATS:
		_row_values[stat].text = _value_text(stat, HeroStats.rank(stat))
	var plates := Armor.max_plates()
	var values: Array[String] = [
		"%d/%d" % [GameState.health, GameState.max_health],
		"%d/%d" % [GameState.armor_plates, plates] if plates > 0 else "-",
		str(roundi(HeroStats.max_stamina())),
		str(GameState.coins),
		str(GameState.foes_defeated),
		_short_time(GameState.play_time),
	]
	for i: int in CHIPS.size():
		_chip_texts[i].text = values[i]
	_place_row_texts()
	queue_redraw()


## Everything the page says, top to bottom (the tests read it). Each stat
## row reads like "HEALTH: 1/5 4 HEARTS" (the rank is shown as gems).
func shown_text() -> String:
	var lines := PackedStringArray([_level.text, "EXPERIENCE " + _xp_value.text, _points.text])
	for stat: StringName in HeroStats.STATS:
		var rank := "%d/%d" % [HeroStats.rank(stat), HeroStats.MAX_RANK]
		lines.append("%s: %s %s" % [LABELS[stat], rank, _row_values[stat].text])
	var chips := PackedStringArray()
	for i: int in CHIPS.size():
		chips.append("%s %s" % [String(CHIPS[i]).to_upper(), _chip_texts[i].text])
	lines.append("   ".join(chips))
	if HeroMode.is_on():
		lines.append("HERO MODE")
	return "\n".join(lines)


func _stat_tip(stat: StringName) -> Dictionary:
	var rank := HeroStats.rank(stat)
	var words := ABOUT[stat] + " NOW: " + _value_text(stat, rank) + "."
	var hint := ""
	if rank >= HeroStats.MAX_RANK:
		words += " TOP RANK!"
	else:
		words += " NEXT RANK: " + _value_text(stat, rank + 1) + "."
		if HeroStats.points > 0:
			hint = "ENTER OR CLICK: SPEND A POINT"
		else:
			words += " LEVEL UP TO EARN A POINT."
	return {
		"icon": ICONS[stat],
		"title": "%s   RANK %d OF %d" % [LABELS[stat], rank, HeroStats.MAX_RANK],
		"text": words,
		"hint": hint,
		"color": STAT_COLORS[stat].lerp(Color.WHITE, 0.35),
	}


func _chip_tip(id: StringName) -> Dictionary:
	var index := CHIPS.find(id)
	if index < 0:
		return {}
	var shown := {
		"icon": CHIP_ICONS[index],
		"title": CHIP_TITLES[id] + "   " + _chip_texts[index].text,
		"text": CHIP_WORDS[id],
		"color": GOLD,
	}
	if id == &"plates" and Armor.max_plates() == 0:
		shown["title"] = "NO MAIL YET"
		shown["text"] = NO_MAIL_WORDS
		shown["color"] = MUTED
	elif id == &"time":
		shown["title"] = CHIP_TITLES[id] + "   " + PlayStats.time_text(GameState.play_time)
		if HeroMode.is_on():
			shown["text"] = CHIP_WORDS[id] + " HERO MODE: FOES ARE TOUGHER AND HIT HARDER."
	return shown


func _on_hero_animation_finished() -> void:
	_turn = 0
	_turn_timer = TURN_TIME
	_hero.flip_h = false
	_hero.play(FACINGS[0])


# The time played in at most five letters: "4:07", or "1H04" from an hour on.
func _short_time(seconds: float) -> String:
	var total := maxi(floori(seconds), 0)
	if total >= 3600:
		return "%dH%02d" % [floori(total / 3600.0), floori(total / 60.0) % 60]
	return PlayStats.time_text(seconds)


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
	var plus := _add_text(spot + Vector2(-4, -14), STAT_COLORS[stat], "+1")
	var tween := plus.create_tween()
	tween.tween_property(plus, ^"position:y", plus.position.y - 10.0, 0.6)
	tween.parallel().tween_property(plus, ^"modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.tween_callback(plus.queue_free)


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
	for i: int in HeroStats.STATS.size():
		var stat := HeroStats.STATS[i]
		var row := _row_rect(i)
		var value := _row_values[stat]
		value.position.x = row.end.x - 5.0 - value.get_text_size().x
		_row_labels[stat].position.x = row.position.x + 18.0
		var chosen := focused == FIRST_STAT_SPOT + i
		_row_labels[stat].color = (
			STAT_COLORS[stat].lerp(Color.WHITE, 0.45) if chosen else TEXT_COLOR
		)
		var flash := stat == _raised and _raise_timer > 0.0
		value.color = GOLD_LIGHT if flash else (TEXT_COLOR if chosen else MUTED)


# The row of stat number index, moved sideways while it shakes.
func _row_rect(index: int) -> Rect2:
	var row := FIRST_ROW
	row.position.y += index * ROW_STEP
	if _shake_timer > 0.0 and index == HeroStats.STATS.find(_shaken):
		row.position.x += roundf(sin(_shake_timer * 60.0) * 2.0)
	return row


func _chip_rect(index: int) -> Rect2:
	var chip := FIRST_CHIP
	chip.position.x += index * CHIP_STEP
	return chip


# The middle of gem number gem of stat row index.
func _gem_spot(index: int, gem: int) -> Vector2:
	var row := _row_rect(index)
	return Vector2(GEMS_X + gem * GEM_STEP, row.position.y + 7.0)


func _draw() -> void:
	_draw_card()
	_draw_xp()
	if HeroStats.points > 0:
		# A gem that pulses next to the points.
		var pulse := 0.5 + 0.5 * sin(_age * 5.0)
		_draw_gem(
			POINTS_BOX.position + Vector2(7, 6), 3.0 + pulse, GOLD.lerp(GOLD_LIGHT, pulse), true
		)
	else:
		draw_texture(GEM_ICON, POINTS_BOX.position + Vector2(2, 1), Color(1, 1, 1, 0.5))
	for i: int in HeroStats.STATS.size():
		_draw_row(i)
	for i: int in CHIPS.size():
		var chip := _chip_rect(i)
		_draw_frame(chip, PANEL_COLOR, EDGE_COLOR.darkened(0.2))
		draw_texture(CHIP_ICONS[i], chip.position + Vector2(3, 2))
	_draw_sparks()


func _draw_card() -> void:
	_draw_frame(CARD, CARD_COLOR, EDGE_COLOR)
	# A soft light behind the hero, slowly breathing.
	var glow_centre := Vector2(FEET.x, FEET.y - 36)
	var breath := sin(_age * 2.0) * 2.0
	for ring: int in 4:
		var color := Color(0.75, 0.6, 1.0, 0.05 + ring * 0.025)
		draw_circle(glow_centre, 40.0 - ring * 9.0 + breath, color)
	# Motes of light rising inside the card.
	for i: int in 12:
		var x := CARD.position.x + 8.0 + float((i * 37) % 84)
		var rise := fmod(_age * (8.0 + i % 4 * 3.0) + i * 19.0, 84.0)
		var spot := Vector2(x, CARD.position.y + 92.0 - rise)
		var fade := 1.0 - rise / 84.0
		draw_rect(Rect2(spot.round(), Vector2.ONE), Color(1.0, 0.9, 0.6, 0.55 * fade))
	# The stone pedestal under the hero.
	_draw_ellipse(FEET + Vector2(0, 4), Vector2(30, 7), Color(0.16, 0.13, 0.26))
	_draw_ellipse(FEET + Vector2(0, 1), Vector2(30, 7), Color(0.36, 0.32, 0.5))
	_draw_ellipse(FEET + Vector2(0, 1), Vector2(26, 5), Color(0.46, 0.42, 0.62))
	_draw_ellipse(FEET + Vector2(0, 1), Vector2(14, 3), Color(0.0, 0.0, 0.0, 0.35))
	# The ribbon with the level on it.
	var ribbon := Rect2(CARD.position.x - 4, 128, CARD.size.x + 8, 15)
	draw_rect(ribbon.grow(1.0), DARK_EDGE)
	draw_rect(ribbon, RIBBON_COLOR)
	draw_rect(Rect2(ribbon.position, Vector2(ribbon.size.x, 1)), RIBBON_COLOR.lightened(0.35))
	draw_rect(
		Rect2(ribbon.position.x, ribbon.end.y - 1, ribbon.size.x, 1), RIBBON_COLOR.darkened(0.4)
	)


func _draw_xp() -> void:
	draw_texture(STAR_ICON, XP_BOX.position + Vector2(2, 1))
	draw_rect(XP_BAR.grow(1.0), DARK_EDGE)
	draw_rect(XP_BAR, Color(0.08, 0.06, 0.14))
	var part := 1.0
	if HeroStats.level < HeroStats.MAX_LEVEL:
		part = float(HeroStats.xp) / float(HeroStats.xp_to_next_level())
	var full := roundf(XP_BAR.size.x * part)
	if full > 0.0:
		draw_rect(Rect2(XP_BAR.position, Vector2(full, XP_BAR.size.y)), GOLD)
		draw_rect(Rect2(XP_BAR.position, Vector2(full, 1)), GOLD_LIGHT)
		draw_rect(
			Rect2(XP_BAR.position + Vector2(0, XP_BAR.size.y - 2), Vector2(full, 2)), GOLD_DARK
		)
	# A notch every tenth of the way.
	for i: int in range(1, 10):
		var x := XP_BAR.position.x + roundf(XP_BAR.size.x * i / 10.0)
		draw_rect(Rect2(x, XP_BAR.position.y + 1, 1, XP_BAR.size.y - 2), Color(0, 0, 0, 0.3))


func _draw_row(index: int) -> void:
	var stat := HeroStats.STATS[index]
	var row := _row_rect(index)
	var chosen := focused == FIRST_STAT_SPOT + index
	var color := STAT_COLORS[stat]
	_draw_frame(
		row, CHOSEN_COLOR if chosen else ROW_COLOR, color if chosen else EDGE_COLOR.darkened(0.45)
	)
	draw_texture(ICONS[stat], row.position + Vector2(4, 2.5))
	var rank := HeroStats.rank(stat)
	for gem: int in HeroStats.MAX_RANK:
		var spot := _gem_spot(index, gem)
		var lit := gem < rank
		if stat == _raised and _raise_timer > 0.0 and gem == rank - 1:
			# The gem that was just lit flashes white and sends out a ring.
			var t := 1.0 - _raise_timer / RAISE_TIME
			draw_arc(spot, 3.0 + 12.0 * t, 0.0, TAU, 20, Color(1, 1, 1, 1.0 - t), 1.0)
			_draw_gem(spot, 3.0 + 2.0 * (1.0 - t), Color.WHITE.lerp(color, t), true)
		else:
			_draw_gem(spot, 3.0, color if lit else EMPTY_GEM, lit)
	if HeroStats.can_raise(stat):
		# A "+" that pulses where a point can go.
		var pulse := 0.6 + 0.4 * sin(_age * 6.0 + index)
		var plus := Vector2(_gem_spot(index, HeroStats.MAX_RANK).x + 1, row.position.y + 7.5)
		var plus_color := GOOD_COLOR
		plus_color.a = pulse
		draw_rect(Rect2(plus.x - 2, plus.y - 0.5, 5, 1), plus_color)
		draw_rect(Rect2(plus.x, plus.y - 2.5, 1, 5), plus_color)


func _draw_sparks() -> void:
	for i: int in _spark_ages.size():
		var life := _spark_ages[i] / RAISE_TIME
		if life >= 1.0:
			continue
		var color := _spark_color.lerp(Color.WHITE, 0.4 if i % 2 == 0 else 0.0)
		color.a = 1.0 - life
		var size := Vector2(2, 2) if i % 3 != 2 else Vector2.ONE
		draw_rect(Rect2(_spark_spots[i].round(), size), color)


func _draw_ellipse(centre: Vector2, radii: Vector2, color: Color) -> void:
	draw_set_transform(centre, 0.0, Vector2(1.0, radii.y / radii.x))
	draw_circle(Vector2.ZERO, radii.x, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
