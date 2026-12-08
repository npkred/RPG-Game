class_name CardDealer
extends Villager
## Marlow, who deals High or Low at a table in the Salty Gull. The first talk
## says Talk (the rules) and sets Sets Flag. After that, talking opens the
## card game (src/ui/cards/card_game.tscn) instead, and the world waits until
## the hero leaves the table.

const GAME_SCENE: PackedScene = preload("res://src/ui/cards/card_game.tscn")

var _game: CardGame = null


## The card game while it is open, or null.
func get_game() -> CardGame:
	return _game if is_instance_valid(_game) else null


func start_talking() -> void:
	if sets_flag == &"" or not GameState.has_flag(sets_flag):
		super.start_talking()
		return
	if get_game() != null or get_tree().paused:
		return
	get_tree().paused = true
	_game = GAME_SCENE.instantiate() as CardGame
	_game.finished.connect(_on_game_finished)
	add_child(_game)


func _on_game_finished() -> void:
	_game = null
	# A moment later, so the button that left the table does nothing else.
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree() and _game == null:
		get_tree().paused = false
