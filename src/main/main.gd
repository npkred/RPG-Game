extends Node2D
## Title screen, and the first scene the game opens.
## Press Enter, Space, a click or the gamepad's A button to start a new game,
## or C for the Controls menu.

const GAME_SCENE := "res://src/main/game.tscn"
const CONTROLS_MENU: PackedScene = preload("res://src/ui/menus/controls_menu.tscn")

## The music of the title screen.
@export var music: AudioStream = null

var _age: float = 0.0
var _starting: bool = false
var _menu: ControlsMenu = null

@onready var _title: PixelText = $Title
@onready var _prompt: PixelText = $Prompt
@onready var _controls: PixelText = $Controls


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.09, 0.06, 0.14))
	_title.text = str(ProjectSettings.get_setting("application/config/name", "RPG Game"))
	show_controls()
	Sound.play_music(music)
	print("RPG Game: title screen loaded OK")


func _process(delta: float) -> void:
	_age += delta
	_prompt.visible = fmod(_age, 1.0) < 0.7


func _unhandled_input(event: InputEvent) -> void:
	if _menu != null:
		return
	if Controls.opens_menu(event):
		open_controls_menu()
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack"):
		start_game()


## Writes the player's buttons at the bottom of the screen.
func show_controls() -> void:
	var lines := PackedStringArray(
		[
			"MOVE: %s  JUMP: %s  DASH: %s",
			"SWORD: %s  BOW: %s",
			"PAUSE: %s   C: CONTROLS   F11: FULL SCREEN",
		]
	)
	_controls.text = (
		"\n".join(lines)
		% [
			Controls.describe_move(),
			Controls.describe(&"jump", 2, "/"),
			Controls.describe(&"dash", 2, "/"),
			Controls.describe(&"attack", 2, "/"),
			Controls.describe(&"shoot", 2, "/"),
			Controls.describe(&"pause", 2, "/"),
		]
	)


func open_controls_menu() -> ControlsMenu:
	if _menu == null:
		Sound.play(&"menu_select", 0.0)
		_menu = CONTROLS_MENU.instantiate() as ControlsMenu
		_menu.closed.connect(_on_controls_menu_closed)
		add_child(_menu)
	return _menu


func start_game() -> void:
	if _starting:
		return
	_starting = true
	Sound.play(&"menu_select", 0.0)
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_controls_menu_closed() -> void:
	_menu = null
	show_controls()
