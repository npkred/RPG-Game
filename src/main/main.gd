extends Node2D
## Title screen, and the first scene the game opens.
##
## A menu: CONTINUE (only when there is a saved adventure), NEW GAME, OPTIONS
## (the volumes and other settings, src/ui/menus/options_menu.tscn), CONTROLS
## and QUIT, each with a picture; the line under the menu tells what the
## chosen one does. Arrow keys, W/S or the mouse choose; Enter, Space, a click
## or the gamepad's A button pick. C opens the Controls menu too.
##
## There are three save slots (src/core/save_slots.gd). CONTINUE lists the
## slots that hold an adventure, with the newest one chosen; NEW GAME lists all
## three. A slot that holds an adventure asks to be picked twice for a new
## game, as that adventure is then started over. Once an adventure has been
## won, a slot picked for a new game then asks NORMAL or HERO MODE (see
## src/core/hero_mode.gd). BACK, Esc or the pause button go back. A new game
## opens with the story (src/ui/menus/story_intro.tscn).

## Sent with the new Game the moment it takes the title's place (the tests).
signal game_launched(game: Game)

const GAME_SCENE := "res://src/main/game.tscn"
const CONTROLS_MENU: PackedScene = preload("res://src/ui/menus/controls_menu.tscn")
const OPTIONS_MENU: PackedScene = preload("res://src/ui/menus/options_menu.tscn")
const STORY_INTRO: PackedScene = preload("res://src/ui/menus/story_intro.tscn")
## Width of the bar behind the chosen slot, in pixels (the lines are long).
const SLOT_BAR_WIDTH := 204.0
const CONTINUE_PROMPT := "WHICH ADVENTURE GOES ON?"
const NEW_GAME_PROMPT := "PICK A SLOT FOR THE NEW ADVENTURE."
const MODE_PROMPT := "HERO MODE: FOES ARE TOUGHER AND HIT TWICE AS HARD."
## The lines of the main menu: id, words, picture (in ICON_FOLDER) and what
## the line does, shown under the menu while it is chosen.
const MAIN_LINES: Array[Array] = [
	[&"continue", "CONTINUE", "icon_menu_resume", "GO ON WITH A SAVED ADVENTURE."],
	[&"new_game", "NEW GAME", "icon_star", "START A NEW ADVENTURE."],
	[&"options", "OPTIONS", "icon_menu_options", "SOUND, SCREEN, FLASHING AND MORE."],
	[&"controls", "CONTROLS", "icon_menu_controls", "SEE AND CHANGE YOUR KEYS (OR PRESS C)."],
	[&"quit", "QUIT", "icon_menu_quit", "CLOSE THE GAME."],
]
const ICON_FOLDER := "res://assets/ui/icons/"

## The music of the title screen.
@export var music: AudioStream = null
## Off (the tests): the title still leaves the tree when the game starts, as a
## scene change takes it out, but the Game is only handed to game_launched.
@export var change_scenes: bool = true

var _starting: bool = false
var _menu: ControlsMenu = null
var _options: OptionsMenu = null
var _intro: StoryIntro = null
# &"continue" or &"new_game" while the slots are shown, &"mode" while NORMAL
# and HERO MODE are offered, &"" on the main menu.
var _slots_for: StringName = &""
# The slot that was picked once for a new game, and asks to be picked again.
var _erase_asked: int = 0
# The slot the new adventure goes into while NORMAL and HERO MODE are offered.
var _mode_slot: int = 0
var _main_bar_width: float = 90.0

@onready var _title: PixelText = $Title
@onready var _choices: MenuList = $Menu
@onready var _status: PixelText = $Status
@onready var _controls: PixelText = $Controls
@onready var _slot_panel: ColorRect = $SlotPanel


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.09, 0.06, 0.14))
	_title.text = str(ProjectSettings.get_setting("application/config/name", "Starfall Kingdom"))
	_main_bar_width = _choices.bar_width
	_choices.chosen.connect(choose)
	_choices.highlighted.connect(_on_highlighted)
	_show_main()
	show_controls()
	Sound.play_music(music)
	print("Starfall Kingdom: title screen loaded OK")


func _unhandled_input(event: InputEvent) -> void:
	if _menu != null or _options != null or _starting:
		return
	# Asked for first: a slot picked to continue swaps the title for the game
	# at once, and a title out of the tree has no viewport any more.
	var viewport := get_viewport()
	var back := event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")
	if _slots_for != &"" and back:
		viewport.set_input_as_handled()
		_go_back()
	elif Controls.opens_menu(event):
		open_controls_menu()
	elif _choices.handle_input(event):
		viewport.set_input_as_handled()
		if _erase_asked > 0 and _choices.selected_id() != _slot_id(_erase_asked):
			_erase_asked = 0
			_status.text = NEW_GAME_PROMPT


## Does what a menu line says: &"continue", &"new_game", &"options",
## &"controls", &"quit", &"back", &"normal", &"hero" (Hero Mode), or a slot:
## &"slot_1" to &"slot_3".
func choose(id: StringName) -> void:
	match id:
		&"continue", &"new_game":
			_show_slots(id)
		&"options":
			open_options()
		&"controls":
			open_controls_menu()
		&"quit":
			get_tree().quit()
		&"back":
			_go_back()
		&"normal", &"hero":
			_start_new(_mode_slot, id == &"hero")
		_:
			var slot := _slot_of(id)
			if slot > 0:
				_pick_slot(slot)


## Writes the player's buttons at the bottom of the screen.
func show_controls() -> void:
	var lines := PackedStringArray(
		[
			"MOVE: %s  JUMP: %s  DASH: %s",
			"SWORD: %s  BOW: %s  BOMB: %s  BAG: %s",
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
			Controls.describe(&"bag", 1),
			Controls.describe(&"pause", 2, "/"),
		]
	)


func open_controls_menu() -> ControlsMenu:
	if _menu == null:
		_menu = CONTROLS_MENU.instantiate() as ControlsMenu
		_menu.closed.connect(_on_controls_menu_closed)
		add_child(_menu)
	return _menu


## Opens the OPTIONS page over the title.
func open_options() -> OptionsMenu:
	if _options == null:
		_options = OPTIONS_MENU.instantiate() as OptionsMenu
		_options.closed.connect(_on_options_closed)
		add_child(_options)
	return _options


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


# The main menu, with select_id chosen (the first line when it is not there).
func _show_main(select_id: StringName = &"") -> void:
	_slots_for = &""
	_erase_asked = 0
	_slot_panel.visible = false
	_choices.clear()
	_choices.bar_width = _main_bar_width
	for line: Array in MAIN_LINES:
		var id: StringName = line[0]
		# CONTINUE needs a saved adventure; a game in a web page cannot close
		# its own tab.
		if id == &"continue" and not SaveSlots.any_used():
			continue
		if id == &"quit" and OS.has_feature("web"):
			continue
		_choices.add_item(id, str(line[1]))
		_choices.set_icon(id, load(ICON_FOLDER + str(line[2]) + ".png") as Texture2D)
	_choices.select(select_id)
	_on_highlighted(_choices.selected_id())


# On the main menu, the line under it tells what the chosen line does.
func _on_highlighted(id: StringName) -> void:
	if _slots_for != &"":
		return
	_status.text = ""
	for line: Array in MAIN_LINES:
		if line[0] == id:
			_status.text = str(line[3])


# The slots: for &"continue" the ones that hold an adventure, the newest
# chosen; for &"new_game" all of them, the first empty one chosen.
func _show_slots(for_id: StringName) -> void:
	_slots_for = for_id
	_erase_asked = 0
	_slot_panel.visible = true
	_choices.clear()
	_choices.bar_width = SLOT_BAR_WIDTH
	var first_empty := 0
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var used := SaveSlots.is_used(slot)
		if used or for_id == &"new_game":
			_choices.add_item(_slot_id(slot), SaveSlots.describe(slot))
		if not used and first_empty == 0:
			first_empty = slot
	_choices.add_item(&"back", "BACK")
	if for_id == &"continue":
		_choices.select(_slot_id(SaveSlots.latest()))
		_status.text = CONTINUE_PROMPT
	else:
		_choices.select(_slot_id(maxi(first_empty, 1)))
		_status.text = NEW_GAME_PROMPT


func _pick_slot(slot: int) -> void:
	_choices.select(_slot_id(slot))
	if _slots_for == &"continue":
		SaveSlots.use(slot)
		start_game(true)
	elif SaveSlots.is_used(slot) and _erase_asked != slot:
		_erase_asked = slot
		_status.text = "SLOT %d STARTS OVER. PICK IT AGAIN." % slot
	elif HeroMode.is_unlocked():
		_show_modes(slot)
	else:
		_start_new(slot, false)


# NORMAL or HERO MODE for a new adventure in slot.
func _show_modes(slot: int) -> void:
	_slots_for = &"mode"
	_mode_slot = slot
	_erase_asked = 0
	_choices.clear()
	_choices.bar_width = _main_bar_width
	_choices.add_item(&"normal", "NORMAL")
	_choices.add_item(&"hero", "HERO MODE")
	_choices.add_item(&"back", "BACK")
	_status.text = MODE_PROMPT


# Back one step: from NORMAL / HERO MODE to the slots, from the slots to the
# main menu.
func _go_back() -> void:
	if _slots_for == &"mode":
		_show_slots(&"new_game")
		_choices.select(_slot_id(_mode_slot))
	else:
		_show_main(_slots_for)


func _start_new(slot: int, hero: bool) -> void:
	HeroMode.chosen = hero
	SaveSlots.use(slot)
	start_game(false)


func _slot_id(slot: int) -> StringName:
	return StringName("slot_%d" % slot)


# The slot a line id names (&"slot_2" is 2), or 0 for any other line.
func _slot_of(id: StringName) -> int:
	var text := String(id)
	if not text.begins_with("slot_"):
		return 0
	var slot := text.trim_prefix("slot_").to_int()
	return slot if slot >= 1 and slot <= SaveSlots.COUNT else 0


func _launch(continue_saved: bool) -> void:
	_intro = null
	var game := (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.start_new_game = not continue_saved
	if change_scenes:
		get_tree().change_scene_to_node(game)
	else:
		get_parent().remove_child(self)
	game_launched.emit(game)


func _on_controls_menu_closed() -> void:
	_menu = null
	show_controls()


func _on_options_closed() -> void:
	_options = null
