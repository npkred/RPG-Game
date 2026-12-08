class_name PauseMenu
extends CanvasLayer
## The pause menu: RESUME, CHARACTER, ITEMS, MAP, QUESTS, CREATURES, FEATS, OPTIONS (the
## volumes, full screen, screen shake, blood and damage numbers: see
## src/ui/menus/options_menu.gd), CONTROLS and SAVE AND QUIT. The Game opens
## it when the pause button is pressed.
##
## Up/down or the mouse choose, Enter or a click picks, the pause button or
## Esc goes back to the game. Laid out on a 320 x 180 grid and drawn twice as
## big, like the HUD.

## The player chose to go on playing.
signal resumed
## The player chose SAVE AND QUIT.
signal quit_requested

const CONTROLS_MENU: PackedScene = preload("res://src/ui/menus/controls_menu.tscn")
const WORLD_MAP: PackedScene = preload("res://src/ui/menus/world_map.tscn")
const JOURNAL: PackedScene = preload("res://src/ui/menus/journal_menu.tscn")
const BESTIARY: PackedScene = preload("res://src/ui/menus/bestiary_menu.tscn")
const CHARACTER: PackedScene = preload("res://src/ui/menus/character_menu.tscn")
const OPTIONS: PackedScene = preload("res://src/ui/menus/options_menu.tscn")
const ITEMS: PackedScene = preload("res://src/ui/menus/items_menu.tscn")
const FEATS: PackedScene = preload("res://src/ui/menus/feats_menu.tscn")

var _controls_menu: ControlsMenu = null
var _map: WorldMap = null
var _journal: JournalMenu = null
var _bestiary: BestiaryMenu = null
var _character: CharacterMenu = null
var _options: OptionsMenu = null
var _items: ItemsMenu = null
var _feats: FeatsMenu = null

@onready var _choices: MenuList = $Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_choices.add_item(&"resume", "RESUME")
	_choices.add_item(&"character", "CHARACTER")
	_choices.add_item(&"items", "ITEMS")
	_choices.add_item(&"map", "MAP")
	_choices.add_item(&"quests", "QUESTS")
	_choices.add_item(&"creatures", "CREATURES")
	_choices.add_item(&"feats", "FEATS")
	_choices.add_item(&"options", "OPTIONS")
	_choices.add_item(&"controls", "CONTROLS")
	_choices.add_item(&"quit", "SAVE AND QUIT")
	_choices.chosen.connect(_on_chosen)


func _input(event: InputEvent) -> void:
	if _controls_menu != null or _map != null or _journal != null or _bestiary != null:
		return
	if _character != null or _options != null or _items != null or _feats != null:
		return
	# F11 / Alt+Enter still switch full screen (the Settings autoload).
	if event.is_action_pressed(&"toggle_fullscreen"):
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


## Opens the FEATS page (goals to earn, src/core/feats.gd) over the menu.
func open_feats() -> FeatsMenu:
	if _feats == null:
		_feats = FEATS.instantiate() as FeatsMenu
		_feats.closed.connect(_on_feats_closed)
		add_child(_feats)
	return _feats


## Opens the CHARACTER page (level, XP and stats) over the menu.
func open_character() -> CharacterMenu:
	if _character == null:
		_character = CHARACTER.instantiate() as CharacterMenu
		_character.closed.connect(_on_character_closed)
		add_child(_character)
	return _character


## Opens the ITEMS page (every item found, and what it does) over the menu.
func open_items() -> ItemsMenu:
	if _items == null:
		_items = ITEMS.instantiate() as ItemsMenu
		_items.closed.connect(_on_items_closed)
		add_child(_items)
	return _items


## Opens the OPTIONS page over the menu.
func open_options() -> OptionsMenu:
	if _options == null:
		_options = OPTIONS.instantiate() as OptionsMenu
		_options.closed.connect(_on_options_closed)
		add_child(_options)
	return _options


## The list of choices (for the tests).
func get_choices() -> MenuList:
	return _choices


func _on_chosen(id: StringName) -> void:
	match id:
		&"resume":
			resume()
		&"options":
			open_options()
		&"items":
			open_items()
		&"map":
			open_map()
		&"quests":
			open_journal()
		&"creatures":
			open_bestiary()
		&"feats":
			open_feats()
		&"character":
			open_character()
		&"controls":
			open_controls_menu()
		&"quit":
			quit_requested.emit()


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


func _on_options_closed() -> void:
	_options = null


func _on_items_closed() -> void:
	_items = null


func _on_feats_closed() -> void:
	_feats = null
