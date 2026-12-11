extends GrappleTests
## Plays the real game without a window and checks the main features: moving,
## fighting, items, shops, rooms, doors, menus and games of chance, and that
## every room is wired up correctly.
##
## Run it with tools/godot_tests.sh (GitHub runs it after every push).
## Each test prints PASS or FAIL. The last line sums up; the exit code is 0
## only when every test passed.

const TITLE_SCENE := "res://src/main/main.tscn"
const VICTORY_SCENE := "res://src/ui/menus/victory_screen.tscn"
const ACTIONS := [
	&"move_left",
	&"move_right",
	&"move_up",
	&"move_down",
	&"jump",
	&"attack",
	&"shoot",
	&"dash",
	&"bomb",
	&"grapple",
]
## Island tiles that the sword cuts, and lava (atlas cells in islands_top.tres).
const TALL_GRASS_TILE := Vector2i(8, 5)
const BUSH_TILE := Vector2i(2, 5)
const LAVA_TILE := Vector2i(0, 3)
const CRYSTAL_SCENE: PackedScene = preload("res://src/entities/objects/crystal_barrier.tscn")
const WALL_SCENE: PackedScene = preload("res://src/entities/objects/cracked_wall.tscn")
const SPIKES_SCENE: PackedScene = preload("res://src/entities/objects/spikes.tscn")
## The tests save into these files, never into the player's own saves.
const TEST_SAVE_BASE := "user://test_save_game"

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run_all.call_deferred()


func _run_all() -> void:
	print("Game tests (tests/run_tests.tscn)")
	# The starting buttons (the player's own, in user://controls.cfg, stay).
	InputMap.load_from_project_settings()
	SaveSlots.base = TEST_SAVE_BASE
	SaveSlots.use(1)
	GameState.delete_save()
	# No rain, night, elites or scrap iron by themselves: no test meets them unasked.
	Weather.enabled = false
	DayNight.enabled = false
	Enemy.elites_appear = false
	Enemy.scrap_drops = false
	var tests: Array[Callable] = [
		test_rooms_are_wired_correctly,
		test_menus_and_screens_load,
		test_new_game_starts_in_sunhaven,
		test_hero_walks_and_dashes,
		test_chests_give_items,
		test_sword_and_mouse_aiming,
		test_sword_combos,
		test_fighting_moves,
		test_depth,
		test_creatures_animate,
		test_levels_and_character_screen,
		test_continue_a_saved_game,
		test_villagers_show_portraits,
		test_damage_numbers,
		test_items_page,
		test_hero_mode,
		test_boss_title_card,
		test_boss_falls_after_a_moment,
		test_bounty_board,
		test_rain_showers,
		test_elite_creatures,
		test_birds,
		test_feats,
		test_day_and_night,
		test_stargazer,
		test_home,
		test_farm,
		test_shade_panther,
		test_stray_dog,
		test_smithy,
		test_batting_orbs_back,
		test_trophy_shelf,
		test_shop_tips,
		test_tile_shading,
		test_old_saves_come_over,
		test_hero_wades_through_water,
		test_fishing_on_the_shore,
		test_fishing_anywhere,
		test_bag_screen,
		test_sunhaven_shops,
		test_boats_to_verdant_isle,
		test_jungle_temple,
		test_thornmaw,
		test_boats_to_coral_isle,
		test_tide_temple,
		test_king_pincer,
		test_boats_to_ember_isle,
		test_dash_over_lava,
		test_ember_temple,
		test_cinderhulk,
		test_boats_to_blackgale,
		test_cannons,
		test_fort_keys_and_wren,
		test_captain_vex,
		test_boat_to_the_eye,
		test_thalassor_scales_and_orbs,
		test_thalassor_strike,
		test_thalassor_storm,
		test_thalassor_falls,
		test_calm_eye,
		test_boat_to_the_ring,
		test_champion_trial,
		test_champion_trial_again,
		test_nerys_moonray_gift,
		test_dog_digs_a_piece,
		test_gunners_point,
		test_tobin_sells_a_piece,
		test_vex_chart,
		test_corsairs_hoard,
		test_grapple_pulls_to_posts,
		test_grapple_clinks_and_dazes,
		test_grapple_fetches_loot,
		test_grapple_islets,
		test_smugglers_grotto,
		test_long_chain,
		test_fishing_off_the_docks,
		test_deep_sea_fish,
		test_catch_of_the_day,
		test_card_game,
		test_casino,
		test_furniture_shop,
		test_wardrobe,
		test_decorating,
		test_pixel_text,
		test_exits_and_doors_lead_to_other_rooms,
		test_messages_stay_in_their_room,
		test_message_box_never_hides_the_hero,
		test_lava_hurts,
		test_crystals_and_cracked_walls,
		test_spikes_hurt,
		test_pause_stops_the_world,
		test_game_over_restarts_the_room,
	]
	for test: Callable in tests:
		await _run(test)
	GameState.delete_save()
	SaveSlots.base = SaveSlots.DEFAULT_BASE
	SaveSlots.use(1)
	print("GAME TESTS: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run(test: Callable) -> void:
	_failures.clear()
	await test.call()
	if game != null:
		await _stop_game()
	for action: StringName in ACTIONS:
		Input.action_release(action)
	get_tree().paused = false
	if _failures.is_empty():
		_passed += 1
		print("  PASS  " + str(test.get_method()))
	else:
		_failed += 1
		print("  FAIL  " + str(test.get_method()))
		for failure: String in _failures:
			print("        - " + failure)


# --- Tests ---------------------------------------------------------------


func test_rooms_are_wired_correctly() -> void:
	var checks := RoomChecks.new()
	for path: String in ROOMS:
		checks.check_room(path)
	checks.check_journal()
	checks.check_waystones()
	checks.check_fish()
	_failures.append_array(checks.failures)
	var pieces := checks.heart_pieces.size()
	var whole := pieces > 0 and pieces % GameState.PIECES_PER_HEART == 0
	_check(whole, "the pieces of heart make whole hearts (%d pieces)" % pieces)


func test_menus_and_screens_load() -> void:
	var title := (load(TITLE_SCENE) as PackedScene).instantiate()
	add_child(title)
	await _frames(2)
	var title_text := title.get_node(^"Title") as PixelText
	var project_name := str(ProjectSettings.get_setting("application/config/name"))
	_check(title_text.text == project_name, "the title screen shows the project name")
	var controls_text := (title.get_node(^"Controls") as PixelText).text
	_check(controls_text.contains("LEFT CLICK"), "the title names the mouse buttons")
	var choices := title.call(&"get_choices") as MenuList
	var lines := choices.ids()
	var expected := [&"new_game", &"options", &"controls", &"quit"]
	_check(lines == expected, "the title menu without a save")
	_press_key(KEY_DOWN)
	_check(choices.selected_id() == &"options", "down moves to the next line")
	_press_key(KEY_ENTER)
	var options := title.call(&"open_options") as OptionsMenu
	_check(options.get_parent() == title, "OPTIONS opens its page over the title")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(options), "Esc closes it again")
	_press_key(KEY_UP)
	var title_music := title.get(&"music") as AudioStream
	_check(title_music != null, "the title screen has music")
	_check(Sound.current_music() == title_music, "the title screen plays its music")
	_check_sounds()
	await _check_controls_menu(title.call(&"open_controls_menu") as ControlsMenu)
	await _check_story_intro(title)
	title.queue_free()
	await _check_story_ending()
	await _check_title_slots(TITLE_SCENE)
	var victory := (load(VICTORY_SCENE) as PackedScene).instantiate()
	add_child(victory)
	await _frames(2)
	_check(victory.get_node_or_null(^"Text") != null, "the victory screen has its text")
	var stats := (victory as VictoryScreen).stats_text()
	_check_completion(victory, stats)
	_check(PlayStats.time_text(65.5) == "1:05", "the time reads 1:05 for 65 seconds")
	_check(PlayStats.time_text(3725.0) == "1:02:05", "the time shows hours from an hour on")
	victory.queue_free()
	await _frames(1)


func test_new_game_starts_in_sunhaven() -> void:
	GameState.new_game()
	RoomManager.new_game()
	await _start_game(RoomManager.current_room_path, RoomManager.current_entry, false)
	_check(game.room.scene_file_path == SUNHAVEN, "a new game starts in Sunhaven")
	_check(GameState.health == 3 and GameState.max_health == 3, "the hero starts with 3 hearts")
	_check(not GameState.has_item(Items.SWORD), "the hero starts without the sword")
	_check(Sound.current_music() == game.room.music, "Sunhaven plays its music")
	var specks := game.room.get_node_or_null(^"Ambience") as Ambience
	_check(specks != null and specks.speck_count() > 0, "little lights drift over Sunhaven")
	_check(GameState.has_save(), "entering a room saves the game")
	# The welcome sign stands a few steps from the start.
	var sign := _find_actor("WelcomeSign") as Node2D
	_check(sign != null, "a welcome sign stands by the start")
	if sign != null:
		game.player.position = sign.position + Vector2(0, 14)
		await _frames(5)
		var message := game.get_hud().current_message()
		_check(message.contains("WELCOME"), 'the sign shows its message (got "%s")' % message)
	# Keeper Tamsin hands over the sword at the first talk.
	var tamsin := _find_actor("KeeperTamsin") as Villager
	_check(tamsin != null, "Keeper Tamsin waits by the lighthouse")
	if tamsin != null:
		tamsin.start_talking()
		await _close_dialogue()
		_check(GameState.has_item(Items.SWORD), "Tamsin hands Hydra a sword")
		_check(GameState.has_flag(&"tamsin_met"), "and remembers meeting the hero")
	# A piece of heart is counted and taken for good; the fourth adds a heart.
	var piece := _find_actor("HeartPiece") as HeartPiece
	_check(piece != null, "a piece of heart is hidden in Sunhaven")
	if piece == null:
		return
	var piece_id := piece.pickup_id
	game.player.position = piece.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.heart_pieces == 1, "walking into the piece of heart picks it up")
	_check(game.get_hud().current_message().contains("1 OF 4"), "the message counts the pieces")
	_check(GameState.has_flag(piece_id), "the piece of heart is taken for good")
	GameState.give_item(Items.HEART_PIECE, 3, false)
	_check(GameState.max_health == 4, "four pieces of heart give one more heart")
	_check(GameState.heart_pieces == 0, "the count starts again after four pieces")


func test_hero_walks_and_dashes() -> void:
	await _start_game(SUNHAVEN, &"Start")
	var start := game.player.position
	Input.action_press(&"move_right")
	await _frames(20)
	Input.action_release(&"move_right")
	var moved := game.player.position.x - start.x
	_check(moved > 10.0, "holding right moves the hero right (moved %.1f px)" % moved)
	_check(game.player.facing == Vector2.RIGHT, "the hero faces right after walking right")
	Input.action_press(&"move_up")
	await _frames(10)
	Input.action_release(&"move_up")
	_check(game.player.facing == Vector2.UP, "the hero faces up after walking up")
	# Bushes (like the other solid decoration tiles) stop the hero. This one
	# stands on the open grass north of the cottage, in tile (21, 7); the hero
	# walks at its middle, so there is no corner to slide around.
	game.player.position = Vector2(20.2 * T, 7.7 * T)
	game.player.velocity = Vector2.ZERO
	await _frames(10)
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	var x := game.player.position.x
	_check(x > 20.2 * T + 8, "the hero walks up to the bush (x = %.1f)" % x)
	_check(x < 21 * T - 2, "the bush stops the hero (x = %.1f)" % x)
	# Dashing: a quick burst of speed, much farther than walking in that time.
	game.player.position = game.room.get_entry_position(&"Start")
	await _frames(20)
	var dash_start := game.player.position.x
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	var dashing := await _wait_until(func() -> bool: return game.player.is_dashing(), 10)
	Input.action_release(&"dash")
	await _frames(12)
	Input.action_release(&"move_right")
	var dashed := game.player.position.x - dash_start
	_check(dashing, "pressing dash starts a dash")
	_check(dashed > 50.0, "a dash covers ground quickly (moved %.1f px)" % dashed)
	# The OK button (once the jump of the side-view rooms) dashes too.
	await _frames(40)
	Input.action_press(&"jump")
	dashing = await _wait_until(func() -> bool: return game.player.is_dashing(), 10)
	Input.action_release(&"jump")
	_check(dashing, "the OK button dashes")
	# Corner sliding: walking up into the corner of that bush, overlapping it
	# by a few pixels, slides the hero around it and on past it.
	await _frames(30)
	game.player.position = Vector2(21 * T, 8.4 * T)
	await _frames(1)
	Input.action_press(&"move_up")
	await _frames(50)
	Input.action_release(&"move_up")
	var y := game.player.position.y
	_check(y < 7 * T + 6, "walking into the corner of a bush slides around it (y = %.1f)" % y)
	game.player.position = Vector2(24.5 * T, 7.5 * T)
	await _check_diagonals()


func test_chests_give_items() -> void:
	await _start_game(PALM_SHORE, &"Town")
	_remove_enemies()
	var chest := _find_actor("KeyChest") as Chest
	_check(chest != null and not chest.opened, "Palm Shore has a closed chest")
	if chest == null:
		return
	# Start just below the chest and walk up into it, as a player would.
	game.player.position = chest.position + Vector2(0, 24)
	await _frames(1)
	Input.action_press(&"move_up")
	var opened := await _wait_until(func() -> bool: return chest.opened, 60)
	Input.action_release(&"move_up")
	_check(opened, "walking into the chest opens it")
	_check(GameState.keys == 1, "the chest on the clifftop holds a key")
	_check(game.get_hud().current_message().contains("KEY"), "a message names the key")
	# The cottage: one chest holds a key, one holds coins.
	await _stop_game()
	await _start_game(COTTAGE, &"Door", false)
	for chest_node: Node in game.room.get_node(^"Actors").get_children():
		if chest_node is Chest:
			(chest_node as Chest).open()
	await _frames(1)
	_check(GameState.keys == 2 and GameState.coins == 10, "the cottage chests: a key, 10 coins")
	# Tobin's store in Sunhaven sells potions.
	await _stop_game()
	await _start_game(STORE, &"Door", false)
	var shop := _find_actor("Potion") as ShopItem
	_check(shop != null, "Tobin's store sells potions")
	if shop == null:
		return
	game.player.position = shop.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.potions == 0, "10 coins are not enough for a potion")
	_check(game.get_hud().current_message().contains("COSTS"), "the price is shown")
	GameState.add_coins(15)
	game.player.position = shop.position + Vector2(0, 60)
	await _frames(3)
	game.player.position = shop.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.potions == 1, "with 25 coins the hero buys a potion")
	_check(GameState.coins == 5, "the potion costs 20 coins (coins: %d)" % GameState.coins)
	# Hedda sells the Golden Edge at the forge in Sunhaven, once, for 50
	# coins. (The time played and the foes defeated are set first, so the save
	# after the purchase holds them.)
	GameState.play_time = 3725.0
	GameState.foes_defeated = 7
	GameState.heart_pieces = 2
	GameState.add_coins(50)
	await _stop_game()
	await _start_game(SUNHAVEN, &"Start", false)
	game.player.position = (_find_actor("GoldenEdge") as Node2D).position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.has_item(Items.SWORD_UPGRADE), "50 coins buy the Golden Edge")
	_check(GameState.has_flag(&"cottage_golden_edge"), "the Golden Edge is sold only once")
	# Everything found is saved: forget it all, then CONTINUE brings it back.
	await _stop_game()
	GameState.new_game()
	RoomManager.new_game()
	_check(GameState.load_game(), "the saved game loads")
	_check(GameState.keys == 2 and GameState.heart_pieces == 2, "it remembers keys, heart pieces")
	_check(GameState.potions == 1 and GameState.coins == 5, "it remembers coins and potions")
	_check(GameState.has_item(Items.SWORD_UPGRADE), "it remembers the Golden Edge")
	_check(GameState.play_time >= 3725.0 and GameState.foes_defeated == 7, "it remembers the stats")
	_check(GameState.has_flag(&"shore_key"), "it remembers opened chests")
	_check(RoomManager.current_room_path == SUNHAVEN, "it continues in the room saved last")
	await _start_game(RoomManager.current_room_path, RoomManager.current_entry, false)
	_check(game.room.scene_file_path == SUNHAVEN, "CONTINUE starts in that room")
	await _stop_game()
	await _check_shield(SUNHAVEN, &"Start")


func test_sword_and_mouse_aiming() -> void:
	await _start_game(SUNHAVEN, &"Start")
	GameState.give_item(Items.SWORD)
	var crab := CRAB_SCENE.instantiate() as Enemy
	crab.max_health = 1
	crab.heart_drop_chance = 0.0
	crab.position = game.player.position + Vector2(18, 0)
	game.room.add_actor(crab)
	game.player.facing = Vector2.RIGHT
	await _frames(1)
	game.player.start_attack()
	# Wait on the enemy's id number, not the enemy itself: a lambda that holds
	# a node prints an engine error once that node is freed.
	var crab_id := crab.get_instance_id()
	var gone := await _wait_until(func() -> bool: return not is_instance_id_valid(crab_id), 60)
	_check(gone, "one sword hit defeats an enemy with one heart")
	_check(GameState.foes_defeated == 1, "foes defeated: %d" % GameState.foes_defeated)
	# Mouse aiming: a click swings towards the mouse pointer, here at an enemy
	# on the left of the hero, who faces right.
	await _frames(20)
	crab = CRAB_SCENE.instantiate() as Enemy
	crab.max_health = 1
	crab.heart_drop_chance = 0.0
	crab.position = game.player.position + Vector2(-18, 0)
	game.room.add_actor(crab)
	await _frames(1)
	game.player.attack_towards(crab.global_position + Vector2(0, -20))
	_check(game.player.facing == Vector2.LEFT, "a swing aimed to the left faces left")
	crab_id = crab.get_instance_id()
	gone = await _wait_until(func() -> bool: return not is_instance_id_valid(crab_id), 60)
	_check(gone, "a swing aimed at an enemy defeats it")
	# The bow aims exactly at the mouse pointer, at any angle: a steep shot up
	# and to the right, then a shallow one to the left.
	GameState.give_item(Items.BOW)
	for target: Vector2 in [Vector2(100, -130), Vector2(-200, -60)]:
		var spot := game.player.global_position + target
		var start := game.player.global_position + Vector2(0, -42)
		game.player.shoot_towards(spot)
		var arrow := _newest_arrow()
		_check(arrow != null, "a shot aimed with the mouse fires an arrow")
		if arrow != null:
			var aim := arrow.direction
			_check(aim.is_equal_approx((spot - start).normalized()), "it flies at the pointer")
			_check(_arrow_picture_matches(arrow), "its picture points that way (%s)" % aim)
		await _frames(20)
	_check(game.player.facing == Vector2.LEFT, "a shot to the left turns the hero left")
	# Spin attack: hold the sword button through a swing until the charge is
	# full, then let go. Enemies with two hearts on both sides fall.
	_lots_of_hearts()
	await _frames(30)
	game.player.position = Vector2(600, 400)
	var ids: Array[int] = []
	for side: float in [-1.0, 1.0]:
		var foe := CRAB_SCENE.instantiate() as Enemy
		foe.max_health = 2
		foe.heart_drop_chance = 0.0
		foe.coin_drop_chance = 0.0
		foe.position = game.player.position + Vector2(side * 36.0, 0.0)
		game.room.add_actor(foe)
		foe.set_physics_process(false)
		ids.append(foe.get_instance_id())
	await _frames(1)
	Input.action_press(&"attack")
	var ready := await _wait_until(func() -> bool: return game.player.is_spin_ready(), 120)
	_check(ready, "holding the sword button after a swing charges a spin attack")
	Input.action_release(&"attack")
	await _frames(20)
	var left := 0
	for id: int in ids:
		if is_instance_id_valid(id):
			left += 1
	_check(left == 0, "the spin attack hits enemies on both sides (%d left)" % left)
	_check(not game.player.is_charging(), "letting go ends the charge")
	# With the Golden Edge one swing takes two hearts.
	GameState.give_item(Items.SWORD_UPGRADE, 1, false)
	await _frames(20)
	var tough := CRAB_SCENE.instantiate() as Enemy
	tough.max_health = 2
	tough.heart_drop_chance = 0.0
	tough.position = game.player.position + Vector2(18, 0)
	game.room.add_actor(tough)
	game.player.facing = Vector2.RIGHT
	await _frames(1)
	game.player.start_attack()
	var tough_id := tough.get_instance_id()
	gone = await _wait_until(func() -> bool: return not is_instance_id_valid(tough_id), 60)
	_check(gone, "with the Golden Edge one swing takes two hearts")
	# A swing cuts tall grass in front of the hero; a spin also cuts a bush
	# beside the hero. Both turn into plain grass.
	await _frames(20)
	var tiles := game.room.tiles
	var spot := game.player.global_position
	var front := tiles.local_to_map(tiles.to_local(spot + Vector2(24, -8)))
	var beside := tiles.local_to_map(tiles.to_local(spot + Vector2(-36, -8)))
	tiles.set_cell(front, 0, TALL_GRASS_TILE)
	tiles.set_cell(beside, 0, BUSH_TILE)
	game.player.facing = Vector2.RIGHT
	game.player.start_attack()
	_check(tiles.get_cell_atlas_coords(front) == Room.CUT_PLANT_TILE, "a swing cuts tall grass")
	_check(tiles.get_cell_atlas_coords(beside) == BUSH_TILE, "a swing cuts only in front")
	await _frames(20)
	game.player.spin_attack()
	_check(tiles.get_cell_atlas_coords(beside) == Room.CUT_PLANT_TILE, "a spin cuts a bush")
	await _check_shield_bearer()
	await _check_diver()
	await _check_pot()
	await _check_gore()


func test_exits_and_doors_lead_to_other_rooms() -> void:
	await _start_game(SUNHAVEN, &"Start")
	game.player.position = Vector2(71 * T + 8, 17.5 * T)
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == PALM_SHORE and not game.is_busy()
	)
	_check(arrived, "the east road out of Sunhaven leads to Palm Shore")
	if arrived:
		var entry := game.room.get_entry_position(&"Town")
		_check(game.player.position.distance_to(entry) < 2.0, "the hero arrives at the Town entry")
		_check(RoomManager.current_room_path == PALM_SHORE, "RoomManager knows the new room")
	# The cottage door is open: walking into it leads inside.
	await _stop_game()
	await _start_game(SUNHAVEN, &"Cottage")
	Input.action_press(&"move_up")
	var inside := await _wait_until(
		func() -> bool: return game.room.scene_file_path == COTTAGE and not game.is_busy(), 200
	)
	Input.action_release(&"move_up")
	_check(inside, "the cottage door leads into the cottage")
	# The storehouse is locked until the hero has a key.
	game.load_room(SUNHAVEN, &"Storehouse")
	await _frames(2)
	Input.action_press(&"move_up")
	await _frames(40)
	_check(game.room.scene_file_path == SUNHAVEN, "the locked storehouse stays shut without a key")
	_check(game.get_hud().current_message().contains("LOCKED"), "a message says it is locked")
	Input.action_release(&"move_up")
	GameState.give_item(Items.KEY, 1, false)
	game.player.position = game.room.get_entry_position(&"Storehouse")
	await _frames(2)
	Input.action_press(&"move_up")
	inside = await _wait_until(
		func() -> bool: return game.room.scene_file_path == STOREHOUSE and not game.is_busy(), 200
	)
	Input.action_release(&"move_up")
	_check(inside, "with a key the storehouse door opens and leads inside")
	_check(GameState.keys == 0, "opening the door uses up the key")
	_check(GameState.has_flag(&"sunhaven_storehouse_door"), "the opened door is remembered")
	# Inside: a heart container chest, and the way back out at the bottom.
	for chest_node: Node in game.room.get_node(^"Actors").get_children():
		var chest := chest_node as Chest
		if chest != null and chest.item_id == Items.HEART_CONTAINER:
			chest.open()
	_check(GameState.max_health == 4, "the storehouse chest holds a heart container")
	Input.action_press(&"move_down")
	var back := await _wait_until(
		func() -> bool: return game.room.scene_file_path == SUNHAVEN and not game.is_busy(), 200
	)
	Input.action_release(&"move_down")
	_check(back, "walking out of the storehouse leads back to Sunhaven")


func test_messages_stay_in_their_room() -> void:
	await _start_game(SUNHAVEN, &"Start")
	GameState.show_message("A MESSAGE FROM SUNHAVEN")
	game.load_room(PALM_SHORE, &"Town")
	await _frames(2)
	var message := game.get_hud().current_message()
	_check(message == "", 'a message is cleared in the next room (got "%s")' % message)
	# Villagers: the sword button next to one starts a conversation.
	game.load_room(SUNHAVEN, &"Start")
	await _frames(2)
	var guard := _find_actor("GuardOswin") as Villager
	_check(guard != null, "Guard Oswin keeps watch in Sunhaven")
	if guard == null:
		return
	game.player.position = guard.position + Vector2(0, 30)
	await _frames(2)
	_check((guard.get_node(^"Prompt") as PixelText).visible, "a hint shows next to a villager")
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	var box := game.get_dialogue_box()
	_check(box != null, "the sword button next to a villager talks")
	if box == null:
		return
	_check(get_tree().paused, "the world waits while someone talks")
	_check(box.current_text().contains("HYDRA"), "the guard says the first line")
	await get_tree().create_timer(DialogueBox.START_DELAY + 0.05).timeout
	_press_key(KEY_ENTER)
	_check(box.is_line_complete(), "Enter shows the whole line at once")
	for _i: int in guard.current_lines().size() * 2:
		if is_instance_valid(box):
			_press_key(KEY_ENTER)
	await get_tree().create_timer(0.2).timeout
	_check(not is_instance_valid(box), "the box closes after the last line")
	_check(not get_tree().paused, "the world goes on after talking")
	GameState.give_item(Items.BOW, 1, false)
	_check(guard.current_lines()[0].contains("A BOW"), "the guard says more once the bow is found")
	await _stop_game()
	await _check_seer()


func test_message_box_never_hides_the_hero() -> void:
	await _start_game(SUNHAVEN, &"Start")
	_remove_enemies()
	var hud := game.get_hud()
	GameState.show_message("HELLO")
	await _frames(2)
	_check(not hud.is_message_at_top(), "high on the screen, the message box is at the bottom")
	# The sand at the bottom of the town: the camera stops at the room's edge,
	# so the hero stands low on the screen.
	game.player.position = Vector2(58.5 * T, 34.5 * T)
	var moved_up := await _wait_until(func() -> bool: return hud.is_message_at_top(), 30)
	_check(moved_up, "low on the screen, the message box moves to the top")
	game.player.position = game.room.get_entry_position(&"Start")
	var moved_down := await _wait_until(func() -> bool: return not hud.is_message_at_top(), 30)
	_check(moved_down, "high on the screen again, the message box moves back down")


# Lava hurts. Ember Isle has the real thing; here a patch of it is laid on
# the open grass of Sunhaven.
func test_lava_hurts() -> void:
	await _start_game(SUNHAVEN, &"Start")
	_remove_enemies()
	var tiles := game.room.tiles
	var spot := Vector2(14.5 * T, 15.5 * T)
	tiles.set_cell(tiles.local_to_map(tiles.to_local(spot)), 0, LAVA_TILE)
	_check(game.room.is_hazard_at(spot), "a lava tile is a hazard")
	game.player.position = spot + Vector2(0, 6)
	await _frames(3)
	_check(
		GameState.health == 2, "stepping into lava costs a heart (hearts: %d)" % GameState.health
	)
	_check(game.player.is_invincible(), "the hero blinks (cannot be hurt) right after a hit")


# Crystals stop a sword but shatter under an arrow; a cracked wall shrugs off
# a sword but breaks in a bomb's blast, which also hurts a hero standing too
# close. (The temples have the real ones; these are set down in Sunhaven.)
func test_crystals_and_cracked_walls() -> void:
	await _start_game(SUNHAVEN, &"Start")
	_lots_of_hearts()
	_remove_enemies()
	game.player.position = Vector2(10 * T, 18 * T)
	var crystal := CRYSTAL_SCENE.instantiate() as CrystalBarrier
	crystal.barrier_id = &"test_crystal"
	crystal.position = game.player.position + Vector2(96, 0)
	game.room.add_actor(crystal)
	await _frames(2)
	crystal.take_hit(1, crystal.position, &"sword")
	await _frames(2)
	_check(is_instance_valid(crystal), "a sword does not break a crystal")
	_check(game.get_hud().current_message().contains("TOO HARD"), "hitting a crystal gives a hint")
	GameState.give_item(Items.BOW)
	game.player.facing = Vector2.RIGHT
	await _frames(2)
	game.player.shoot_arrow(Vector2.RIGHT)
	await _frames(40)
	_check(GameState.has_flag(&"test_crystal"), "an arrow shatters the crystal")
	var wall := WALL_SCENE.instantiate() as CrackedWall
	wall.wall_id = &"test_wall"
	wall.position = game.player.position + Vector2(0, -96)
	game.room.add_actor(wall)
	await _frames(2)
	_check(game.player.place_bomb() == null, "without bombs no bomb is set down")
	wall.take_hit(1, wall.position, &"sword")
	_check(game.get_hud().current_message().contains("CRACKS"), "a sword hit gives a hint")
	GameState.give_item(Items.BOMBS, 2, false)
	game.player.position = wall.position + Vector2(0, 30)
	game.player.facing = Vector2.UP
	# Past the short wait after the first (empty) try.
	await _frames(40)
	Input.action_press(&"bomb")
	await _frames(2)
	Input.action_release(&"bomb")
	_check(GameState.bombs == 1, "the bomb button sets a bomb down and uses it up")
	var bomb := get_tree().get_first_node_in_group(&"bombs") as Bomb
	_check(bomb != null and bomb.position.y > wall.position.y, "the bomb lies in front of the wall")
	game.player.position = wall.position + Vector2(170, 60)
	var hearts := GameState.health
	# A weak reference: a freed wall cannot be used in a check, but this can.
	var wall_ref: WeakRef = weakref(wall)
	var broken := await _wait_until(func() -> bool: return wall_ref.get_ref() == null, 240)
	_check(broken, "the blast breaks the cracked wall")
	_check(GameState.has_flag(&"test_wall"), "the broken wall is remembered")
	_check(GameState.health == hearts, "a hero who stepped back is not hurt")
	await _frames(70)
	var close_ref: WeakRef = weakref(game.player.place_bomb())
	_check(close_ref.get_ref() != null, "a second bomb is set down")
	await _wait_until(func() -> bool: return close_ref.get_ref() == null, 240)
	_check(GameState.health == hearts - 1, "a hero standing next to a bomb loses a heart")


func test_spikes_hurt() -> void:
	await _start_game(SUNHAVEN, &"Start")
	_remove_enemies()
	var spikes := SPIKES_SCENE.instantiate() as HarmfulArea
	spikes.position = game.player.position + Vector2(64, 0)
	game.room.add_actor(spikes)
	await _frames(2)
	Input.action_press(&"move_right")
	var hurt := await _wait_until(func() -> bool: return GameState.health < 3, 120)
	Input.action_release(&"move_right")
	_check(hurt, "walking into metal spikes costs a heart")


func test_pause_stops_the_world() -> void:
	await _start_game(SUNHAVEN, &"Start")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	var pause_menu := game.get_pause_menu()
	_check(get_tree().paused, "Esc pauses the game")
	_check(pause_menu != null, "the pause menu opens")
	if pause_menu == null:
		return
	var choices := pause_menu.get_choices()
	var shaking := Settings.screen_shake
	for _i: int in choices.ids().find(&"options"):
		_press_key(KEY_DOWN)
	_press_key(KEY_ENTER)
	var options := pause_menu.open_options()
	_check(options.get_parent() == pause_menu, "Enter on OPTIONS opens its page")
	await _check_options_page(options)
	# Down to CONTROLS and Enter opens the Controls menu; Esc closes it.
	_press_key(KEY_DOWN)
	_check(choices.selected_id() == &"controls", "down reaches CONTROLS")
	# The map shows Sunhaven, where the hero is, and a ? for Palm Shore.
	var world_map := pause_menu.open_map()
	_check(world_map.current_place() == "sunhaven", "the map marks Sunhaven as here")
	var marks := world_map.goal_marks()
	_check(marks.get("sunhaven", "") == "main", "the map marks the main quest's place %s" % marks)
	_check(world_map.is_shown("sunhaven"), "the map shows Sunhaven as visited")
	_check(world_map.is_unknown("shore"), "the map shows a ? for Palm Shore")
	_check_map_tips(world_map)
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(world_map), "Esc closes the map")
	await _check_journal(pause_menu)
	await _check_long_quest_list(pause_menu)
	await _check_bestiary(pause_menu)
	_press_key(KEY_ENTER)
	var controls := pause_menu.open_controls_menu()
	_check(controls.get_parent() == pause_menu, "Enter opens the Controls menu")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(controls), "Esc closes the Controls menu")
	_check(get_tree().paused, "the game stays paused under the Controls menu")
	var before := game.player.position
	var clock := GameState.play_time
	Input.action_press(&"move_right")
	await _frames(10)
	Input.action_release(&"move_right")
	_check(game.player.position == before, "the hero cannot move while paused")
	_check(GameState.play_time == clock, "the clock for the time played stops in the menu")
	_press_key(KEY_ESCAPE)
	await _frames(3)
	_check(not get_tree().paused, "Esc again continues the game")
	_check(GameState.play_time > clock, "the clock runs again after the menu")
	_check(game.get_pause_menu() == null, "the pause menu closes")
	# With screen shake off, nothing shakes the camera.
	Settings.screen_shake = false
	game.player.shake_camera(8.0, 0.5)
	await _frames(3)
	var camera := game.player.get_node(^"Camera2D") as Camera2D
	_check(camera.offset == Vector2.ZERO, "with screen shake off the screen keeps still")
	Settings.screen_shake = shaking
	# With FLASHING off, the hero is see-through instead of blinking after a hit.
	var flashing := Settings.flashing
	Settings.flashing = false
	game.player.protect(1.0)
	var sprite := game.player.get_node(^"Sprite") as AnimatedSprite2D
	var steady := true
	for _i: int in 8:
		await _frames(1)
		steady = steady and sprite.visible and sprite.modulate.a < 1.0
	_check(steady, "with flashing off the hero is see-through, not blinking, after a hit")
	Settings.flashing = flashing
	# SAVE AND QUIT saves (the tests stay in this scene instead of the title).
	GameState.delete_save()
	game.toggle_pause()
	game.get_pause_menu().get_choices().select(&"quit")
	_press_key(KEY_ENTER)
	await _frames(1)
	_check(GameState.has_save(), "SAVE AND QUIT saves the game")
	_check(not get_tree().paused, "SAVE AND QUIT leaves the pause")
	await _stop_game()
	await _check_waystones()


func test_game_over_restarts_the_room() -> void:
	await _start_game(SUNHAVEN, &"Start")
	# A potion saves the hero once: losing the last heart refills them all.
	GameState.give_item(Items.POTION, 1, false)
	GameState.damage(GameState.health)
	await _frames(2)
	_check(GameState.health == GameState.max_health, "a potion refills every heart")
	_check(GameState.potions == 0, "the potion is used up")
	_check(not game.player.is_dead(), "the potion keeps the hero alive")
	# Without a potion, losing the last heart ends the game.
	var bar := game.get_hud().get_node(^"Bar") as HudBar
	_check(not bar.is_warning(), "no low-heart warning with full hearts")
	GameState.damage(GameState.health - 1)
	_check(bar.is_warning(), "the last heart blinks and beeps")
	var old_player := game.player
	var old_id := old_player.get_instance_id()
	old_player.take_damage(1, old_player.position + Vector2(10, 0))
	await _frames(2)
	_check(GameState.health == 0, "the last heart is gone")
	_check(old_player.is_dead(), "the hero stops at zero hearts")
	_check(game.get_hud().current_big_text() == "GAME OVER", "GAME OVER is shown")
	var back := await _wait_until(
		func() -> bool: return game.player.get_instance_id() != old_id and not game.is_busy()
	)
	_check(back, "the room starts again after GAME OVER")
	_check(GameState.health == GameState.max_health, "the hero is back with full hearts")
	_check(not game.player.is_dead(), "the new hero can move")
	_check(Sound.current_music() == game.room.music, "the music starts again after GAME OVER")
