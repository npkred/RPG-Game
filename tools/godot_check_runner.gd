extends SceneTree
## Helper for tools/godot_check.sh. This is NOT part of the game.
##
## tools/godot_check.sh starts it like this (from the project folder):
##     godot --headless --path . --script tools/godot_check_runner.gd
##
## It loads every script (.gd), scene (.tscn) and resource (.tres) of the project
## once, exactly the way the running game would, and reports each file that Godot
## cannot load. Loading a scene also loads everything the scene points at, so
## broken links between files are found too. Every scene is also built once
## (instantiate) and thrown away again without being put into the game: that is
## when Godot notices a node type that does not exist. _ready() never runs for
## these scenes, only _init() of their scripts.
##
## One more thing does run: the autoloads. Godot creates them before this script
## starts (main/main.cpp, Main::start) and runs their _ready() right after
## _initialize() below has returned (scene/main/scene_tree.cpp,
## SceneTree::initialize), although quit() was already called. No main scene is
## loaded in this run, so get_tree().current_scene is null there. An autoload
## whose _ready() needs the main scene prints a SCRIPT ERROR in this step only.
##
## Why this exists instead of "godot --check-only --script <file>" per script:
## in Godot 4.7 "--check-only" compiles the script BEFORE the autoload singletons
## are registered (main/main.cpp, Main::start), so every script that uses an
## autoload by name fails with "Identifier not found". A script started with
## "--script" that extends SceneTree runs AFTER the autoloads are registered, and
## the global class_name list from the import step is loaded, so nothing is
## reported by mistake here.
##
## Skipped on purpose: "addons" (third-party code), every folder that contains a
## ".gdignore" file (Godot ignores those folders too) and hidden folders.
##
## Output read by tools/godot_check.sh (do not change the wording):
##     GODOT_CHECK_FAIL: <res:// path> - <what went wrong>
##     GODOT_CHECK_DONE: scripts=<n> scenes=<n> resources=<n> failed=<n>
## Exit code: 0 when everything loaded, 1 when at least one file failed.

const PROJECT_ROOT: String = "res://"
const THIRD_PARTY_FOLDER: String = "addons"
const IGNORE_MARKER_FILE: String = ".gdignore"

var _scripts: int = 0
var _scenes: int = 0
var _resources: int = 0
var _failed: int = 0


func _initialize() -> void:
	print("GODOT_CHECK: loading every script, scene and resource of the project ...")
	_check_folder(PROJECT_ROOT)
	var counts: Array[int] = [_scripts, _scenes, _resources, _failed]
	print("GODOT_CHECK_DONE: scripts=%d scenes=%d resources=%d failed=%d" % counts)
	quit(1 if _failed > 0 else 0)


func _process(_delta: float) -> bool:
	# Returning true ends the program. This is only a safety net: it makes sure
	# Godot never keeps running if _initialize() stopped half-way.
	return true


func _check_folder(folder: String) -> void:
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		_report(folder, "this folder could not be opened")
		return
	for entry: String in dir.get_directories():
		if entry.begins_with("."):
			continue
		if folder == PROJECT_ROOT and entry == THIRD_PARTY_FOLDER:
			continue
		var sub_folder: String = folder.path_join(entry)
		if FileAccess.file_exists(sub_folder.path_join(IGNORE_MARKER_FILE)):
			continue
		_check_folder(sub_folder)
	for entry: String in dir.get_files():
		_check_file(folder.path_join(entry))


func _check_file(path: String) -> void:
	var kind: String = ""
	match path.get_extension():
		"gd":
			kind = "script"
			_scripts += 1
		"tscn":
			kind = "scene"
			_scenes += 1
		"tres":
			kind = "resource"
			_resources += 1
		_:
			return
	var loaded: Resource = ResourceLoader.load(path)
	if loaded == null:
		_report(path, "Godot could not load this %s (the reason is printed above)" % kind)
		return
	if loaded is Script:
		var loaded_script: Script = loaded as Script
		# A script with a parse or compile error is still returned by load(),
		# but it is not valid and so cannot be instantiated.
		if not loaded_script.can_instantiate():
			_report(path, "this script has an error (the reason is printed above)")
	elif loaded is PackedScene:
		_check_scene(path, loaded as PackedScene)


func _check_scene(path: String, scene: PackedScene) -> void:
	if not scene.can_instantiate():
		_report(path, "this scene holds no nodes, so Godot cannot build it")
		return
	# Building the scene is what makes Godot print "Node X of type Y cannot be
	# created" for a node type that does not exist (tools/godot_check.sh counts
	# that line as a failure). The copy never enters the game, so no _ready().
	var built: Node = scene.instantiate()
	if built == null:
		_report(path, "Godot could not build this scene (the reason is printed above)")
		return
	built.free()


func _report(path: String, problem: String) -> void:
	_failed += 1
	print("GODOT_CHECK_FAIL: %s - %s" % [path, problem])
