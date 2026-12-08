class_name PauseMenu
extends CanvasLayer
## The pause menu: RESUME, CHARACTER, MAP, QUESTS, CREATURES, the MUSIC and SOUNDS volumes,
## FULL SCREEN, SCREEN SHAKE, BLOOD, CONTROLS and SAVE AND QUIT. The Game opens
## it when the pause button is pressed.
##
## Up/down or the mouse choose, Enter or a click picks, left/right change a
## volume, the pause button or Esc goes back to the game. Laid out on a
## 320 x 180 grid and drawn twice as big, like the HUD.

## The player chose to go on playing.
signal resumed
## The player chose SAVE AND QUIT.
signal quit_requested

const CONTROLS_MENU: PackedScene = preload("res://src/ui/menus/controls_menu.tscn")
const WORLD_MAP: PackedScene = preload("res://src/ui/menus/world_map.tscn")
const JOURNAL: PackedScene = preload("res://src/ui/menus/journal_menu.tscn")
const BESTIARY: PackedScene = preload("res://src/ui/menus/bestiary_menu.tscn")
const CHARACTER: PackedScene = preload("res://src/ui/menus/character_menu.tscn")
## How much one press of left or right changes a volume.
const VOLUME_STEP := 0.1

var _controls_menu: ControlsMenu = null
var _map: WorldMap = null
var _journal: JournalMenu = null
var _bestiary: BestiaryMenu = null
var _character: CharacterMenu = null

@onready var _choices: MenuList = $Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_choices.add_item(&"resume", "RESUME")
	_choices.add_item(&"character", "CHARACTER")
	_choices.add_item(&"map", "MAP")
	_choices.add_item(&"quests", "QUESTS")
	_choices.add_item(&"creatures", "CREATURES")
	_choices.add_item(&"music", "MUSIC", "-")
	_choices.add_item(&"sounds", "SOUNDS", "-")
	_choices.add_item(&"fullscreen", "FULL SCREEN", "-")
	_choices.add_item(&"shake", "SCREEN SHAKE", "-")
	_choices.add_item(&"blood", "BLOOD", "-")
	_choices.add_item(&"controls", "CONTROLS")
	_choices.add_item(&"quit", "SAVE AND QUIT")
	_choices.chosen.connect(_on_chosen)
	_choices.adjusted.connect(_on_adjusted)
	_refresh_values()


func _input(event: InputEvent) -> void:
	if _controls_menu != null or _map != null or _journal != null or _bestiary != null:
		return
	if _character != null:
		return
	# F11 / Alt+Enter still switch full screen (the Settings autoload).
	if event.is_action_pressed(&"toggle_fullscreen"):
		_refresh_values.call_deferred()
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		resume()
	elif Controls.opens_menu(event):
		open_controls_menu()
	else:
		_choices.handle_input(event)


## Closes the menu and goes back to the game.
func resume() -> void:
	resumed.emit()
	queue_free()


## Opens the Controls menu on top of this one.
func open_controls_menu() -> ControlsMenu:
	if _controls_menu == null:
		_controls_menu = CONTROLS_MENU.instantiate() as ControlsMenu
		_controls_menu.closed.connect(_on_controls_menu_closed)
		add_child(_controls_menu)
	return _controls_menu


## Opens the map on top of this menu.
func open_map() -> WorldMap:
	if _map == null:
		_map = WORLD_MAP.instantiate() as WorldMap
		_map.closed.connect(_on_map_closed)
		_map.travel_chosen.connect(_on_map_travel_chosen)
		add_child(_map)
	return _map


## Opens the QUESTS page on top of this menu.
func open_journal() -> JournalMenu:
	if _journal == null:
		_journal = JOURNAL.instantiate() as JournalMenu
		_journal.closed.connect(_on_journal_closed)
		add_child(_journal)
	return _journal


## Opens the CREATURES page (the creature book) over the menu.
func open_bestiary() -> BestiaryMenu:
	if _bestiary == null:
		_bestiary = BESTIARY.instantiate() as BestiaryMenu
		_bestiary.closed.connect(_on_bestiary_closed)
		add_child(_bestiary)
	return _bestiary


## Opens the CHARACTER page (level, XP and stats) over the menu.
func open_character() -> CharacterMenu:
	if _character == null:
		_character = CHARACTER.instantiate() as CharacterMenu
		_character.closed.connect(_on_character_closed)
		add_child(_character)
	return _character


## The list of choices (for the tests).
func get_choices() -> MenuList:
	return _choices


func _on_chosen(id: StringName) -> void:
	match id:
		&"resume":
			resume()
		&"music":
			# Enter goes up one step, and from full back to silent.
			Sound.set_music_volume(_next_volume(Sound.music_volume, 1, true))
			_refresh_values()
		&"sounds":
			Sound.set_sound_volume(_next_volume(Sound.sound_volume, 1, true))
			Sound.play(&"coin", 0.0)
			_refresh_values()
		&"fullscreen":
			Settings.set_fullscreen(not Settings.fullscreen)
			_refresh_values()
		&"shake":
			Settings.set_screen_shake(not Settings.screen_shake)
			_refresh_values()
		&"blood":
			Settings.set_blood(not Settings.blood)
			_refresh_values()
		&"map":
			open_map()
		&"quests":
			open_journal()
		&"creatures":
			open_bestiary()
		&"character":
			open_character()
		&"controls":
			open_controls_menu()
		&"quit":
			quit_requested.emit()


func _on_adjusted(id: StringName, step: int) -> void:
	match id:
		&"music":
			Sound.set_music_volume(_next_volume(Sound.music_volume, step, false))
		&"sounds":
			Sound.set_sound_volume(_next_volume(Sound.sound_volume, step, false))
			Sound.play(&"coin", 0.0)
		&"fullscreen":
			Settings.set_fullscreen(not Settings.fullscreen)
		&"shake":
			Settings.set_screen_shake(not Settings.screen_shake)
		&"blood":
			Settings.set_blood(not Settings.blood)
	if id != &"sounds":
		Sound.play(&"menu_move", 0.0)
	_refresh_values()


# One step up or down. wrap: going up from full gives silent.
func _next_volume(volume: float, step: int, wrap: bool) -> float:
	var next := snappedf(volume + step * VOLUME_STEP, VOLUME_STEP)
	if wrap and next > 1.0 + VOLUME_STEP / 2.0:
		return 0.0
	return clampf(next, 0.0, 1.0)


func _refresh_values() -> void:
	_choices.set_value(&"music", _percent(Sound.music_volume))
	_choices.set_value(&"sounds", _percent(Sound.sound_volume))
	_choices.set_value(&"fullscreen", "ON" if Settings.fullscreen else "OFF")
	_choices.set_value(&"shake", "ON" if Settings.screen_shake else "OFF")
	_choices.set_value(&"blood", "ON" if Settings.blood else "OFF")


func _percent(volume: float) -> String:
	return "%d%%" % roundi(volume * 100.0)


func _on_controls_menu_closed() -> void:
	_controls_menu = null


func _on_map_closed() -> void:
	_map = null


# Travel by waystone: back to the game, which fades to the room.
func _on_map_travel_chosen(room_path: String) -> void:
	_map = null
	resume()
	RoomManager.go_to(room_path, Waystone.ENTRY)


func _on_journal_closed() -> void:
	_journal = null


func _on_bestiary_closed() -> void:
	_bestiary = null


func _on_character_closed() -> void:
	_character = null
