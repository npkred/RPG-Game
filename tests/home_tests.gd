class_name HomeTests
extends DepthTests
## Game checks of the hero's home, the Cozy Cottage: the bed (its check is in
## tests/night_tests.gd) and the storage chest
## (src/entities/objects/storage_chest.gd, src/core/home.gd,
## src/ui/home/storage_screen.gd), and of the farm behind it (src/core/farm.gd,
## src/entities/objects/farm_field.gd, src/world/overworld/farm_top.tscn).
## tests/decor_tests.gd extends this script; this one extends
## tests/depth_tests.gd.


## The hero's home: sleeping in the bed, then the storage chest.
func test_home() -> void:
	await test_sleeping()
	await _check_storage_chest()


## Hydra's farm: the gate behind the cottage leads there; facing the field the
## sword button tills, plants, waters and picks; watered crops grow each
## night; seeds come from the stand, the bin pays for crops, sprinklers water
## round them, and the farm stays in a saved game.
func test_farm() -> void:
	await _start_game(SUNHAVEN, &"Farm")
	_hold(&"move_up", true)
	var arrived := await _wait_until(func() -> bool: return game.room.scene_file_path == FARM, 200)
	_hold(&"move_up", false)
	_check(arrived, "the gate north of the cottage leads to the farm")
	if not arrived:
		await _stop_game()
		return
	await _frames(4)
	var field := game.room.get_node_or_null(^"FarmField") as FarmField
	_check(field != null, "the farm has a field")
	if field == null:
		await _stop_game()
		return
	var cell := Vector2i(11, 9)
	_check(await _farm_press(cell) == Farm.TILL and Farm.plots.has(cell), "grass is tilled")
	_check(field.action == Farm.NO_SEEDS, "without seeds bare soil asks for some")
	await _check_seed_stand()
	_check(await _farm_press(cell) == Farm.PLANT and Farm.stage(cell) == 0, "a seed is planted")
	_check(Farm.seeds.get(&"turnip", 0) == 4, "it uses one seed")
	_check(await _farm_press(cell) == Farm.WATER, "the seed is watered")
	_check(bool(Farm.plots[cell]["wet"]) and field.action == &"", "a watered crop waits")
	await _next_morning()
	_check(Farm.stage(cell) == 2 and not bool(Farm.plots[cell]["wet"]), "it grew in the night")
	await _next_morning()
	_check(Farm.stage(cell) == 2, "a crop left dry does not grow")
	await _farm_press(cell)
	await _next_morning()
	_check(Farm.action_at(cell) == Farm.HARVEST, "watered again it is ready to pick")
	_check(await _farm_press(cell) == Farm.HARVEST, "the sword button picks it")
	_check(Farm.basket.get(&"turnip", 0) == 1 and Farm.stage(cell) == -1, "it goes in the basket")
	var coins := GameState.coins
	var bin := _find_actor("ShippingBin") as ShippingBin
	game.player.global_position = bin.global_position + Vector2(0, 30)
	await _frames(6)
	_check(GameState.coins == coins + 4 and Farm.basket_count() == 0, "the bin pays for crops")
	_check(Farm.shipped == 1, "and counts them")
	_check_regrowing_and_sprinklers()
	GameState.save_game()
	Farm.reset()
	_check(GameState.load_game(), "the saved game loads")
	_check(Farm.plots.has(cell) and Farm.shipped == 1, "the farm is saved")
	_check(Farm.seeds.get(&"turnip", 0) == 4 and Farm.chosen == &"starmelon", "with its seeds")
	Farm.load_from(ConfigFile.new())
	_check(Farm.plots.is_empty(), "an old save without a farm has a field of grass")
	await _stop_game()


# Faces this patch from the left, presses the sword button and returns what
# it did there (what the field offered just before).
func _farm_press(cell: Vector2i) -> StringName:
	game.player.global_position = Vector2((cell.x - 1) * 32 + 16, cell.y * 32 + 16)
	game.player.velocity = Vector2.ZERO
	game.player.facing = Vector2.RIGHT
	await _frames(3)
	var field := game.room.get_node(^"FarmField") as FarmField
	var offered := field.action if field.target == cell else &"wrong patch"
	_hold(&"attack", true)
	await _frames(2)
	_hold(&"attack", false)
	await _frames(3)
	return offered


# Sleeps until six in the morning, and lets the field look at the clock.
func _next_morning() -> void:
	DayNight.wait_until_hour(6.0)
	await get_tree().create_timer(FarmField.CHECK_TIME * 2.0).timeout


# The seed stand: a packet of five, and sprinklers one after another.
func _check_seed_stand() -> void:
	GameState.coins = 100
	var packet := _find_actor("TurnipSeeds") as ShopItem
	game.player.global_position = packet.global_position
	await _frames(6)
	_check(
		Farm.seeds.get(&"turnip", 0) == 5 and GameState.coins == 90, "a packet of seeds is bought"
	)
	_check(Farm.chosen == &"turnip", "the seeds bought last are planted first")
	var second := _find_actor("Sprinkler2") as ShopItem
	_check(second != null and not second.is_for_sale(), "the sprinklers are sold one at a time")


# A starmelon grows back after picking; a sprinkler waters the patches round
# it each morning, not those further away; rain waters them all.
func _check_regrowing_and_sprinklers() -> void:
	GameState.give_item(&"starmelon_seeds", 2, false)
	var melon := Vector2i(11, 7)
	var far := Vector2i(18, 7)
	for patch: Vector2i in [melon, far]:
		Farm.work(patch)
		Farm.work(patch)
	_check(Farm.plots[melon]["crop"] == &"starmelon", "starmelon seeds go in next")
	Farm.plots[melon]["age"] = 4
	_check(Farm.work(melon) == Farm.HARVEST and Farm.stage(melon) == 2, "a starmelon grows back")
	GameState.set_flag(&"farm_sprinkler_1")
	_check(Farm.action_at(Farm.SPRINKLERS[&"farm_sprinkler_1"]) == &"", "a sprinkler takes a patch")
	Farm.last_day = DayNight.day() - 1
	Farm.catch_up()
	_check(bool(Farm.plots[melon]["wet"]), "a sprinkler waters the patches round it")
	_check(not bool(Farm.plots[far]["wet"]), "but not those further away")
	_check(Farm.water_all() and bool(Farm.plots[far]["wet"]), "rain waters every patch")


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
