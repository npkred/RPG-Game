extends Node2D
## Title screen, and the first scene the game opens.
## Press Enter, Space or the gamepad's A button to start a new game.

const GAME_SCENE := "res://src/main/game.tscn"

var _age: float = 0.0
var _starting: bool = false

@onready var _title: PixelText = $Title
@onready var _prompt: PixelText = $Prompt


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.09, 0.06, 0.14))
	_title.text = str(ProjectSettings.get_setting("application/config/name", "RPG Game"))
	print("RPG Game: title screen loaded OK")


func _process(delta: float) -> void:
	_age += delta
	_prompt.visible = fmod(_age, 1.0) < 0.7


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack"):
		start_game()


func start_game() -> void:
	if _starting:
		return
	_starting = true
	get_tree().change_scene_to_file(GAME_SCENE)
