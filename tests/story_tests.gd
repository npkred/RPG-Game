class_name StoryTests
extends CreatureTests
## Game checks of the story (docs/STORY.md) as it is built: the portal in the
## Alien Lair that burns until the hero carries the three Kingstones, Elder
## Wren who tells where they are, each stone in its place, and the HUD and
## the QUESTS page following along.
## tests/level_tests.gd extends this script; this one extends
## tests/creature_tests.gd.


func test_the_three_kingstones() -> void:
	# The road so far: the sword, the bow and the crystals of the fields.
	await _start_game(LAIR, &"West")
	GameState.give_item(Items.SWORD, 1, false)
	GameState.give_item(Items.BOW, 1, false)
	GameState.set_flag(&"fields_crystal_top")
	GameState.set_flag(&"fields_crystal_bottom")
	# The brute is beaten: the portal is open, but it burns.
	GameState.defeat_boss(&"horned_brute")
	_remove_enemies()
	var portal := _find_actor("Portal") as Portal
	if portal == null:
		_check(false, "the lair has a portal")
		return
	var opened := await _wait_until(func() -> bool: return portal.is_open(), 60)
	_check(opened, "the portal is open once the brute is beaten")
	_check(not portal.is_safe(), "it burns while the hero has no Kingstone")
	game.player.global_position = portal.global_position + Vector2(0, 2)
	await _frames(30)
	_check(game.room.scene_file_path == LAIR, "the burning portal does not let the hero through")
	var away := game.player.global_position.distance_to(portal.global_position)
	_check(away > 20.0, "it throws the hero back (%.0f px away)" % away)
	_check(game.get_hud().current_message().contains("KINGSTONES"), "and says what it needs")
	await _check_elder_story()
	await _check_earth_and_sun_stones()
	await _check_sea_stone()
	_check(Journal.goals().get("main", "") == "lair", "with all three, back to the portal")
	game.load_room(LAIR, &"West")
	await _frames(3)
	portal = _find_actor("Portal") as Portal
	_check(portal != null and portal.is_safe(), "with all three stones the portal is safe")


# After the brute, Elder Wren tells of the Kingstones: the QUESTS page and
# the HUD then show them.
func _check_elder_story() -> void:
	game.load_room(VILLAGE, &"Start")
	await _frames(2)
	var hud_bar := game.get_hud().get_node(^"Bar") as HudBar
	_check(not hud_bar.shows_kingstones(), "no Kingstone sockets before the elder's story")
	_check(Journal.goals().get("main", "") == "village", "the QUESTS page sends the hero home")
	var elder := _find_actor("ElderWren") as Villager
	_check(elder != null, "Elder Wren is in the village")
	if elder == null:
		return
	var lines := elder.current_lines()
	_check(lines.size() > 2 and lines[1].contains("KINGSTONES"), "the elder tells of the stones")
	elder.start_talking()
	await _close_dialogue()
	_check(GameState.has_flag(&"kingstones_told"), "the elder's story is remembered")
	_check(hud_bar.shows_kingstones(), "the HUD shows the three Kingstone sockets")
	_check(Journal.goals().get("main", "") == "mine", "the QUESTS page points to the mine")
	GameState.give_item(Items.SUN_STONE, 1, false)
	_check(elder.current_lines()[0].contains("SUN KINGSTONE"), "the elder knows the sun stone")
	GameState.items.erase(Items.SUN_STONE)


# The Earth stone lies at the far end of the Old Mine, the Sun stone in the
# crypt's tomb; walking into one takes it and counts it.
func _check_earth_and_sun_stones() -> void:
	var places: Array[Array] = [
		[MINE, &"West", Items.EARTH_STONE, "1 OF 3"], [CRYPT, &"Shrine", Items.SUN_STONE, "2 OF 3"]
	]
	for place: Array in places:
		game.load_room(str(place[0]), place[1] as StringName)
		await _frames(2)
		_remove_enemies()
		var stone := _find_actor("Kingstone") as Kingstone
		var item_id := place[2] as StringName
		_check(stone != null and stone.item_id == item_id, "%s lies in its room" % item_id)
		if stone == null:
			continue
		_check(stone.is_shown(), "%s is there from the start" % item_id)
		game.player.global_position = stone.global_position
		var taken := await _wait_until(func() -> bool: return GameState.has_item(item_id), 60)
		_check(taken, "walking into %s takes it" % item_id)
		var message := game.get_hud().current_message()
		_check(message.contains(str(place[3])), "its message counts it: %s" % message)
	_check(Items.kingstones_found() == 2, "two Kingstones carried")
	_check(Journal.goals().get("main", "") == "village", "the sea stone is next, down the well")


# The Sea stone appears in the Great Hopper's den once the boss falls.
func _check_sea_stone() -> void:
	game.load_room(DEN, &"Well")
	await _frames(2)
	var stone := _find_actor("Kingstone") as Kingstone
	var boss := _find_actor("GreatHopper") as Enemy
	_check(stone != null and boss != null, "the den has the Great Hopper and a Kingstone")
	if stone == null or boss == null:
		return
	_check(not stone.is_shown() and not stone.visible, "the sea stone hides while the boss lives")
	boss.die()
	var shown := await _wait_until(func() -> bool: return stone.is_shown(), 60)
	_check(shown and stone.visible, "the sea stone appears when the boss falls")
	_remove_enemies()
	game.player.global_position = stone.global_position
	var taken := await _wait_until(func() -> bool: return GameState.has_item(Items.SEA_STONE), 60)
	_check(taken, "the hero takes the sea stone")
	_check(game.get_hud().current_message().contains("ALL THREE"), "the third stone says so")
	game.load_room(DEN, &"Well")
	await _frames(2)
	_check(_find_actor("Kingstone") == null, "a stone the hero has does not come back")


## Gives the hero the three Kingstones, without messages.
func _give_kingstones() -> void:
	for stone: StringName in Items.KINGSTONES:
		GameState.give_item(stone, 1, false)
