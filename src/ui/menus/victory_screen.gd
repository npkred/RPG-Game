extends Node2D
## Shown after the final boss is beaten: what was found, how much of the
## adventure is done, the time played. Any confirm button goes back to the
## title screen.

const TITLE_SCENE := "res://src/main/main.tscn"
var _age: float = 0.0
var _leaving: bool = false

@onready var _stats: PixelText = $Stats
@onready var _complete: PixelText = $Complete


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.06, 0.05, 0.1))
	# The quests, secrets and pieces of heart are listed in
	# data/world/journal.json.
	var quests := Journal.count_quests()
	var secrets := Journal.count("secrets")
	var pieces := Journal.count("heart_pieces")
	_stats.text = (
		"HEARTS %d   COINS %d   QUESTS %d OF %d\nSECRETS %d OF %d   PIECES OF HEART %d OF %d\n%s"
		% [
			GameState.max_health,
			GameState.coins,
			quests.x,
			quests.y,
			secrets.x,
			secrets.y,
			pieces.x,
			pieces.y,
			PlayStats.summary(),
		]
	)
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
