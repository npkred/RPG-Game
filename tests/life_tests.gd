class_name LifeTests
extends SideAreaTests
## Game checks of everyday life in the kingdom: wading in water, fishing (at
## Maren's post, by any water and off the docks of Meadow Harbor), the
## deep-sea fish, Captain Corwin's sturdy line and Tobin's shiny lure, the bag
## of fish (Tab), selling the catch and the catch of the day, the harbor's
## store, tavern and inn, and saved games brought over from the game's old
## name.
## tests/isle_tests.gd extends this script; this one extends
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


# Fishing on the Sunny Shore: the fishing post only says that a rod is needed
# until Maren hands hers over. Then the sword button by the post opens the
# fishing game for the sea, and the world waits until Esc puts the rod away.
# Maren buys the catch.
func test_fishing_on_the_shore() -> void:
	await _start_game(BEACH, &"North")
	_lots_of_hearts()
	_remove_enemies()
	var spot := _find_actor("FishingSpot") as FishingSpot
	var maren := _find_actor("AnglerMaren") as Villager
	_check(spot != null and maren != null, "Maren and her fishing post are on the shore")
	if spot == null or maren == null:
		await _stop_game()
		return
	game.player.position = spot.position + Vector2(-30, 0)
	var prompt := spot.get_node(^"Prompt") as PixelText
	await _wait_until(func() -> bool: return prompt.visible, 30)
	_check(prompt.visible and prompt.text.ends_with("FISH"), "a hint to fish shows by the post")
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	var box := game.get_dialogue_box()
	var asks := box != null and box.current_text().contains("ROD")
	_check(asks and spot.get_game() == null, "without a rod the post says one is needed")
	await _close_dialogue()
	maren.start_talking()
	await _close_dialogue()
	_check(GameState.has_item(Items.FISHING_ROD), "Maren hands over her spare rod")
	_check(Items.icon(Items.FISHING_ROD) != null, "the rod has an icon for the HUD")
	await _wait_until(func() -> bool: return spot.can_talk_with(game.player), 90)
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	var fishing := spot.get_game()
	_check(fishing != null and get_tree().paused, "with the rod the post starts the fishing game")
	if fishing == null:
		await _stop_game()
		return
	_check(fishing.water_kind == "sea", "the post by the sea fishes the sea")
	await _check_fishing_game(fishing)
	_check(maren.current_lines() == maren.last_talk, "Maren marvels at the golden carp")
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.25).timeout
	_check(spot.get_game() == null and not get_tree().paused, "Esc puts the rod away")
	var coins := GameState.coins
	_check(FishBag.worth() == 103, "the catch is worth 103 coins (%d)" % FishBag.worth())
	await _wait_until(func() -> bool: return maren.can_talk_with(game.player), 90)
	maren.start_talking()
	await _frames(2)
	box = game.get_dialogue_box()
	var paid := box != null and box.current_text().contains("103 COINS")
	_check(paid, "Maren buys the catch and says what she paid")
	await _close_dialogue()
	_check(GameState.coins == coins + 103 and FishBag.total() == 0, "the coins are paid")
	await _stop_game()


# The fishing game: pressing before the float goes under scares the fish, a
# bite is hooked with a press (at once: a perfect hook), and keeping the fish
# in the green lands it (into the bag, and the kind is remembered); a fish
# kept out of the green gets away. The golden carp bites only once the four
# other fish have been caught, and only until it is caught.
func _check_fishing_game(fishing: FishingGame) -> void:
	var all_fish := FishingGame.load_fish()
	var pictures := load("res://assets/ui/menus/fishing_fish.png") as Texture2D
	_check(pictures.get_width() == 32 * all_fish.size(), "every fish has a picture")
	_check(fishing.state == FishingGame.State.WAIT, "the line goes out and waits for a bite")
	fishing.press()
	_check(fishing.state == FishingGame.State.LOST, "pressing before a bite scares the fish")
	fishing.press()
	_check(fishing.state == FishingGame.State.WAIT, "pressing again casts once more")
	fishing.time_left = 0.0
	await _frames(2)
	var bit := fishing.state == FishingGame.State.BITE and not fishing.fish.is_empty()
	_check(bit, "a fish bites after a while")
	fishing.time_left = 0.0
	await _frames(2)
	_check(fishing.state == FishingGame.State.LOST, "a bite not hooked in time gets away")
	var coins := GameState.coins
	await _hook_fish(fishing, all_fish[1])
	_check(fishing.state == FishingGame.State.REEL, "a press hooks the fish")
	var fuller := fishing.perfect and fishing.catch_bar >= FishingGame.PERFECT_CATCH - 0.02
	_check(fuller, "hooked at once: a perfect hook, the catch bar starts fuller")
	await _check_balance(fishing)
	await _reel_in(fishing)
	_check(fishing.state == FishingGame.State.CAUGHT, "keeping the fish in the green lands it")
	_check(FishBag.count(&"perch") == 1, "the perch goes into the bag")
	_check(GameState.coins == coins and FishBag.worth() == 3, "worth 3 coins, paid when sold")
	_check(FishingGame.has_caught("perch"), "the kind of fish caught is remembered")
	await _hook_fish(fishing, all_fish[0])
	await _keep_off(fishing, 300)
	_check(fishing.state == FishingGame.State.LOST, "a fish kept out of the green gets away")
	var guppies := Vector2i.ZERO
	for _i: int in 2000:
		guppies.x += int(fishing.pick_fish().get("id", "") == "alien_guppy")
	Weather.start_rain(60.0)
	for _i: int in 2000:
		guppies.y += int(fishing.pick_fish().get("id", "") == "alien_guppy")
	Weather.stop_rain()
	_check(
		guppies.y > guppies.x * 3 / 2, "glowing guppies bite more often in the rain %s" % guppies
	)
	var eels := Vector2i.ZERO
	for dark: bool in [false, true]:
		DayNight.enabled = dark
		DayNight.wait_until_hour(23.0)
		for _i: int in 2000:
			eels[int(dark)] += int(fishing.pick_fish().get("id", "") == "silver_eel")
	DayNight.enabled = false
	_check(eels.y > eels.x * 3 / 2, "silver eels bite more often at night %s" % eels)
	_check(not _bites(fishing, "golden_carp"), "the golden carp does not bite at first")
	for id: String in ["minnow", "silver_eel", "alien_guppy"]:
		GameState.set_flag(StringName(FishingGame.CAUGHT_PREFIX + id))
	_check(_bites(fishing, "golden_carp"), "once the four fish are caught the golden carp bites")
	await _hook_fish(fishing, all_fish[5])
	await _reel_in(fishing)
	_check(FishingGame.has_caught("golden_carp"), "the golden carp can be landed")
	_check(FishBag.value_of(&"golden_carp") == 100, "the golden carp is worth 100 coins")
	_check(not _bites(fishing, "golden_carp"), "the golden carp bites only once")
	var kinds := fishing.kinds_caught()
	_check(kinds == Vector2i(5, all_fish.size()), "the fish log counts the kinds caught %s" % kinds)
	for id: String in ["flounder", "red_crab"]:
		_check(_bites(fishing, id), "the sea has its own fish: " + id)
	for id: String in ["brook_trout", "goo_leech"]:
		_check(not _bites(fishing, id), "fish of other waters do not bite in the sea: " + id)


# Casts if need be, waits for a bite, puts this fish on the line and hooks it.
func _hook_fish(fishing: FishingGame, fish: Dictionary) -> void:
	if fishing.state != FishingGame.State.WAIT:
		fishing.press()
	fishing.time_left = 0.0
	await _wait_until(func() -> bool: return fishing.state == FishingGame.State.BITE, 10)
	fishing.fish = fish
	fishing.press()


# Keeps the green on the fish, and mashes through its runs, until it is
# landed (or lost).
func _reel_in(fishing: FishingGame) -> void:
	for _i: int in 900:
		if fishing.state == FishingGame.State.RUN:
			fishing.press()
		elif fishing.state == FishingGame.State.REEL:
			_green_on_fish(fishing)
		else:
			return
		await _frames(1)


func _green_on_fish(fishing: FishingGame) -> void:
	var most := 1.0 - fishing.zone_size
	fishing.zone_start = clampf(fishing.fish_at - fishing.zone_size / 2.0, 0.0, most)


# Keeps the green away from the fish (and lets it run) for frames frames.
func _keep_off(fishing: FishingGame, frames: int) -> void:
	for _i: int in frames:
		if fishing.state != FishingGame.State.REEL and fishing.state != FishingGame.State.RUN:
			return
		fishing.zone_start = 0.0 if fishing.fish_at > 0.5 else 1.0 - fishing.zone_size
		await _frames(1)


# The balance: holding the button moves the green right, letting go lets it
# slide back; the catch bar fills while the fish is in the green and drains
# while it is out. A run: mashing holds the fish (the bar jumps up), too few
# presses and it pulls line (the bar drops).
func _check_balance(fishing: FishingGame) -> void:
	fishing.run_in = 99.0
	fishing.zone_start = 0.0
	fishing.holding = true
	await _frames(12)
	var right := fishing.zone_start
	_check(right > 0.05, "holding the button moves the green right (%.2f)" % right)
	fishing.holding = false
	await _frames(45)
	_check(fishing.zone_start < right, "let go, it slides back (%.2f)" % fishing.zone_start)
	fishing.catch_bar = 0.5
	for _i: int in 10:
		_green_on_fish(fishing)
		await _frames(1)
	_check(fishing.catch_bar > 0.5, "the catch bar fills while the fish is in the green")
	var filled := fishing.catch_bar
	await _keep_off(fishing, 10)
	_check(fishing.catch_bar < filled, "and drains while it is out")
	fishing.catch_bar = 0.5
	fishing.run_in = 0.0
	await _frames(2)
	_check(fishing.state == FishingGame.State.RUN, "now and then the fish makes a run")
	for _i: int in fishing.presses_needed():
		fishing.press()
	var held := fishing.state == FishingGame.State.REEL and fishing.catch_bar > 0.55
	_check(held, "mashing the button holds it: the catch bar jumps up")
	fishing.run_in = 0.0
	await _frames(2)
	var before := fishing.catch_bar
	await _wait_until(func() -> bool: return fishing.state != FishingGame.State.RUN, 150)
	var pulled := before - fishing.catch_bar >= FishingGame.RUN_PENALTY - 0.02
	_check(pulled, "too few presses and it pulls line: the bar drops")
	fishing.catch_bar = 0.5
	fishing.run_in = 99.0


# True when this fish bites at least once in many tries.
func _bites(fishing: FishingGame, fish_id: String) -> bool:
	for _i: int in 300:
		if str(fishing.pick_fish().get("id", "")) == fish_id:
			return true
	return false


# With the rod, the hero can fish by any water: facing the village pond, a
# hint shows and the sword button casts a line there, for the fish of fresh
# water. Never with a creature close by. Pools in side-view rooms work too.
func test_fishing_anywhere() -> void:
	await _start_game(VILLAGE, &"Start")
	_remove_enemies()
	await _frames(2)
	var hero := game.player
	# Just above the pond (its water fills tile rows 15 to 19), facing it.
	hero.position = Vector2(17.5 * T, 14.5 * T)
	hero.facing = Vector2.DOWN
	await _frames(2)
	_check(FishingLine.water_spot(hero) != Vector2.INF, "the pond is right in front of the hero")
	_check(not FishingLine.try_cast(hero), "without the rod there is no fishing")
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _frames(2)
	var prompt := hero.get_node_or_null(^"FishPrompt") as PixelText
	var hint := prompt != null and prompt.visible and prompt.text.ends_with("FISH")
	_check(hint, "with the rod a hint to fish shows over the hero")
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	_check(fishing != null and get_tree().paused, "the sword button casts a line into the pond")
	if fishing == null:
		await _stop_game()
		return
	_check(fishing.water_kind == "fresh", "the pond is fresh water")
	for id: String in ["brook_trout", "mud_catfish", "perch"]:
		_check(_bites(fishing, id), "pond fish bite: " + id)
	for id: String in ["flounder", "red_crab", "alien_guppy", "star_squid"]:
		_check(not _bites(fishing, id), "fish of the sea and alien pools stay away: " + id)
	var coins := GameState.coins
	await _hook_fish(fishing, FishBag.fish_data(&"brook_trout"))
	await _reel_in(fishing)
	var kept := FishBag.count(&"brook_trout") == 1 and GameState.coins == coins
	_check(kept, "a trout landed goes into the bag")
	await _hook_fish(fishing, FishBag.fish_data(&"old_boot"))
	await _reel_in(fishing)
	var tossed := FishBag.count(&"old_boot") == 0 and FishingGame.has_caught("old_boot")
	_check(tossed, "an old boot is tossed back, but it counts in the fish log")
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.25).timeout
	var gone := get_tree().get_first_node_in_group(&"fishing_lines") == null
	_check(gone and not get_tree().paused, "Esc reels the line in and the world goes on")
	var guard := GUARD_SCENE.instantiate() as Node2D
	guard.position = hero.position + Vector2(80, 0)
	game.room.add_actor(guard)
	await _frames(2)
	_check(not FishingLine.can_fish(hero), "no fishing with a creature close by")
	_check(not prompt.visible, "and no hint then: the sword button swings the sword")
	guard.queue_free()
	await _stop_game()
	# Side view: the pool in the cave floor (tiles 8 to 10 of row 20).
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	hero = game.player
	hero.position = Vector2(7.3 * T, 19 * T)
	await _wait_until(func() -> bool: return game.player.is_on_floor(), 60)
	hero.facing = Vector2.RIGHT
	var spot := FishingLine.water_spot(hero)
	_check(spot != Vector2.INF and spot.x > 8 * T, "the hero can fish the cave pool (%s)" % spot)
	await _stop_game()


# The bag button (Tab) opens the HERO screen on the page shown last. Its
# FISH page has a box for every kind of fish,
# those in the bag counted, with what they are worth and where they bite.
# The catch is kept in a saved game; a full purse takes no more coins.
func test_bag_screen() -> void:
	await _start_game(VILLAGE, &"Start")
	_remove_enemies()
	for _i: int in 3:
		FishBag.add(&"perch")
	GameState.set_flag(&"caught_perch")
	_check(not FishBag.add(&"old_boot"), "a fish worth nothing is never kept")
	_check(FishBag.total() == 3 and FishBag.worth() == 9, "three perch are worth 9 coins")
	HeroScreen.last_tab = HeroScreen.Tab.FISH
	_press_key(KEY_TAB)
	await _frames(2)
	var bag := game.get_hero_screen()
	_check(bag != null and get_tree().paused, "Tab opens the HERO screen and the world waits")
	if bag == null:
		await _stop_game()
		return
	_check(bag.get_tab() == HeroScreen.Tab.FISH, "on the page shown last: FISH")
	bag.focus_spot(0)
	var text := bag.tip_text()
	var hidden := text.contains("???") and text.contains("PONDS AND RIVERS")
	_check(hidden, "a fish never caught shows only where it bites: " + text)
	bag.focus_id(&"perch")
	text = bag.shown_text()
	_check(text.contains("PERCH   3 IN THE BAG"), "a fish in the bag is counted: " + text)
	_check(text.contains("ALL 3: 9 COINS"), "and what they are worth")
	_check(text.contains("WORTH 9") and text.contains("FISH LOG 1 OF"), "the totals add up")
	_press_key(KEY_TAB)
	await get_tree().create_timer(0.25).timeout
	_check(game.get_hero_screen() == null and not get_tree().paused, "Tab closes it again")
	GameState.save_game()
	GameState.catches.clear()
	GameState.load_game()
	_check(FishBag.count(&"perch") == 3, "the catch is kept in a saved game")
	GameState.coins = GameState.MAX_COINS - 2
	var lines := FishBag.sell_all()
	var refused := FishBag.count(&"perch") == 3 and lines.size() == 1 and lines[0].contains("FULL")
	_check(refused, "a purse too full for even one fish buys nothing")
	GameState.coins = GameState.MAX_COINS - 6
	FishBag.sell_all()
	var full := FishBag.count(&"perch") == 1 and GameState.coins == GameState.MAX_COINS
	_check(full, "only the fish whose coins fit are sold")
	await _stop_game()


# Market Row, the village's west street: the doors of its general store,
# tavern and inn lead in and out again, and the road at its west end leads on
# to Meadow Harbor. Tobin buys the catch, Greta's fish stew fills every heart
# and a night in one of Fenwick's beds saves the journey.
func test_meadow_harbor() -> void:
	await _start_game(VILLAGE, &"Harbor")
	_remove_enemies()
	Input.action_press(&"move_left")
	var arrived := await _wait_until(_arrived_in.bind(HARBOR), 200)
	Input.action_release(&"move_left")
	_check(arrived, "the road west of Market Row leads to Meadow Harbor")
	var doors := {&"Store": STORE, &"Tavern": TAVERN, &"Inn": INN}
	for entry: StringName in doors:
		game.load_room(VILLAGE, entry)
		await _frames(2)
		Input.action_press(&"move_up")
		var inside := await _wait_until(_arrived_in.bind(str(doors[entry])), 200)
		Input.action_release(&"move_up")
		_check(inside, "the door by the %s entry leads inside" % entry)
	Input.action_press(&"move_down")
	var out := await _wait_until(_arrived_in.bind(VILLAGE), 200)
	Input.action_release(&"move_down")
	_check(out, "the inn's door leads back out to Market Row")
	if out:
		var by_door := game.room.get_entry_position(&"Inn")
		_check(game.player.position.distance_to(by_door) < 24.0, "the hero comes out by the inn")
	await _test_store_and_tavern()
	await _test_inn_beds()
	await _stop_game()


# True once the game shows the room at this path and is done changing rooms.
func _arrived_in(path: String) -> bool:
	return game.room.scene_file_path == path and not game.is_busy()


# Tobin buys every fish in the bag; Greta's stew costs 10 coins, fills every
# heart and is never kept.
func _test_store_and_tavern() -> void:
	game.load_room(STORE, &"Door")
	await _frames(2)
	var tobin := _find_actor("TobinShopkeeper") as Villager
	_check(tobin != null and tobin.buys_catch, "Tobin of the general store buys fish")
	if tobin != null:
		for _i: int in 2:
			FishBag.add(&"perch")
		# Next to Tobin with fish in the bag, the hint says the hero can sell.
		game.player.global_position = tobin.global_position + Vector2(0, 30)
		await _frames(3)
		var hint := (tobin.get_node(^"Prompt") as PixelText).text
		_check(hint.ends_with(Villager.SELL_WORD), "Tobin's hint offers to buy the fish: " + hint)
		# A purse far past the old limit of 999 coins still takes the money.
		GameState.coins = 990
		tobin.start_talking()
		await _close_dialogue()
		_check(GameState.coins == 996, "a nearly full old purse still sells (%d)" % GameState.coins)
		for _i: int in 2:
			FishBag.add(&"perch")
		GameState.coins = 0
		tobin.start_talking()
		await _close_dialogue()
		var sold := FishBag.total() == 0 and GameState.coins == 6
		_check(sold, "talking to Tobin sells him the catch (%d coins)" % GameState.coins)
	game.load_room(TAVERN, &"Door")
	await _frames(2)
	var stew := _find_actor("FishStew") as ShopItem
	_check(stew != null and stew.item_id == Items.MEAL, "Greta sells fish stew in the tavern")
	if stew == null:
		return
	GameState.health = 1
	GameState.coins = 15
	game.player.global_position = stew.global_position
	await _frames(3)
	var fed := GameState.health == GameState.max_health and GameState.coins == 5
	_check(fed, "a bowl of stew costs 10 coins and fills every heart")
	_check(not GameState.has_item(Items.MEAL), "the stew is eaten, not kept")
	_check(is_instance_valid(stew), "and there is always more")


# A night in one of Fenwick's beds costs 10 coins: the hero wakes with every
# heart full and the journey saved. Without the coins, there is no bed.
func _test_inn_beds() -> void:
	game.load_room(INN, &"Door")
	await _frames(2)
	var beds := game.room.get_node(^"Actors").get_children().filter(
		func(node: Node) -> bool: return node is Bed and (node as Bed).saves
	)
	_check(beds.size() == 3, "the inn has three beds that save")
	var bed := _find_actor("InnBed") as Bed
	if bed == null:
		return
	game.player.global_position = bed.global_position + Vector2(8, 10)
	await _frames(10)
	_check(Villager.next_to(game.player) == bed, "the hero can lie down in an inn bed")
	GameState.coins = 5
	GameState.health = 1
	bed.start_talking()
	await _frames(2)
	_check(not bed.is_sleeping() and GameState.coins == 5, "with 5 coins there is no bed")
	var told := game.get_hud().current_message()
	_check(told.contains("COSTS 10 COINS"), "a message says what a night costs: " + told)
	await get_tree().create_timer(1.1).timeout
	GameState.coins = 25
	GameState.delete_save()
	bed.start_talking()
	await _frames(2)
	_check(bed.is_sleeping() and GameState.coins == 15, "a night costs 10 coins")
	var woke := await _wait_until(func() -> bool: return not bed.is_sleeping(), 400)
	_check(woke and GameState.health == GameState.max_health, "the hero wakes with full hearts")
	told = game.get_hud().current_message()
	_check(told.contains("SAVED"), "a message says the journey is saved: " + told)
	var file := ConfigFile.new()
	var saved := file.load(GameState.save_path) == OK
	_check(saved and str(file.get_value("game", "room", "")) == INN, "the game is saved at the inn")
	_check(int(file.get_value("hero", "coins", 0)) == 15, "after paying for the night")


# Past the shallows of Meadow Harbor the sea is deep: too deep to wade, but
# from a dock the hero casts into it, and the fish of the sea bite there.
func test_fishing_off_the_docks() -> void:
	await _start_game(HARBOR, &"Docks")
	_remove_enemies()
	var room := game.room
	var shallow := Vector2(4.5 * T, 15.5 * T)
	var deep := Vector2(4.5 * T, 20.5 * T)
	var dock := Vector2(8.5 * T, 20.5 * T)
	var sea := room.is_water_at(shallow) and room.water_kind_at(shallow) == "sea"
	_check(sea, "the shallows by the harbor are the sea")
	_check(room.water_kind_at(deep) == "deep", "past them the water is deep")
	_check(room.is_solid_at(deep), "too deep to wade into")
	var walkway := not room.is_solid_at(dock) and not room.is_water_at(dock)
	_check(walkway, "a dock goes out over it")
	var hero := game.player
	hero.position = dock
	hero.facing = Vector2.RIGHT
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _frames(2)
	_check(FishingLine.try_cast(hero), "from the dock the hero casts into the deep water")
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	_check(fishing != null and fishing.water_kind == "deep", "the float lands in deep water")
	if fishing != null:
		for id: String in ["flounder", "red_crab"]:
			_check(_bites(fishing, id), "the fish of the sea bite in deep water: " + id)
		_check(not _bites(fishing, "brook_trout"), "trout of the ponds do not")
		_press_key(KEY_ESCAPE)
		await get_tree().create_timer(0.25).timeout
	_check(_find_actor("CaptainCorwin") is Villager, "Captain Corwin keeps the docks")
	await _stop_game()


# Out in the deep water the deep-sea fish bite, the fish of the sea only a
# third as often, and the starfin once the three deep fish are caught. Eight
# kinds in the fish log earn Captain Corwin's sturdy line (one more miss), and
# Tobin's shiny lure makes fish bite sooner and the rare ones more often.
func test_deep_sea_fish() -> void:
	await _start_game(HARBOR, &"Docks")
	_remove_enemies()
	var fishing := await _cast_off_the_dock()
	if fishing == null:
		await _stop_game()
		return
	for id: String in ["sea_bass", "lanternfish", "giant_tuna"]:
		_check(_bites(fishing, id), "deep-sea fish bite off the docks: " + id)
	fishing.water_kind = "sea"
	var flounders := Vector2i(_count_picks(fishing, "flounder"), 0)
	for water: String in ["sea", "fresh"]:
		fishing.water_kind = water
		_check(not _bites(fishing, "sea_bass"), "deep-sea fish stay out of the " + water)
	fishing.water_kind = "deep"
	flounders.y = _count_picks(fishing, "flounder")
	var fewer := flounders.y * 3 < flounders.x * 2
	_check(fewer, "sea fish bite less often in deep water %s" % flounders)
	var tunas := _count_picks(fishing, "giant_tuna")
	_check(not _bites(fishing, "starfin"), "the starfin does not bite at first")
	for id: String in ["sea_bass", "lanternfish", "giant_tuna", "minnow", "perch", "silver_eel"]:
		GameState.set_flag(StringName(FishingGame.CAUGHT_PREFIX + id))
	_check(_bites(fishing, "starfin"), "once the three deep fish are caught the starfin bites")
	var corwin := _find_actor("CaptainCorwin") as Villager
	var deal := corwin != null and "\n".join(corwin.current_lines()).contains("EIGHT KINDS")
	_check(deal, "Captain Corwin offers his line for eight kinds of fish")
	GameState.set_flag(&"caught_flounder")
	_check(not GameState.has_flag(Items.FISH_LOG_FLAG), "seven kinds are not enough")
	await _hook_fish(fishing, FishBag.fish_data(&"red_crab"))
	await _reel_in(fishing)
	_check(
		GameState.has_flag(Items.FISH_LOG_FLAG), "the eighth kind landed makes a seasoned angler"
	)
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.25).timeout
	var plain_drain := FishingGame.drain_rate()
	_check(plain_drain == FishingGame.DRAIN_RATE, "a plain line drains at the usual speed")
	if corwin != null:
		corwin.start_talking()
		await _close_dialogue()
		_check(GameState.has_item(Items.STURDY_LINE), "Captain Corwin hands over his sturdy line")
		var story := "\n".join(corwin.current_lines()).contains("STARFIN")
		_check(story, "and then tells of the starfin")
		var line_done := bool(_quest_entry("line").get("done", false))
		_check(line_done, "the QUESTS page ticks off Corwin's line")
		corwin.start_talking()
		await _close_dialogue()
		var tale := str(_quest_entry("starfin").get("text", ""))
		_check(tale.contains("STARFIN MAY RISE"), "his tale starts the starfin quest: " + tale)
	_check(FishingGame.drain_rate() < plain_drain, "the sturdy line drains more slowly")
	await _test_shiny_lure(tunas)


# Puts the hero on the end of a dock at Meadow Harbor with the rod and casts
# into the deep water. Returns the fishing game, or null.
func _cast_off_the_dock() -> FishingGame:
	var hero := game.player
	hero.position = Vector2(8.5 * T, 20.5 * T)
	hero.facing = Vector2.RIGHT
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _frames(2)
	FishingLine.try_cast(hero)
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	_check(fishing != null and fishing.water_kind == "deep", "the hero fishes the deep water")
	return fishing


# Tobin sells the shiny lure once, for 40 coins. With it the wait for a bite
# is shorter and a rare fish (tunas: how often a giant tuna bit without it)
# bites more often; the starfin can be landed, once.
func _test_shiny_lure(tunas: int) -> void:
	game.load_room(STORE, &"Door")
	await _frames(2)
	var lure := _find_actor("ShinyLure") as ShopItem
	_check(lure != null and lure.item_id == Items.SHINY_LURE, "Tobin sells a shiny lure")
	if lure == null:
		return
	GameState.coins = 40
	game.player.global_position = lure.global_position
	await _frames(3)
	var bought := GameState.has_item(Items.SHINY_LURE) and GameState.coins == 0
	_check(bought, "the shiny lure costs 40 coins")
	await _frames(2)
	_check(not is_instance_valid(lure), "and there is only one")
	game.load_room(HARBOR, &"Docks")
	await _frames(2)
	var fishing := await _cast_off_the_dock()
	if fishing == null:
		return
	var longest := 0.0
	for _i: int in 30:
		fishing.cast()
		longest = maxf(longest, fishing.time_left)
	var sooner := longest <= FishingGame.WAIT_MAX * FishingGame.LURE_WAIT + 0.01
	_check(sooner, "with the lure fish bite sooner (%.2f s at most)" % longest)
	await _hook_fish(fishing, FishBag.fish_data(&"starfin"))
	var harder := fishing.presses_needed() > FishingGame.RUN_PRESSES
	_check(harder, "the starfin's runs take more mashing (%d)" % fishing.presses_needed())
	await _reel_in(fishing)
	_check(FishingGame.has_caught("starfin"), "the starfin can be landed")
	_check(FishBag.value_of(&"starfin") == 150, "the starfin is worth 150 coins")
	_check(not _bites(fishing, "starfin"), "the starfin bites only once")
	var more := _count_picks(fishing, "giant_tuna")
	_check(more * 4 > tunas * 5, "with the lure giant tunas bite more often %s" % [[tunas, more]])
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.25).timeout
	await _stop_game()


# How often this fish is the one that bites, in 3000 tries.
func _count_picks(fishing: FishingGame, fish_id: String) -> int:
	var count := 0
	for _i: int in 3000:
		count += int(str(fishing.pick_fish().get("id", "")) == fish_id)
	return count


# Each day one kind of fish is the catch of the day: it sells for three times
# its worth, whoever buys fish names it, the BAG marks its box and the next
# day it is another fish.
func test_catch_of_the_day() -> void:
	await _start_game(STORE, &"Door")
	_remove_enemies()
	var today := FishBag.catch_of_the_day()
	var fish := FishBag.fish_data(today)
	var worth := FishBag.value_of(today)
	var fair := worth > 0 and not fish.has("needs")
	_check(fair, "the catch of the day is a fish worth coins (%s)" % today)
	_check(FishBag.price_of(today) == worth * 3, "it sells for three times its worth")
	var other := &"giant_tuna" if today != &"giant_tuna" else &"perch"
	_check(FishBag.price_of(other) == FishBag.value_of(other), "other fish sell for their worth")
	FishBag.add(today)
	FishBag.add(today)
	GameState.set_flag(StringName(FishingGame.CAUGHT_PREFIX + today))
	_press_key(KEY_TAB)
	await _frames(2)
	var bag := game.get_hero_screen()
	if bag != null:
		var badge := bag.get_page().get_node_or_null(^"DayBadge") as PixelText
		_check(badge != null and badge.visible, "the FISH page marks the catch of the day")
		bag.focus_id(today)
		_check(bag.tip_text().contains("CATCH OF THE DAY"), "and says so: " + bag.tip_text())
		_press_key(KEY_TAB)
		await get_tree().create_timer(0.25).timeout
	var tobin := _find_actor("TobinShopkeeper") as Villager
	GameState.coins = 0
	tobin.start_talking()
	var heard := await _hear_all()
	_check(GameState.coins == worth * 6, "two of them fetch %d coins" % GameState.coins)
	var named := heard.contains("CATCH OF THE DAY") and heard.contains(str(fish.get("name")))
	_check(named, "Tobin names the catch of the day")
	DayNight.wait_until_hour(DayNight.START_HOUR)
	_check(FishBag.catch_of_the_day() != today, "the next day it is another fish")
	await _stop_game()


# Reads every box of the dialogue shown now, closing it. Returns all of it.
func _hear_all() -> String:
	var heard := ""
	await get_tree().create_timer(DialogueBox.START_DELAY + 0.05).timeout
	for _i: int in 40:
		var box := game.get_dialogue_box()
		if not is_instance_valid(box):
			break
		heard += box.current_text() + "\n"
		box.advance()
		box.advance()
		await _frames(1)
	await get_tree().create_timer(0.2).timeout
	return heard


# What the QUESTS page shows for the quest with this id ({} while unknown).
func _quest_entry(quest_id: String) -> Dictionary:
	for quest: Dictionary in Journal.load_data().get("quests", []):
		if str(quest.get("id", "")) == quest_id:
			return Journal.entry_for(quest)
	return {}


# Marlow deals High or Low in the Salty Gull: the first talk tells the rules,
# then talking opens the game. A game costs 5 coins; a right guess makes the
# pot grow and taking it pays it; a wrong guess or a tie loses it; the last
# right guess takes the top pot by itself; leaving takes a pot already won.
func test_card_game() -> void:
	await _start_game(TAVERN, &"Door")
	_remove_enemies()
	var marlow := _find_actor("MarlowDealer") as CardDealer
	_check(marlow != null, "Marlow deals cards in the Salty Gull")
	if marlow == null:
		await _stop_game()
		return
	marlow.start_talking()
	await _close_dialogue()
	_check(marlow.get_game() == null, "the first talk tells the rules")
	marlow.start_talking()
	await _frames(2)
	var cards := marlow.get_game() as CardGame
	_check(cards != null and get_tree().paused, "then talking opens the card game")
	if cards == null:
		await _stop_game()
		return
	GameState.coins = 3
	cards.deal()
	_check(cards.state == CardGame.State.START, "without 5 coins there is no game")
	GameState.coins = 20
	cards.stacked = [5, 7, 2]
	cards.deal()
	var dealt := cards.state == CardGame.State.GUESS and cards.card == 5
	_check(dealt and GameState.coins == 15, "a game costs 5 coins and turns over a card")
	cards.take()
	_check(cards.state == CardGame.State.GUESS, "no pot to take before a right guess")
	cards.guess(true)
	_check(cards.right == 1 and cards.pot() == 8, "a right guess makes the pot 8 coins")
	cards.guess(false)
	_check(cards.pot() == 12, "and the next one 12")
	cards.take()
	var paid := cards.state == CardGame.State.WON and GameState.coins == 27
	_check(paid, "taking the pot pays it (%d coins)" % GameState.coins)
	cards.stacked = [4, 4]
	cards.press()
	cards.guess(true)
	var tie := cards.state == CardGame.State.LOST and GameState.coins == 22
	_check(tie, "the house wins ties: the pot is lost")
	cards.stacked = [1, 2, 3, 4, 5, 6, 7]
	cards.deal()
	for _i: int in CardGame.POTS.size() - 1:
		cards.guess(true)
	var top := cards.state == CardGame.State.WON and GameState.coins == 17 + 80
	_check(top, "six right guesses take the top pot of 80 coins (%d)" % GameState.coins)
	cards.stacked = [9, 1]
	cards.deal()
	cards.guess(false)
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.25).timeout
	var left := marlow.get_game() == null and not get_tree().paused
	_check(left and GameState.coins == 100, "leaving the table takes a pot already won")
	await _stop_game()
