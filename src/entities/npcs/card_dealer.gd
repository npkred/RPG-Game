class_name CardDealer
extends Villager
## Someone, or something, that opens a screen over the world: Marlow, who
## deals High or Low at a table in the Salty Gull, the slot machines and card
## tables of the Lucky Star casino, Juniper's furniture catalogue at Hearth &
## Home and the planning desk in the cottage. With Sets Flag, the first talk
## says Talk (the rules) and sets the flag; after that (and always without
## Sets Flag), talking opens Game Scene instead, and the world waits until the
## hero leaves it.

const GAME_SCENE: PackedScene = preload("res://src/ui/cards/card_game.tscn")

## The game that opens (a scene whose root is a TableGame,
## src/ui/cards/table_game.gd). Empty = High or Low.
@export var game_scene: PackedScene = null
## How many times the usual stake one game costs and pays (1 = the usual).
@export_range(1, 20) var stakes: int = 1

var _game: TableGame = null


## The game while it is open, or null.
func get_game() -> TableGame:
	return _game if is_instance_valid(_game) else null


func start_talking() -> void:
	if sets_flag != &"" and not GameState.has_flag(sets_flag):
		super.start_talking()
		return
	if get_game() != null or get_tree().paused:
		return
	get_tree().paused = true
	var scene := game_scene if game_scene != null else GAME_SCENE
	_game = scene.instantiate() as TableGame
	_game.stakes = stakes
	_game.finished.connect(_on_game_finished)
	add_child(_game)


func _on_game_finished() -> void:
	_game = null
	# A moment later, so the button that left the table does nothing else.
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree() and _game == null:
		get_tree().paused = false
