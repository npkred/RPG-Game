class_name VictoryScreen
extends Node2D
## Shown after the final boss is beaten: how much of the adventure is done,
## then eight boxes with a picture each: the hearts, the coins, the level,
## the time played, the quests done, the secrets and pieces of heart found,
## and the foes defeated. Any confirm button goes back to the title screen.

const TITLE_SCENE := "res://src/main/main.tscn"
const ICON_FOLDER := "res://assets/ui/icons/"
## The boxes, on the 320 x 180 grid of the Chips node: the first one, the
## size of one, the step to the next, and how many in a row.
const FIRST_CHIP := Vector2(6, 31)
const CHIP_SIZE := Vector2(74, 18)
const CHIP_STEP := Vector2(78, 21)
const COLUMNS := 4
const FILL := Color(0.1, 0.07, 0.18)
const EDGE := Color(0.36, 0.3, 0.52)
const DARK_EDGE := Color(0.03, 0.02, 0.07)
const GOLD_DARK := Color(0.78, 0.52, 0.14)
const VALUE_COLOR := Color(1.0, 0.95, 0.7)
const NAME_COLOR := Color(0.65, 0.62, 0.8)

var _age: float = 0.0
var _leaving: bool = false
## Each box: [picture, value, name].
var _chips: Array[Array] = []
var _icons: Array[Texture2D] = []

@onready var _complete: PixelText = $Complete
@onready var _chip_layer: Node2D = $Chips


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.06, 0.05, 0.1))
	($Hero as CanvasItem).material = Outfits.dyed_material(Outfits.worn)
	# The quests, secrets and pieces of heart are listed in
	# data/world/journal.json.
	var quests := Journal.count_quests()
	var secrets := Journal.count("secrets")
	var pieces := Journal.count("heart_pieces")
	_chips = [
		["icon_heart_container", str(GameState.max_health), "HEARTS"],
		["icon_coins", str(GameState.coins), "COINS"],
		["icon_star", str(HeroStats.level), "LEVEL"],
		["icon_clock", PlayStats.time_text(GameState.play_time), "TIME"],
		["icon_quest_done", "%d/%d" % [quests.x, quests.y], "QUESTS"],
		["icon_secret", "%d/%d" % [secrets.x, secrets.y], "SECRETS"],
		["icon_heart_piece", "%d/%d" % [pieces.x, pieces.y], "PIECES"],
		["icon_skull", str(GameState.foes_defeated), "FOES"],
	]
	for i: int in _chips.size():
		var box := chip_rect(i)
		_icons.append(load(ICON_FOLDER + str(_chips[i][0]) + ".png") as Texture2D)
		_add_text(str(_chips[i][1]), box.position + Vector2(16, 1), VALUE_COLOR)
		_add_text(str(_chips[i][2]), box.position + Vector2(16, 9), NAME_COLOR)
	_chip_layer.draw.connect(_draw_chips)
	var percent := Journal.completion()
	_complete.text = "COMPLETE %d%%" % percent
	if percent >= 100:
		_complete.text = "COMPLETE 100%!  EVERYTHING FOUND!"


func _process(delta: float) -> void:
	_age += delta


func _unhandled_input(event: InputEvent) -> void:
	# A short wait, so the button that beat the boss does not skip this screen.
	if _age < 1.0 or _leaving:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack"):
		_leaving = true
		Sound.play(&"menu_select", 0.0)
		get_tree().change_scene_to_file(TITLE_SCENE)


## Where box number index is, on the 320 x 180 grid of the Chips node.
func chip_rect(index: int) -> Rect2:
	var cell := Vector2(index % COLUMNS, floorf(index / float(COLUMNS)))
	return Rect2(FIRST_CHIP + cell * CHIP_STEP, CHIP_SIZE)


## What the boxes say, for example "HEARTS 6   COINS 152 ..." (for the tests).
func stats_text() -> String:
	var parts := PackedStringArray()
	for chip: Array in _chips:
		parts.append("%s %s" % [chip[2], chip[1]])
	return "   ".join(parts)


func _add_text(words: String, spot: Vector2, color: Color) -> void:
	var label := PixelText.new()
	label.text = words
	label.position = spot
	label.color = color
	_chip_layer.add_child(label)


func _draw_chips() -> void:
	for i: int in _chips.size():
		var box := chip_rect(i)
		_chip_layer.draw_rect(box.grow(1.0), DARK_EDGE)
		_chip_layer.draw_rect(box, FILL)
		_chip_layer.draw_rect(box.grow(-0.5), EDGE, false, 1.0)
		for corner: Vector2 in [box.position, Vector2(box.end.x - 2, box.position.y)]:
			_chip_layer.draw_rect(Rect2(corner, Vector2(2, 2)), GOLD_DARK)
		_chip_layer.draw_texture(_icons[i], box.position + Vector2(3, 4))
