class_name DogTests
extends TrophyTests
## Game checks of the hero's dog: the stray hiding in the Whispering Woods,
## petting it until it comes along, the dog following the hero into top-down
## rooms (never side-view ones), sitting, hopping back when it falls behind,
## digging up buried things and barking at hidden ones.
## tests/night_tests.gd extends this script; this one extends
## tests/trophy_tests.gd.


# The stray dog (src/entities/npcs/stray_dog.gd) and the hero's dog
# (src/entities/npcs/dog.gd, src/entities/objects/dig_spot.gd).
func test_stray_dog() -> void:
	await _start_game(WOODS, &"South")
	await _frames(2)
	_remove_enemies()
	var stray := _find_actor("StrayDog") as StrayDog
	_check(stray != null, "a stray dog hides in the Whispering Woods")
	_check(_dogs().is_empty(), "and the hero has no dog yet")
	var spot := _find_actor("DigSpot") as DigSpot
	_check(spot != null and not spot.is_dug(), "something is buried in the woods")
	if stray == null or spot == null:
		await _stop_game()
		return
	_check(_dog_quest().is_empty(), "the QUESTS page does not know about the dog yet")
	game.player.global_position = stray.global_position + Vector2(30, 0)
	await _frames(3)
	_check(Villager.next_to(game.player) == stray, "the hero can pet the stray")
	var potions := GameState.potions
	var sat_at := stray.global_position
	stray.start_talking()
	await _close_dialogue()
	await _frames(3)
	_check(GameState.has_flag(Dog.ADOPTED_FLAG), "petting it, the hero adopts it")
	_check(not is_instance_valid(stray), "the stray gets up")
	var dogs := _dogs()
	_check(dogs.size() == 1, "and comes along as the hero's dog (%d)" % dogs.size())
	if dogs.size() != 1:
		await _stop_game()
		return
	var dog := dogs[0]
	_check(dog.global_position.distance_to(sat_at) < 8.0, "from where it sat")
	_check(not _dog_quest().is_empty(), "the QUESTS page tells what the dog can do")
	# It follows the hero up the path, then sits down when the hero stops.
	game.player.global_position = Vector2(576, 600)
	var near := func() -> bool:
		return dog.global_position.distance_to(game.player.global_position) < Dog.FOLLOW_GAP + 8.0
	_check(await _wait_until(near, 240), "the dog follows the hero")
	var sprite := dog.get_node(^"Sprite") as Sprite2D
	await _frames(int((Dog.SIT_AFTER + 0.4) * 60.0))
	_check(sprite.frame == Dog.FRAME_SIT, "and sits down when the hero stands still")
	game.player.global_position = Vector2(576, 120)
	await _frames(2)
	_check(near.call(), "far behind, it hops back to the hero")
	# Near something buried, it runs there and digs it up.
	game.player.global_position = Vector2(560, 250)
	_check(await _wait_until(spot.is_dug, 420), "near something buried, the dog digs it up")
	_check(GameState.potions == potions + 1, "and a potion pops out")
	_check(GameState.has_flag(&"dug_woods"), "the spot is remembered")
	await _frames(2)
	_check(dog.state == Dog.State.FOLLOW, "then the dog follows the hero again")
	# It comes along into top-down rooms, but not into side-view ones.
	game.load_room(VILLAGE, &"Start")
	await _frames(3)
	dogs = _dogs()
	var beside := (
		dogs.size() == 1 and dogs[0].global_position.distance_to(game.player.global_position) < 40.0
	)
	_check(beside, "the dog comes along to the village")
	game.load_room(WELL, &"Top")
	await _frames(3)
	_check(_dogs().is_empty(), "but it waits outside side-view rooms")
	await _test_dog_barks()
	game.load_room(WOODS, &"South")
	await _frames(3)
	var dug := _find_actor("DigSpot") as DigSpot
	_check(dug != null and dug.is_dug(), "a spot stays dug up")
	_check(_find_actor("StrayDog") == null, "and the stray is gone from the woods for good")
	await _stop_game()


# Near a piece of heart, the dog runs to it and barks; it gives up when the
# hero walks away.
func _test_dog_barks() -> void:
	game.load_room(VILLAGE, &"Start")
	await _frames(3)
	_remove_enemies()
	var piece := _find_actor("HeartPiece") as HeartPiece
	var dogs := _dogs()
	if piece == null or dogs.size() != 1:
		_check(false, "the village has a piece of heart and the dog")
		return
	var dog := dogs[0]
	game.player.global_position = piece.global_position + Vector2(-90, 30)
	var barking := func() -> bool: return dog.state == Dog.State.POINT and dog.target == piece
	_check(await _wait_until(barking, 360), "near a piece of heart, the dog barks at it")
	# Further than the leash, but not so far that it hops back.
	game.player.global_position = Vector2(1000, 376)
	await _frames(2)
	var gave_up := func() -> bool: return dog.state == Dog.State.FOLLOW and dog.target == null
	_check(await _wait_until(gave_up, 60), "and it gives up when the hero walks away")
	await _frames(30)
	_check(dog.state == Dog.State.FOLLOW, "then lets that piece of heart be for a while")


func _dogs() -> Array[Dog]:
	var found: Array[Dog] = []
	for node: Node in get_tree().get_nodes_in_group(&"dog"):
		if node is Dog and not node.is_queued_for_deletion():
			found.append(node as Dog)
	return found


func _dog_quest() -> Dictionary:
	for quest: Dictionary in Journal.load_data().get("quests", []):
		if str(quest.get("id", "")) == "dog":
			return Journal.entry_for(quest)
	return {}
