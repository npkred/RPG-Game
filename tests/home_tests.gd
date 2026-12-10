class_name HomeTests
extends CombatTests
## Game checks of the hero's home, the Cozy Cottage: the bed (its check is in
## tests/night_tests.gd) and the storage chest
## (src/entities/objects/storage_chest.gd, src/core/home.gd,
## src/ui/home/storage_screen.gd). tests/level_tests.gd extends this script;
## this one extends tests/combat_tests.gd.


## The hero's home: sleeping in the bed, then the storage chest.
func test_home() -> void:
	await test_sleeping()
	await _check_storage_chest()


# The storage chest: next to it the sword button opens its screen while the
# world waits. Potions, bombs, scrap and fish move from the bag into the
# chest and back, never more than the bag holds, and stay in a saved game.
func _check_storage_chest() -> void:
	await _start_game(COTTAGE, &"Door")
	var chest := _find_actor("StorageChest") as StorageChest
	_check(chest != null, "a storage chest stands in the cottage")
	if chest == null:
		await _stop_game()
		return
	GameState.potions = 3
	GameState.bombs = 2
	GameState.scrap = 4
	var fish := StringName(str(FishBag.all_fish()[0].get("id", "")))
	GameState.catches[fish] = 2
	game.player.global_position = chest.global_position + Vector2(0, 20)
	await _frames(10)
	_check(Villager.next_to(game.player) == chest, "the hero can open the chest next to it")
	chest.start_talking()
	await _frames(2)
	var screen := chest.get_screen()
	_check(screen != null and get_tree().paused, "it opens its screen while the world waits")
	if screen == null:
		get_tree().paused = false
		await _stop_game()
		return
	_check(screen.kinds.size() == 4 and screen.kinds[3] == fish, "it lists the goods and the fish")
	_check(screen.shown_text().contains(Home.name_of(fish)), "and names the fish")
	await _check_storing_potions(screen)
	screen.pick(1)
	_check(screen.store(Home.MAX_STORED) == 2 and GameState.bombs == 0, "both bombs go in")
	GameState.bombs = Home.bag_limit(Home.BOMBS)
	_check(screen.take(Home.MAX_STORED) == 0, "a full bomb bag takes none back")
	GameState.bombs = Home.bag_limit(Home.BOMBS) - 1
	_check(screen.take(Home.MAX_STORED) == 1, "only as many as the bag holds")
	_check(Home.in_chest(Home.BOMBS) == 1, "the rest stays in the chest")
	screen.pick(3)
	_check(screen.store(Home.MAX_STORED) == 2, "the fish go in")
	_check(FishBag.count(fish) == 0 and Home.in_chest(fish) == 2, "they leave the bag")
	_press_key(KEY_ESCAPE)
	await _wait_until(func() -> bool: return not get_tree().paused, 60)
	_check(chest.get_screen() == null and not get_tree().paused, "Esc closes it, the world goes on")
	_check(Home.kinds().has(fish), "a fish kept only in the chest is still listed")
	GameState.save_game()
	Home.reset()
	_check(GameState.load_game(), "the saved game loads")
	_check(Home.in_chest(Home.POTIONS) == 2 and Home.in_chest(fish) == 2, "the chest is saved")
	Home.load_from(ConfigFile.new())
	_check(Home.stored.is_empty(), "an old save without a home has an empty chest")
	await _stop_game()


# Potions, with the keys: right stores one, the sword button stores the rest,
# left takes one back.
func _check_storing_potions(screen: StorageScreen) -> void:
	await get_tree().create_timer(StorageScreen.START_DELAY + 0.05).timeout
	screen.pick(0)
	_check(screen.picked_kind() == Home.POTIONS, "the potions come first")
	_press_key(KEY_RIGHT)
	await _frames(1)
	_check(GameState.potions == 2 and Home.in_chest(Home.POTIONS) == 1, "right stores one potion")
	_check(screen.store(Home.MAX_STORED) == 2 and GameState.potions == 0, "storing all: the rest")
	_check(screen.store(1) == 0, "with none in the bag none is stored")
	_press_key(KEY_LEFT)
	await _frames(1)
	_check(GameState.potions == 1 and Home.in_chest(Home.POTIONS) == 2, "left takes one back")
