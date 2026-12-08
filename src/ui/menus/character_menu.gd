class_name CharacterMenu
extends CanvasLayer
## The CHARACTER page, opened from the pause menu: the hero, the level, the
## XP towards the next level, the points to spend and the four stats
## (HEALTH, STAMINA, ATTACK, DEFENSE; see src/autoload/hero_stats.gd).
##
## Up and down (or the mouse) choose a stat, Enter (or a click) spends a point
## on it, Esc or the pause button goes back. Laid out on a 320 x 180 grid and
## drawn twice as big, like the HUD.

## The page was closed.
signal closed

const LABELS: Dictionary[StringName, String] = {
	HeroStats.HEALTH: "HEALTH",
	HeroStats.STAMINA: "STAMINA",
	HeroStats.ATTACK: "ATTACK",
	HeroStats.DEFENSE: "DEFENSE",
}
## What each stat does (at most 31 letters a line, to fit the page).
const ABOUT: Dictionary[StringName, String] = {
	HeroStats.HEALTH: "ONE MORE HEART FOR EACH RANK.",
	HeroStats.STAMINA: "A LONGER STAMINA BAR, FOR MORE\nDASHES AND SPIN ATTACKS.",
	HeroStats.ATTACK: "EACH RANK: 20% MORE CHANCE OF\nA CRITICAL HIT (+1 DAMAGE).",
	HeroStats.DEFENSE: "EACH RANK: 10% MORE CHANCE TO\nBLOCK A BLOW (NO DAMAGE).",
}
## The XP bar, and the panel behind the hero.
const XP_BAR := Rect2(120, 46, 188, 4)
const PANEL := Rect2(12, 24, 96, 122)
const PANEL_COLOR := Color(0.13, 0.09, 0.22, 1)
const EDGE_COLOR := Color(0.55, 0.45, 0.8, 0.8)
const BAR_BACK := Color(0, 0, 0, 0.7)
const XP_COLOR := Color(1.0, 0.82, 0.3)
const SHADOW_COLOR := Color(0, 0, 0, 0.35)

@onready var _list: MenuList = $Stats
@onready var _level: PixelText = $Level
@onready var _info: PixelText = $Info
@onready var _about: PixelText = $About
@onready var _summary: PixelText = $Summary
@onready var _board: Node2D = $Board


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for stat: StringName in HeroStats.STATS:
		_list.add_item(stat, LABELS[stat])
	_list.chosen.connect(_on_chosen)
	_board.draw.connect(_draw_board)
	_refresh()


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
## or the stat is at its highest rank).
func raise_stat(stat: StringName) -> bool:
	if not HeroStats.raise(stat):
		Sound.play(&"locked", 0.0)
		return false
	Sound.play(&"item_get", 0.0)
	_refresh()
	return true


## Everything the page says, top to bottom (the tests read it).
func shown_text() -> String:
	var lines := PackedStringArray([_level.text, _info.text])
	for stat: StringName in HeroStats.STATS:
		lines.append(_list.item_text(stat))
	lines.append_array([_about.text, _summary.text])
	return "\n".join(lines)


## The list of stats (for the tests).
func get_choices() -> MenuList:
	return _list


## Chooses a stat, as up and down would (for the screenshots).
func pick(stat: StringName) -> void:
	_list.select(stat)
	_refresh()


func _on_chosen(stat: StringName) -> void:
	raise_stat(stat)


func _refresh() -> void:
	_level.text = "LEVEL %d" % HeroStats.level
	var next := "HIGHEST LEVEL"
	if HeroStats.level < HeroStats.MAX_LEVEL:
		next = "XP %d OF %d" % [HeroStats.xp, HeroStats.xp_to_next_level()]
	_info.text = "%s\n\n\nPOINTS TO SPEND: %d" % [next, HeroStats.points]
	for stat: StringName in HeroStats.STATS:
		var shown := "%s: %d/%d" % [LABELS[stat], HeroStats.rank(stat), HeroStats.MAX_RANK]
		_list.set_label(stat, shown)
	var chosen := _list.selected_id()
	var now := ""
	match chosen:
		HeroStats.HEALTH:
			now = "NOW: %d HEARTS" % GameState.max_health
		HeroStats.STAMINA:
			now = "NOW: %d STAMINA" % roundi(HeroStats.max_stamina())
		HeroStats.ATTACK:
			now = "NOW: %d%% CRITICAL HITS" % roundi(HeroStats.critical_chance() * 100.0)
		HeroStats.DEFENSE:
			now = "NOW: %d%% OF BLOWS BLOCKED" % roundi(HeroStats.block_chance() * 100.0)
	_about.text = ABOUT.get(chosen, "") + "\n" + now
	_summary.text = (
		"FOES DEFEATED %d   TIME PLAYED %s"
		% [GameState.foes_defeated, PlayStats.time_text(GameState.play_time)]
	)
	_board.queue_redraw()


func _draw_board() -> void:
	_board.draw_rect(PANEL, PANEL_COLOR)
	_board.draw_rect(PANEL.grow(-0.5), EDGE_COLOR, false, 1.0)
	# A shadow under the hero's feet.
	var feet := Vector2(PANEL.get_center().x, 124)
	_board.draw_rect(Rect2(feet.x - 14, feet.y - 1, 28, 3), SHADOW_COLOR)
	_board.draw_rect(Rect2(feet.x - 10, feet.y - 2, 20, 5), SHADOW_COLOR)
	_board.draw_rect(XP_BAR.grow(1.0), BAR_BACK)
	if HeroStats.level < HeroStats.MAX_LEVEL:
		var part := float(HeroStats.xp) / float(HeroStats.xp_to_next_level())
		_board.draw_rect(Rect2(XP_BAR.position, XP_BAR.size * Vector2(part, 1.0)), XP_COLOR)
	else:
		_board.draw_rect(XP_BAR, XP_COLOR)
