class_name FishingSpot
extends Villager
## A good place to fish, at the edge of the water: a post with a fish sign.
## With the fishing rod (Items.FISHING_ROD), the sword button next to it opens
## the fishing mini-game (src/ui/fishing/fishing_game.tscn) instead of a
## conversation, and the world waits while the hero fishes. What bites is
## what bites in the room's water (Water Kind). Without the rod the spot
## shows its Talk lines (say there that a rod is needed). With the rod, the
## hero can also fish by any other water (src/entities/objects/fishing_line.gd).

const GAME_SCENE: PackedScene = preload("res://src/ui/fishing/fishing_game.tscn")

var _game: FishingGame = null


## The fishing game while it is open, or null.
func get_game() -> FishingGame:
	return _game if is_instance_valid(_game) else null


func start_talking() -> void:
	if not GameState.has_item(Items.FISHING_ROD):
		super.start_talking()
		return
	if get_game() != null or get_tree().paused:
		return
	get_tree().paused = true
	_game = GAME_SCENE.instantiate() as FishingGame
	var room := Room.find_room(self)
	_game.water_kind = room.water_kind if room != null else "sea"
	_game.finished.connect(_on_game_finished)
	add_child(_game)


func _on_game_finished() -> void:
	_game = null
	# A moment later, so the button that put the rod away does nothing else.
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree() and _game == null:
		get_tree().paused = false
