extends Node2D
## Title screen, and the first scene the game opens.
##
## A menu: CONTINUE (only when there is a saved adventure), NEW GAME, CONTROLS
## and QUIT. Arrow keys, W/S or the mouse choose; Enter, Space, a click or the
## gamepad's A button pick. C opens the Controls menu too. NEW GAME over a
## saved adventure asks to be picked twice, as it starts from the beginning.
## A new game opens with the story (src/ui/menus/story_intro.tscn) first.

const GAME_SCENE := "res://src/main/game.tscn"
const CONTROLS_MENU: PackedScene = preload("res://src/ui/menus/controls_menu.tscn")
const STORY_INTRO: PackedScene = preload("res://src/ui/menus/story_intro.tscn")

## The music of the title screen.
@export var music: AudioStream = null

var _starting: bool = false
var _menu: ControlsMenu = null
var _new_game_asked: bool = false
var _intro: StoryIntro = null

@onready var _title: PixelText = $Title
@onready var _choices: MenuList = $Menu
@onready var _status: PixelText = $Status
@onready var _controls: PixelText = $Controls


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.09, 0.06, 0.14))
	_title.text = str(ProjectSettings.get_setting("application/config/name", "RPG Game"))
	if GameState.has_save():
		_choices.add_item(&"continue", "CONTINUE")
	_choices.add_item(&"new_game", "NEW GAME")
	_choices.add_item(&"controls", "CONTROLS")
	# A game in a web page cannot close its own tab.
	if not OS.has_feature("web"):
		_choices.add_item(&"quit", "QUIT")
	_choices.chosen.connect(choose)
	_status.text = ""
	show_controls()
	Sound.play_music(music)
	print("RPG Game: title screen loaded OK")


func _unhandled_input(event: InputEvent) -> void:
	if _menu != null or _starting:
		return
	if Controls.opens_menu(event):
		open_controls_menu()
	elif _choices.handle_input(event):
		get_viewport().set_input_as_handled()
		if _new_game_asked and _choices.selected_id() != &"new_game":
			_new_game_asked = false
			_status.text = ""


## Does what a menu line says: &"continue", &"new_game", &"controls", &"quit".
func choose(id: StringName) -> void:
	match id:
		&"continue":
			start_game(true)
		&"new_game":
			if GameState.has_save() and not _new_game_asked:
				_new_game_asked = true
				_status.text = "THIS STARTS OVER. PICK NEW GAME AGAIN TO BEGIN."
			else:
				start_game(false)
		&"controls":
			open_controls_menu()
		&"quit":
			get_tree().quit()


## Writes the player's buttons at the bottom of the screen.
func show_controls() -> void:
	var lines := PackedStringArray(
		[
			"MOVE: %s  JUMP: %s  DASH: %s",
			"SWORD: %s  BOW: %s  BOMB: %s",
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
			Controls.describe(&"bomb", 2, "/"),
			Controls.describe(&"pause", 2, "/"),
		]
	)


func open_controls_menu() -> ControlsMenu:
	if _menu == null:
		_menu = CONTROLS_MENU.instantiate() as ControlsMenu
		_menu.closed.connect(_on_controls_menu_closed)
		add_child(_menu)
	return _menu


## The title's menu (for the tests).
func get_choices() -> MenuList:
	return _choices


## The opening story while it is shown, else null (for the tests).
func get_intro() -> StoryIntro:
	return _intro


## Starts the adventure: the saved one (continue_saved on), or a new one,
## which tells the story first.
func start_game(continue_saved: bool) -> void:
	if _starting:
		return
	if continue_saved and not GameState.load_game():
		_status.text = "THE SAVED GAME COULD NOT BE READ."
		return
	_starting = true
	if continue_saved:
		_launch(true)
		return
	_intro = STORY_INTRO.instantiate() as StoryIntro
	_intro.finished.connect(_launch.bind(false))
	add_child(_intro)


func _launch(continue_saved: bool) -> void:
	_intro = null
	var game := (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.start_new_game = not continue_saved
	get_tree().change_scene_to_node(game)


func _on_controls_menu_closed() -> void:
	_menu = null
	show_controls()
