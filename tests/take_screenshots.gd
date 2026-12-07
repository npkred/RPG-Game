extends Node
## Takes pictures of the title screen, the Controls menu, every room, the
## pause menu, a conversation and the victory screen, to look at the game
## without opening it. GitHub runs it after every push and offers the pictures
## as a download called "screenshots" on the run's page.
##
## Needs a real window (it does not work with --headless). Usage:
##   godot --path . res://tests/take_screenshots.tscn -- --out=/some/folder
## Without --out the pictures go to user://screenshots.

const GAME_SCENE: PackedScene = preload("res://src/main/game.tscn")
const TITLE_SCENE: PackedScene = preload("res://src/main/main.tscn")
const VICTORY_SCENE: PackedScene = preload("res://src/ui/menus/victory_screen.tscn")
const VILLAGE := "res://src/world/overworld/village_top.tscn"
const FIELDS := "res://src/world/overworld/fields_top.tscn"
const CAVE := "res://src/world/caves/cave_01_shaft_side.tscn"
const LAIR := "res://src/world/dungeons/dungeon_01_lair_top.tscn"
const COTTAGE := "res://src/world/interiors/house_01_cottage_top.tscn"
const STOREHOUSE := "res://src/world/interiors/house_02_storehouse_top.tscn"
const BEACH := "res://src/world/overworld/beach_top.tscn"

var _out_dir: String = "user://screenshots"
var _game: Game = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_take_all.call_deferred()


func _take_all() -> void:
	var title := TITLE_SCENE.instantiate()
	add_child(title)
	await _frames(20)
	await _save("01_title")
	title.call(&"open_controls_menu")
	await _frames(5)
	await _save("02_controls_menu")
	title.queue_free()

	GameState.new_game()
	GameState.max_health = 6
	GameState.restore_full_health()
	RoomManager.current_room_path = VILLAGE
	RoomManager.current_entry = &"Start"
	_game = GAME_SCENE.instantiate() as Game
	_game.start_new_game = false
	_game.change_scenes = false
	_game.autosave = false
	add_child(_game)
	await _frames(30)
	await _save("03_village_start")

	GameState.give_item(Items.SWORD)
	_game.player.position = Vector2(600, 400)
	_game.player.facing = Vector2.RIGHT
	await _frames(10)
	_game.player.start_attack()
	await _frames(4)
	await _save("04_village_sword")

	await _show_room(FIELDS, &"West", Vector2(520, 380), "05_fields")
	GameState.give_item(Items.BOW)
	await _show_room(FIELDS, &"West", Vector2(1000, 380), "06_fields_crystals")
	await _show_room(CAVE, &"Top", Vector2(112, 192), "07_cave_top")
	await _show_room(CAVE, &"Top", Vector2(1200, 640), "08_cave_bottom")
	await _show_room(LAIR, &"West", Vector2(160, 260), "09_lair_boss")
	GameState.add_coins(37)
	GameState.give_item(Items.KEY, 1, false)
	await _show_room(COTTAGE, &"Door", Vector2(208, 200), "10_cottage")
	await _show_room(STOREHOUSE, &"Door", Vector2(176, 200), "11_storehouse")
	await _show_room(BEACH, &"North", Vector2(460, 170), "12_beach_meadow")
	await _show_room(BEACH, &"North", Vector2(860, 420), "13_beach_crash_site")
	_game.toggle_pause()
	await _frames(5)
	await _save("15_pause_menu")
	_game.toggle_pause()
	await _show_room(VILLAGE, &"Start", Vector2(560, 400), "16_village_people")
	var elder := _game.room.get_node(^"Actors/ElderWren") as Villager
	_game.player.position = elder.position + Vector2(26, 22)
	await _frames(5)
	elder.start_talking()
	await _frames(20)
	# Show the whole first line at once.
	_game.get_dialogue_box().advance()
	await _frames(20)
	await _save("17_dialogue")
	_game.get_dialogue_box().queue_free()
	get_tree().paused = false

	_game.queue_free()
	var victory := VICTORY_SCENE.instantiate()
	add_child(victory)
	await _frames(10)
	await _save("14_victory")
	print("Screenshots saved in " + ProjectSettings.globalize_path(_out_dir))
	get_tree().quit()


func _show_room(room_path: String, entry: StringName, spot: Vector2, file_name: String) -> void:
	GameState.restore_full_health()
	_game.load_room(room_path, entry)
	_game.player.position = spot
	await _frames(40)
	await _save(file_name)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name + ".png")
	var error := image.save_png(path)
	print("screenshot %s: %s" % [path, error_string(error)])
