extends Node2D
## Shown after the final boss is beaten. Any confirm button goes back to the
## title screen.

const TITLE_SCENE := "res://src/main/main.tscn"
## The ids of the hidden places, counted as SECRETS: cracked walls, and the
## old seal in the Forgotten Shrine.
const SECRETS: Array[StringName] = [
	&"beach_cliff_wall", &"grotto_wall", &"ship_secret_wall", &"shrine_seal"
]

var _age: float = 0.0
var _leaving: bool = false

@onready var _stats: PixelText = $Stats


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.06, 0.05, 0.1))
	var found := 0
	for id: StringName in SECRETS:
		if GameState.has_flag(id):
			found += 1
	_stats.text = (
		"HEARTS %d   COINS %d   SECRETS %d OF %d\n%s"
		% [GameState.max_health, GameState.coins, found, SECRETS.size(), PlayStats.summary()]
	)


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
