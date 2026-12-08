class_name LifeTests
extends SideAreaTests
## Game checks of everyday life in the kingdom: wading in water and saved
## games brought over from the game's old name.
## tests/run_tests.gd extends this script; this one extends
## tests/side_area_tests.gd.

## Size of one tile in pixels. Positions in the tests are written in tiles.
const T := 32


# Saves made while the game was still called "RPG Game" sit in another
# user:// folder; OldSaves (src/core/old_saves.gd) copies them over once.
func test_old_saves_come_over() -> void:
	var root := "user://old_saves_test"
	var old := root.path_join("old")
	var new := root.path_join("new")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(old))
	var file := ConfigFile.new()
	file.set_value("hero", "health", 5)
	file.save(old.path_join("save_game.cfg"))
	file.save(old.path_join("settings.cfg"))
	var note := FileAccess.open(old.path_join("notes.txt"), FileAccess.WRITE)
	note.store_string("not a save")
	note.close()
	_check(OldSaves.copy_over(old, new) == 2, "both .cfg files are copied to the new folder")
	var back := ConfigFile.new()
	_check(
		back.load(new.path_join("save_game.cfg")) == OK and back.get_value("hero", "health") == 5,
		"the copied save holds what the old one held"
	)
	_check(not FileAccess.file_exists(new.path_join("notes.txt")), "other files stay behind")
	_check(FileAccess.file_exists(old.path_join("save_game.cfg")), "the old save stays as a backup")
	_check(OldSaves.copy_over(old, new) == 0, "it happens once: newer saves are never overwritten")
	_check(OldSaves.copy_over(root.path_join("none"), root.path_join("x")) == 0, "no old folder")
	_check(OldSaves.old_folder().ends_with("RPG Game"), "the old folder is the old name's folder")
	for folder: String in [old, new]:
		for file_name: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(file_name)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(root))


func test_hero_wades_through_water() -> void:
	await _start_game(VILLAGE, &"Start")
	_remove_enemies()
	# Above the pond (its water fills tile rows 15 to 19).
	game.player.position = Vector2(17.5 * T, 13.75 * T)
	await _frames(1)
	Input.action_press(&"move_down")
	await _frames(50)
	Input.action_release(&"move_down")
	var y := game.player.position.y
	_check(y > 16 * T, "the hero walks into the pond (feet at y = %.1f)" % y)
	_check(GameState.health == 3, "the pond does not hurt (hearts: %d)" % GameState.health)
	await _stop_game()
	# Side view: the hero drops into the pool of water in the cave floor
	# (tiles 8 to 10 of row 20) and stands on its bottom, unhurt.
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	game.player.position = Vector2(9.5 * T, 19 * T)
	await _wait_until(func() -> bool: return game.player.is_on_floor(), 60)
	await _frames(30)
	y = game.player.position.y
	_check(absf(y - 21 * T) < 1.5, "the hero stands on the bottom of the pool (y = %.1f)" % y)
	_check(GameState.health == 3, "the cave pool does not hurt (hearts: %d)" % GameState.health)
