class_name Game
extends Node
## Runs one adventure: loads rooms, places the hero, pauses, and handles game
## over and victory. The rooms themselves live in src/world/.

## A room finished loading and the hero is in it.
signal room_loaded(room: Room)
## The final boss is beaten and the victory screen is next.
signal victory_reached

const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const CONTROLS_MENU: PackedScene = preload("res://src/ui/menus/controls_menu.tscn")
const VICTORY_SCENE := "res://src/ui/menus/victory_screen.tscn"
const VICTORY_MUSIC: AudioStream = preload("res://assets/audio/music/victory_fanfare.ogg")
## Seconds the screen takes to go dark (and bright again) between rooms.
const FADE_TIME := 0.15
## Seconds GAME OVER stays on screen before the hero tries again.
const GAME_OVER_TIME := 2.0
## Seconds between beating the final boss and the victory screen.
const VICTORY_DELAY := 3.0

## Off: keep hearts, items and the current room from GameState and
## RoomManager instead of starting a new game (used by the tests).
@export var start_new_game: bool = true
## Off: stay in this scene after the final boss instead of opening the victory
## screen (used by the tests).
@export var show_victory_screen: bool = true

## The room the hero is in, and the hero.
var room: Room = null
var player: Player = null
var _changing_room: bool = false
var _game_over_running: bool = false
var _victory_running: bool = false
var _controls_menu: ControlsMenu = null

@onready var _world: Node2D = $World
@onready var _hud: Hud = $Hud


func _ready() -> void:
	RoomManager.room_change_requested.connect(_on_room_change_requested)
	GameState.player_died.connect(_on_player_died)
	GameState.boss_defeated.connect(_on_boss_defeated)
	GameState.potion_used.connect(_on_potion_used)
	if start_new_game:
		GameState.new_game()
		RoomManager.new_game()
	load_room(RoomManager.current_room_path, RoomManager.current_entry)


func _unhandled_input(event: InputEvent) -> void:
	if _controls_menu != null:
		return
	if event.is_action_pressed(&"pause") and not _changing_room:
		toggle_pause()
	elif get_tree().paused and Controls.opens_menu(event):
		open_controls_menu()


func toggle_pause() -> void:
	var tree := get_tree()
	tree.paused = not tree.paused
	Sound.play(&"pause", 0.0)
	if tree.paused:
		_show_pause_text()
	else:
		_hud.hide_big_text()


## Opens the Controls menu (while the game is paused).
func open_controls_menu() -> ControlsMenu:
	if _controls_menu == null:
		_controls_menu = CONTROLS_MENU.instantiate() as ControlsMenu
		_controls_menu.closed.connect(_on_controls_menu_closed)
		add_child(_controls_menu)
	return _controls_menu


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
	player.set_camera_limits(room.get_bounds())
	_hud.show_room_name(room.display_name)
	if room.music != null:
		Sound.play_music(room.music)
	room_loaded.emit(room)


func get_hud() -> Hud:
	return _hud


## True while a room change, game over or victory is still playing out.
func is_busy() -> bool:
	return _changing_room or _game_over_running or _victory_running


func _show_pause_text() -> void:
	var resume := Controls.describe(&"pause", 1)
	_hud.show_big_text("PAUSED", "C: CONTROLS   %s: RESUME" % resume)


func _on_controls_menu_closed() -> void:
	_controls_menu = null
	_hud.refresh_key_labels()
	if get_tree().paused:
		_show_pause_text()


func _on_room_change_requested(room_path: String, entry_name: StringName) -> void:
	if _changing_room:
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
	_game_over_running = true
	if player != null:
		player.die()
	Sound.stop_music(0.3)
	Sound.play(&"game_over", 0.0)
	_hud.show_big_text("GAME OVER")
	await get_tree().create_timer(GAME_OVER_TIME).timeout
	_hud.hide_big_text()
	GameState.restore_full_health()
	_changing_room = true
	await _change_room(RoomManager.current_room_path, RoomManager.current_entry)
	_game_over_running = false


func _on_boss_defeated(_boss_id: StringName) -> void:
	_victory_running = true
	Sound.play(&"boss_roar", 0.0)
	Sound.play_music(VICTORY_MUSIC, false)
	await get_tree().create_timer(VICTORY_DELAY).timeout
	await _hud.fade(1.0, 0.5).finished
	_victory_running = false
	victory_reached.emit()
	if show_victory_screen:
		get_tree().change_scene_to_file(VICTORY_SCENE)


func _on_potion_used() -> void:
	Sound.play(&"potion", 0.0)
