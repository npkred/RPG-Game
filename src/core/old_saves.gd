class_name OldSaves
extends RefCounted
## Brings saves over from the game's old name. Godot names the folder behind
## user:// after the game (Project Settings > Application > Config > Name),
## so when the game was renamed from "RPG Game" to "Starfall Kingdom", its
## saved games, settings and controls stayed behind in the old folder.
## Settings calls copy_over() first thing at start-up: when the new folder
## holds no .cfg file yet, every .cfg file of the old folder is copied in.
## The old files stay where they are, as a backup.

## The game's name before it was called Starfall Kingdom.
const OLD_NAME := "RPG Game"


## Where the old name's user:// folder is: next to the current one.
static func old_folder() -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(OLD_NAME)


## Copies every .cfg file from the folder from_folder into to_folder if
## to_folder holds none yet (so it only happens once). Returns how many
## files were copied. With no arguments it copies from the old name's folder
## into user://.
static func copy_over(from_folder: String = "", to_folder: String = "user://") -> int:
	var source := ProjectSettings.globalize_path(from_folder if from_folder else old_folder())
	var target := ProjectSettings.globalize_path(to_folder)
	if (
		source.simplify_path() == target.simplify_path()
		or not DirAccess.dir_exists_absolute(source)
	):
		return 0
	if not _cfg_files(target).is_empty():
		return 0
	var files := _cfg_files(source)
	if files.is_empty():
		return 0
	DirAccess.make_dir_recursive_absolute(target)
	var copied := 0
	for file_name: String in files:
		var error := DirAccess.copy_absolute(
			source.path_join(file_name), target.path_join(file_name)
		)
		if error == OK:
			copied += 1
	if copied > 0:
		print('Copied %d saved file(s) from the old "%s" folder.' % [copied, OLD_NAME])
	return copied


# The names of the .cfg files directly in folder (none if it is missing).
static func _cfg_files(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for file_name: String in DirAccess.get_files_at(folder):
		if file_name.get_extension().to_lower() == "cfg":
			found.append(file_name)
	return found
