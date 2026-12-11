class_name Game
extends Node
## Runs one adventure: loads rooms, places the hero, pauses (src/ui/menus/
## pause_menu.tscn), saves, and handles game over and victory. The rooms
## themselves live in src/world/.
##
## The adventure is saved by itself (GameState.save_game()) each time a room
## is entered and whenever the hero finds something.
##
## When the final boss falls, the escape from the falling ship begins
## (src/main/ship_escape.gd); reaching the portal home then opens the ending.

## A room finished loading and the hero is in it.
signal room_loaded(room: Room)
## The hero escaped the falling ship: the ending (then the victory screen)
## is next.
signal victory_reached

const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const DOG_SCENE: PackedScene = preload("res://src/entities/npcs/dog.tscn")
const PAUSE_MENU: PackedScene = preload("res://src/ui/menus/pause_menu.tscn")
const HERO_SCREEN: PackedScene = preload("res://src/ui/menus/hero_screen.tscn")
const DIALOGUE_BOX: PackedScene = preload("res://src/ui/dialogue/dialogue_box.tscn")
## A hero lower than this on the screen (pixels) gets the dialogue box at the
## top, so it does not hide him.
const DIALOGUE_TOP_FROM_Y := 236.0
## The ending pages, shown after the final boss. They open the victory
## screen (src/ui/menus/victory_screen.tscn) when they end.
const ENDING_SCENE := "res://src/ui/menus/story_ending.tscn"
const TITLE_SCENE := "res://src/main/main.tscn"
const VICTORY_MUSIC: AudioStream = preload("res://assets/audio/music/victory_fanfare.ogg")
## Seconds the screen takes to go dark (and bright again) between rooms.
const FADE_TIME := 0.15
## Seconds GAME OVER stays on screen before the hero tries again.
const GAME_OVER_TIME := 2.0
## Seconds between escaping the falling ship and the ending.
const VICTORY_DELAY := 3.0
## The boss whose defeat ends the adventure. Other bosses only open the way
## on (the Horned Brute opens the portal to the mothership) or leave a
## heart container (the Burrower Queen).
const FINAL_BOSS := &"overmind"
const LEVEL_UP_COLOR := Color(1.0, 0.85, 0.3)
## Seconds between two looks at the feats (src/core/feats.gd).
const FEAT_CHECK_TIME := 0.5
## What the screen says when one of the other bosses falls, by boss id.
const BOSS_MESSAGES: Dictionary[StringName, String] = {
	&"horned_brute":
	(
		"THE BRUTE FALLS... AND A PORTAL\nTEARS OPEN! WHATEVER SENT THE\n"
		+ "INVADERS WAITS ON THE OTHER SIDE."
	),
	&"burrower_queen": "THE BURROWER QUEEN FALLS!\nHER SEAL ON THE OLD MINE\nCRUMBLES AWAY.",
	&"crypt_warden":
	(
		"THE PARASITE SHRIVELS AWAY, AND\nTHE CRYPT SEAL BREAKS. THE KNIGHT\n"
		+ "INSIDE THE ARMOUR IS WAKING UP!"
	),
}

## Off: keep hearts, items and the current room from GameState and
## RoomManager instead of starting a new game (CONTINUE, and the tests).
@export var start_new_game: bool = true
## Off: stay in this scene after the final boss and after SAVE AND QUIT,
## instead of opening the victory screen or the title screen (the tests).
@export var change_scenes: bool = true
## Off: never write the save file (the screenshot maker).
@export var autosave: bool = true
## Seconds the hero cannot be hurt after arriving in a room or continuing a
## saved game, so a foe near the way in cannot strike first (0: never; the
## tests and the screenshot maker).
@export var arrival_grace: float = 1.0

## The room the hero is in, and the hero.
var room: Room = null
var player: Player = null
var _changing_room: bool = false
var _game_over_running: bool = false
var _victory_running: bool = false
var _escape: ShipEscape = null
var _pause_menu: PauseMenu = null
var _hero_screen: HeroScreen = null
var _dialogue: DialogueBox = null
var _feat_check: float = 0.0

@onready var _world: Node2D = $World
@onready var _hud: Hud = $Hud


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


func _ready() -> void:
	# The weather is not saved: every adventure starts under a dry sky.
	Weather.stop_rain()
	RoomManager.room_change_requested.connect(_on_room_change_requested)
	GameState.player_died.connect(_on_player_died)
	GameState.boss_defeated.connect(_on_boss_defeated)
	GameState.potion_used.connect(_on_potion_used)
	GameState.dialogue_requested.connect(_on_dialogue_requested)
	if start_new_game:
		GameState.new_game()
		RoomManager.new_game()
		HeroMode.start_game()
	# Connected after new_game(): starting over is not something to save.
	GameState.item_obtained.connect(_on_progress.unbind(1))
	GameState.counters_changed.connect(_on_progress)
	HeroStats.leveled_up.connect(_on_leveled_up)
	HeroStats.stats_changed.connect(_on_progress)
	load_room(RoomManager.current_room_path, RoomManager.current_entry)


func _process(delta: float) -> void:
	# The clock for the time played stops in the pause menu and after the end.
	if _pause_menu == null and not _victory_running:
		GameState.play_time += delta
	# Showers come and go while the world runs (src/core/weather.gd).
	if not get_tree().paused:
		Weather.pass_time(delta)
		_check_feats(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not get_tree().paused and not is_busy():
		toggle_pause()
	elif event.is_action_pressed(&"bag") and not get_tree().paused and not is_busy():
		open_hero_screen()


## Opens the HERO screen (the hero, the items, the upgrades and the fish;
## src/ui/menus/hero_screen.gd) on the page shown last, and stops the world.
func open_hero_screen() -> HeroScreen:
	if _hero_screen != null:
		return _hero_screen
	get_tree().paused = true
	Sound.play(&"pause", 0.0)
	_hero_screen = HERO_SCREEN.instantiate() as HeroScreen
	_hero_screen.closed.connect(_on_hero_screen_closed)
	add_child(_hero_screen)
	return _hero_screen


## The HERO screen opened with the bag button while it is open, or null.
func get_hero_screen() -> HeroScreen:
	return _hero_screen


## Opens the pause menu and stops the world, or closes it and goes on.
func toggle_pause() -> void:
	var tree := get_tree()
	tree.paused = not tree.paused
	Sound.play(&"pause", 0.0)
	if tree.paused:
		_pause_menu = PAUSE_MENU.instantiate() as PauseMenu
		_pause_menu.resumed.connect(_on_pause_menu_resumed)
		_pause_menu.quit_requested.connect(save_and_quit)
		add_child(_pause_menu)
	else:
		if _pause_menu != null:
			_pause_menu.queue_free()
			_pause_menu = null
		_hud.refresh_key_labels()


## The pause menu while the game is paused, or null.
func get_pause_menu() -> PauseMenu:
	return _pause_menu


## The dialogue box while someone is talking, or null.
func get_dialogue_box() -> DialogueBox:
	return _dialogue


## Saves, then goes back to the title screen.
func save_and_quit() -> void:
	_save()
	if _pause_menu != null:
		_pause_menu.queue_free()
		_pause_menu = null
	get_tree().paused = false
	if change_scenes:
		get_tree().change_scene_to_file(TITLE_SCENE)


## Replaces the current room at once. Most code should call
## RoomManager.go_to() instead, which fades the screen first.
func load_room(room_path: String, entry_name: StringName) -> void:
	var packed := load(room_path) as PackedScene
	if packed == null:
		push_error("Game: cannot load the room " + room_path)
		return
	var new_room := packed.instantiate() as Room
	if new_room == null:
		push_error("Game: the top node of %s does not use src/world/room.gd" % room_path)
		return
	if room != null:
		_world.remove_child(room)
		room.queue_free()
	room = new_room
	_world.add_child(room)
	# A sign's message belongs to its room: it does not follow the hero.
	_hud.hide_message()
	RoomManager.current_room_path = room_path
	RoomManager.current_entry = entry_name
	player = PLAYER_SCENE.instantiate() as Player
	player.side_view = room.side_view
	player.position = room.get_entry_position(entry_name)
	room.add_actor(player)
	# The hero's dog comes along into top-down rooms.
	if Dog.comes_along(room):
		var dog := DOG_SCENE.instantiate() as Dog
		dog.position = player.position
		room.add_actor(dog)
	if arrival_grace > 0.0:
		player.protect(arrival_grace)
	player.set_camera_limits(room.get_bounds())
	_hud.show_room_name(room.display_name)
	# Remembered for the map in the pause menu.
	GameState.set_flag(WorldMap.visited_flag(room_path))
	if room.music != null:
		# Outdoors at night, the night tune instead (src/effects/night.gd).
		Sound.play_music(Night.music_for(room))
	if ShipEscape.is_due() and ShipEscape.SHIP_ROOMS.has(room_path):
		_start_escape()
	_save()
	room_loaded.emit(room)


## Twice a second, earns the feats whose goals are met (data/world/feats.json)
## and shows a banner for each one.
func _check_feats(delta: float) -> void:
	_feat_check -= delta
	if _feat_check > 0.0 or _victory_running or not Feats.enabled:
		return
	_feat_check = FEAT_CHECK_TIME
	for feat: Dictionary in Feats.check():
		_hud.show_feat(str(feat.get("name", "")))


func get_hud() -> Hud:
	return _hud


## True while a room change, game over or victory is still playing out.
func is_busy() -> bool:
	return _changing_room or _game_over_running or _victory_running


## The escape from the falling ship while it is on, or null.
func get_escape() -> ShipEscape:
	return _escape


func _save() -> void:
	# Never in the middle of a game over: the hearts are empty then.
	if autosave and GameState.health > 0:
		GameState.save_game()


func _on_progress() -> void:
	if room != null and not _changing_room:
		_save()


func _on_dialogue_requested(speaker: String, lines: PackedStringArray, portrait: Texture2D) -> void:
	if _dialogue != null or lines.is_empty() or is_busy() or get_tree().paused:
		return
	_hud.hide_message()
	get_tree().paused = true
	_dialogue = DIALOGUE_BOX.instantiate() as DialogueBox
	_dialogue.finished.connect(_on_dialogue_finished)
	add_child(_dialogue)
	var hero_y := 0.0
	if player != null:
		hero_y = player.get_global_transform_with_canvas().origin.y
	_dialogue.open(speaker, lines, hero_y > DIALOGUE_TOP_FROM_Y, portrait)


func _on_dialogue_finished() -> void:
	_dialogue = null
	# A moment later, so the button that closed the box does not also swing
	# the sword (or start the talk again).
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree() and _dialogue == null and _pause_menu == null:
		get_tree().paused = false


func _on_hero_screen_closed() -> void:
	_hero_screen = null
	# A moment later, so the button that closed it does nothing else.
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree() and _hero_screen == null and _pause_menu == null and _dialogue == null:
		get_tree().paused = false


func _on_pause_menu_resumed() -> void:
	_pause_menu = null
	if get_tree().paused:
		toggle_pause()


func _on_room_change_requested(room_path: String, entry_name: StringName) -> void:
	if _changing_room or _victory_running:
		return
	if _escape != null and not ShipEscape.SHIP_ROOMS.has(room_path):
		_escaped()
		return
	_changing_room = true
	# Deferred: exits ask for a room change in the middle of a physics step,
	# when collision objects must not be removed.
	_change_room.call_deferred(room_path, entry_name)


func _change_room(room_path: String, entry_name: StringName) -> void:
	if player != null:
		player.input_enabled = false
	await _hud.fade(1.0, FADE_TIME).finished
	load_room(room_path, entry_name)
	await _hud.fade(0.0, FADE_TIME).finished
	_changing_room = false


func _on_player_died() -> void:
	_game_over("GAME OVER", RoomManager.current_room_path, RoomManager.current_entry)


# The hero falls (or the falling ship takes them): text on the screen, then
# they try again in room_path at entry_name with full hearts.
func _game_over(text: String, room_path: String, entry_name: StringName) -> void:
	_game_over_running = true
	if player != null:
		player.die()
	Sound.stop_music(0.3)
	Sound.play(&"game_over", 0.0)
	_hud.show_big_text(text)
	await get_tree().create_timer(GAME_OVER_TIME).timeout
	_hud.hide_big_text()
	GameState.restore_full_health()
	if _escape != null:
		_escape.restart()
	_changing_room = true
	await _change_room(room_path, entry_name)
	_game_over_running = false


func _on_boss_defeated(boss_id: StringName) -> void:
	if boss_id != FINAL_BOSS:
		Sound.play(&"boss_roar", 0.0)
		Sound.play(&"item_get", 0.0)
		_hud.show_message(BOSS_MESSAGES.get(boss_id, "THE BOSS FALLS!"))
		_save()
		return
	Sound.play(&"boss_roar", 0.0)
	_save()
	_start_escape()
	_hud.show_message(ShipEscape.START_MESSAGE)


# The escape from the falling ship starts (or goes on in a new room of it).
func _start_escape() -> void:
	if _escape == null:
		_escape = ShipEscape.new()
		_escape.time_up.connect(_on_escape_time_up)
		add_child(_escape)
	_escape.enter_room(room)


func _on_escape_time_up() -> void:
	if not is_busy():
		_game_over(ShipEscape.TIME_UP_TEXT, ShipEscape.RETRY_ROOM, ShipEscape.RETRY_ENTRY)


# Through the portal home from the falling ship: the adventure is won.
func _escaped() -> void:
	_victory_running = true
	_escape.queue_free()
	_escape = null
	GameState.set_flag(ShipEscape.ESCAPED_FLAG)
	if player != null:
		player.input_enabled = false
	_hud.show_big_text(ShipEscape.ESCAPED_TEXT)
	Sound.play_music(VICTORY_MUSIC, false)
	# CONTINUE after the end goes on at home: the ship is gone.
	RoomManager.current_room_path = ShipEscape.HOME_ROOM
	RoomManager.current_entry = ShipEscape.HOME_ENTRY
	_save()
	await get_tree().create_timer(VICTORY_DELAY).timeout
	await _hud.fade(1.0, 0.5).finished
	_victory_running = false
	victory_reached.emit()
	if change_scenes:
		get_tree().change_scene_to_file(ENDING_SCENE)


# A new level: a burst of light round the hero, a big word over them, a
# jingle and a hint where to spend the point. Saved at once.
func _on_leveled_up(new_level: int) -> void:
	Sound.play(&"level_up", 0.0)
	if player != null:
		LevelUpBurst.spawn(player)
		var spot := player.global_position + Vector2(0, -96)
		FloatText.spawn(player, spot, "LEVEL UP!", LEVEL_UP_COLOR, true)
	var hint := (
		"PRESS %s AND PICK HERO TO\nRAISE HEALTH, STAMINA, ATTACK OR DEFENSE."
		% Controls.describe(&"bag", 1)
	)
	_hud.show_message("LEVEL %d! YOU HAVE A POINT TO SPEND.\n" % new_level + hint)
	_on_progress()


func _on_potion_used() -> void:
	Sound.play(&"potion", 0.0)


# Movement is drawn smoothly between the game's steps (physics interpolation,
# project.godot). Something that appears (a spark, a coin, the hero in a new
# room) is shown where it was put at once instead of sliding in from where it
# was made.
func _on_node_added(node: Node) -> void:
	if node is CanvasItem:
		node.reset_physics_interpolation.call_deferred()
