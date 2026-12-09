class_name PauseMenu
extends CanvasLayer
## The pause menu: RESUME, CHARACTER, ITEMS (both open the HERO screen,
## src/ui/menus/hero_screen.gd, on that page), MAP, QUESTS, CREATURES, FEATS, OPTIONS (the
## volumes, full screen, screen shake, blood and damage numbers: see
## src/ui/menus/options_menu.gd), CONTROLS and SAVE AND QUIT. The Game opens
## it when the pause button is pressed.
##
## Each line has a picture, and the line at the bottom tells what the chosen
## line does. Up/down or the mouse choose, Enter or a click picks, the pause
## button or Esc goes back to the game. Laid out on a 320 x 180 grid and drawn twice as
## big, like the HUD.

## The player chose to go on playing.
signal resumed
## The player chose SAVE AND QUIT.
signal quit_requested

const CONTROLS_MENU: PackedScene = preload("res://src/ui/menus/controls_menu.tscn")
const WORLD_MAP: PackedScene = preload("res://src/ui/menus/world_map.tscn")
const JOURNAL: PackedScene = preload("res://src/ui/menus/journal_menu.tscn")
const BESTIARY: PackedScene = preload("res://src/ui/menus/bestiary_menu.tscn")
const HERO_SCREEN: PackedScene = preload("res://src/ui/menus/hero_screen.tscn")
const OPTIONS: PackedScene = preload("res://src/ui/menus/options_menu.tscn")
const FEATS: PackedScene = preload("res://src/ui/menus/feats_menu.tscn")

## The lines of the menu: id, words, picture (in ICON_FOLDER) and what the
## line does, shown at the bottom while it is chosen ({bag} names the bag
## button).
const LINES: Array[Array] = [
	[&"resume", "RESUME", "icon_menu_resume", "BACK TO THE ADVENTURE."],
	[&"character", "CHARACTER", "icon_tab_hero", "YOUR LEVEL AND STATS. {bag} OPENS IT TOO."],
	[&"items", "ITEMS", "icon_tab_items", "YOUR ITEMS, UPGRADES AND FISH. {bag} OPENS IT TOO."],
	[&"map", "MAP", "icon_menu_map", "THE KINGDOM, AND TRAVEL BY WAYSTONE."],
	[&"quests", "QUESTS", "icon_menu_quests", "WHAT EACH QUEST ASKS OF YOU NEXT."],
	[&"creatures", "CREATURES", "icon_menu_creatures", "THE CREATURES YOU HAVE MET."],
	[&"feats", "FEATS", "icon_menu_feats", "GOALS TO EARN ON YOUR ADVENTURE."],
	[&"options", "OPTIONS", "icon_menu_options", "SOUND, SCREEN, TEXT SPEED AND MORE."],
	[&"controls", "CONTROLS", "icon_menu_controls", "SEE AND CHANGE YOUR KEYS (OR PRESS C)."],
	[&"quit", "SAVE AND QUIT", "icon_menu_quit", "SAVE, THEN BACK TO THE TITLE SCREEN."],
]
const ICON_FOLDER := "res://assets/ui/icons/"

var _controls_menu: ControlsMenu = null
var _map: WorldMap = null
var _journal: JournalMenu = null
var _bestiary: BestiaryMenu = null
var _hero_screen: HeroScreen = null
var _options: OptionsMenu = null
var _feats: FeatsMenu = null

@onready var _choices: MenuList = $Menu
@onready var _about: PixelText = $About


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for line: Array in LINES:
		var id := StringName(str(line[0]))
		_choices.add_item(id, str(line[1]))
		_choices.set_icon(id, load(ICON_FOLDER + str(line[2]) + ".png") as Texture2D)
	_choices.chosen.connect(_on_chosen)
	_choices.highlighted.connect(_on_highlighted)
	_on_highlighted(_choices.selected_id())


func _input(event: InputEvent) -> void:
	if _controls_menu != null or _map != null or _journal != null or _bestiary != null:
		return
	if _hero_screen != null or _options != null or _feats != null:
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


## Opens the HERO screen on its HERO page (level, XP and stats) over the
## menu.
func open_character() -> HeroScreen:
	return open_hero_screen(HeroScreen.Tab.HERO)


## Opens the HERO screen on its ITEMS page (every item, and what it does)
## over the menu.
func open_items() -> HeroScreen:
	return open_hero_screen(HeroScreen.Tab.ITEMS)


## Opens the HERO screen on a page (a HeroScreen.Tab) over the menu.
func open_hero_screen(tab: int) -> HeroScreen:
	if _hero_screen == null:
		HeroScreen.last_tab = tab
		_hero_screen = HERO_SCREEN.instantiate() as HeroScreen
		_hero_screen.closed.connect(_on_hero_screen_closed)
		add_child(_hero_screen)
	else:
		_hero_screen.show_tab(tab)
	return _hero_screen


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


# The line at the bottom tells what the chosen line does.
func _on_highlighted(id: StringName) -> void:
	for line: Array in LINES:
		if line[0] == id:
			_about.text = str(line[3]).replace("{bag}", Controls.describe(&"bag", 1))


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


func _on_hero_screen_closed() -> void:
	_hero_screen = null


func _on_options_closed() -> void:
	_options = null


func _on_feats_closed() -> void:
	_feats = null
