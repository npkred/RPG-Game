extends Node
## Plays the real game without a window and checks the main features: moving,
## dashing, sliding around corners, mouse aiming, chests and their items, the
## shop, potions, the sword, the bow, room exits, house doors and locks, lava,
## spikes, water, cave platforming, the boss, game over, pausing, the Controls
## menu, and that every room is wired up correctly.
##
## Run it with tools/godot_tests.sh (GitHub runs it after every push).
## Each test prints PASS or FAIL. The last line sums up; the exit code is 0
## only when every test passed.

const GAME_SCENE: PackedScene = preload("res://src/main/game.tscn")
const WALKER_SCENE: PackedScene = preload("res://src/entities/enemies/alien_walker.tscn")
const TITLE_SCENE := "res://src/main/main.tscn"
const VICTORY_SCENE := "res://src/ui/menus/victory_screen.tscn"
const VILLAGE := "res://src/world/overworld/village_top.tscn"
const FIELDS := "res://src/world/overworld/fields_top.tscn"
const CAVE := "res://src/world/caves/cave_01_shaft_side.tscn"
const LAIR := "res://src/world/dungeons/dungeon_01_lair_top.tscn"
const COTTAGE := "res://src/world/interiors/house_01_cottage_top.tscn"
const STOREHOUSE := "res://src/world/interiors/house_02_storehouse_top.tscn"
const BEACH := "res://src/world/overworld/beach_top.tscn"
const GROTTO := "res://src/world/caves/cave_02_grotto_side.tscn"
## Every room of the game. Add new rooms here so they get checked too.
const ROOMS := [VILLAGE, FIELDS, CAVE, LAIR, COTTAGE, STOREHOUSE, BEACH, GROTTO]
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
]
## Frames to wait at most for something to happen (60 frames = 1 second).
const TIMEOUT_FRAMES := 600
## Size of one tile in pixels. Positions below are written in tiles.
const T := 32
## Device number of the keyboard, for made-up key presses.
const KEYBOARD := 16
## The tests save into this file, never into the player's own save.
const TEST_SAVE_PATH := "user://test_save_game.cfg"

var game: Game = null
var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _victory_seen: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run_all.call_deferred()


func _run_all() -> void:
	print("Game tests (tests/run_tests.tscn)")
	# The starting buttons, even if the player changed theirs (their saved
	# choices in user://controls.cfg stay as they are).
	InputMap.load_from_project_settings()
	GameState.save_path = TEST_SAVE_PATH
	GameState.delete_save()
	var tests: Array[Callable] = [
		test_rooms_are_wired_correctly,
		test_menus_and_screens_load,
		test_new_game_starts_in_the_village,
		test_hero_walks_in_top_down_rooms,
		test_chests_give_items,
		test_sword_and_mouse_aiming,
		test_exits_and_doors_lead_to_other_rooms,
		test_messages_stay_in_their_room,
		test_message_box_never_hides_the_hero,
		test_lava_hurts_in_top_down_rooms,
		test_hero_wades_through_water,
		test_crystals_and_cracked_walls,
		test_cave_has_gravity_and_jumping,
		test_planks_can_be_jumped_through,
		test_cave_chest_gives_the_bow,
		test_lava_hurts_in_side_view_rooms,
		test_spikes_hurt,
		test_pause_stops_the_world,
		test_game_over_restarts_the_room,
		test_beating_the_boss_reaches_victory,
	]
	for test: Callable in tests:
		await _run(test)
	GameState.delete_save()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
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
	for path: String in ROOMS:
		var room := (load(path) as PackedScene).instantiate() as Room
		_check(room != null, path + ": the top node must use src/world/room.gd")
		if room == null:
			continue
		_check(room.music != null, path + ": has a music track")
		var tiles := room.get_node(^"Tiles") as TileMapLayer
		var entries := room.get_node(^"Entries").get_children()
		_check(not entries.is_empty(), path + ": has no entry points")
		for marker: Node in entries:
			var spot := (marker as Node2D).position + Vector2(0, -3)
			_check(
				not _is_solid(tiles, spot), "%s: entry %s is inside a wall" % [path, marker.name]
			)
			if room.side_view:
				var has_floor := _is_solid(tiles, spot + Vector2(0, 8))
				_check(has_floor, "%s: entry %s has no floor under it" % [path, marker.name])
		for node: Node in room.get_node(^"Exits").get_children():
			var room_exit := node as RoomExit
			_check(
				room_exit != null, "%s: %s under Exits must use room_exit.gd" % [path, node.name]
			)
			if room_exit != null:
				_check_exit(path, room_exit, entries)
		for node: Node in room.get_node(^"Actors").get_children():
			if node is House:
				_check_door(path, node as House)
			var villager := node as Villager
			if villager != null:
				var who := "%s: villager %s" % [path, villager.name]
				_check(villager.picture != null, who + " has a picture")
				_check(not villager.talk.is_empty(), who + " has something to say")
				var spot := villager.position + Vector2(0, -3)
				_check(not _is_solid(tiles, spot), who + " stands inside a wall")
			var wall := node as CrackedWall
			if wall != null:
				var what := "%s: cracked wall %s" % [path, wall.name]
				_check(wall.wall_id != &"", what + " has a Wall Id")
				_check(wall.picture != null, what + " has a picture")
		room.free()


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
	_check(lines == [&"new_game", &"controls", &"quit"], "the title menu without a save")
	_press_key(KEY_DOWN)
	_check(choices.selected_id() == &"controls", "down moves to the next line")
	_press_key(KEY_UP)
	var title_music := title.get(&"music") as AudioStream
	_check(title_music != null, "the title screen has music")
	_check(Sound.current_music() == title_music, "the title screen plays its music")
	_check_sounds()
	await _check_controls_menu(title.call(&"open_controls_menu") as ControlsMenu)
	title.queue_free()
	# With a saved adventure, CONTINUE comes first and NEW GAME asks twice.
	GameState.save_game()
	title = (load(TITLE_SCENE) as PackedScene).instantiate()
	add_child(title)
	await _frames(2)
	choices = title.call(&"get_choices") as MenuList
	_check(choices.ids().front() == &"continue", "the title offers CONTINUE after a save")
	_check(choices.selected_id() == &"continue", "CONTINUE is chosen at first")
	title.call(&"choose", &"new_game")
	var status := (title.get_node(^"Status") as PixelText).text
	_check(status.contains("AGAIN"), "NEW GAME over a save asks to be picked again")
	title.queue_free()
	GameState.delete_save()
	var victory := (load(VICTORY_SCENE) as PackedScene).instantiate()
	add_child(victory)
	await _frames(2)
	_check(victory.get_node_or_null(^"Text") != null, "the victory screen has its text")
	victory.queue_free()
	await _frames(1)


func test_new_game_starts_in_the_village() -> void:
	GameState.new_game()
	RoomManager.new_game()
	await _start_game(RoomManager.current_room_path, RoomManager.current_entry, false)
	_check(game.room.scene_file_path == VILLAGE, "a new game starts in the village")
	_check(not game.player.side_view, "the village is a top-down room")
	_check(GameState.health == 3 and GameState.max_health == 3, "the hero starts with 3 hearts")
	_check(not GameState.has_item(Items.SWORD), "the hero starts without the sword")
	_check(Sound.current_music() == game.room.music, "the village plays its music")
	_check(GameState.has_save(), "entering a room saves the game")
	await _frames(5)
	var message := game.get_hud().current_message()
	_check(message.contains("WELCOME"), 'the start sign shows its message (got "%s")' % message)


func test_hero_walks_in_top_down_rooms() -> void:
	await _start_game(VILLAGE, &"Start")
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
	# stands left of the pond, in tile (13, 16).
	game.player.position = Vector2(12.2 * T, 16.6 * T)
	await _frames(1)
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	var x := game.player.position.x
	_check(x > 12.2 * T + 8, "the hero walks up to the bush (x = %.1f)" % x)
	_check(x < 13 * T - 2, "the bush stops the hero (x = %.1f)" % x)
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
	# In top-down rooms the jump button dashes too.
	await _frames(40)
	Input.action_press(&"jump")
	dashing = await _wait_until(func() -> bool: return game.player.is_dashing(), 10)
	Input.action_release(&"jump")
	_check(dashing, "in top-down rooms, jump dashes")
	# Corner sliding: walking up a little to the side of the gap into the old
	# ruins slides the hero around the wall corner and through the gap.
	await _frames(30)
	game.player.position = Vector2(229, 288)
	await _frames(1)
	Input.action_press(&"move_up")
	await _frames(40)
	Input.action_release(&"move_up")
	var y := game.player.position.y
	_check(y < 245.0, "walking into a wall corner slides around it (y = %.1f)" % y)


func test_chests_give_items() -> void:
	await _start_game(VILLAGE, &"Start")
	var chest := _find_actor("Chest") as Chest
	_check(chest != null and not chest.opened, "the village has a closed chest")
	if chest == null:
		return
	# Start just below the chest and walk up into it, as a player would.
	game.player.position = chest.position + Vector2(0, 24)
	await _frames(1)
	Input.action_press(&"move_up")
	var opened := await _wait_until(func() -> bool: return chest.opened, 60)
	Input.action_release(&"move_up")
	_check(opened, "walking into the chest opens it")
	_check(GameState.has_item(Items.SWORD), "the village chest gives the sword")
	_check(game.get_hud().current_message().contains("SWORD"), "a message names the sword")
	# The cottage: one chest holds a key, one holds coins, and potions are sold.
	await _stop_game()
	await _start_game(COTTAGE, &"Door")
	for chest_node: Node in game.room.get_node(^"Actors").get_children():
		if chest_node is Chest:
			(chest_node as Chest).open()
	await _frames(1)
	_check(GameState.keys == 1, "a cottage chest gives a key (keys: %d)" % GameState.keys)
	_check(GameState.coins == 10, "a cottage chest gives 10 coins (coins: %d)" % GameState.coins)
	var shop := _find_actor("ShopItem") as ShopItem
	_check(shop != null, "the cottage sells potions")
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
	# Everything found is saved: forget it all, then CONTINUE brings it back.
	await _stop_game()
	GameState.new_game()
	RoomManager.new_game()
	_check(GameState.load_game(), "the saved game loads")
	_check(GameState.keys == 1, "the saved game remembers the key")
	_check(GameState.potions == 1 and GameState.coins == 5, "it remembers coins and potions")
	_check(GameState.has_flag(&"cottage_key"), "it remembers opened chests")
	_check(RoomManager.current_room_path == COTTAGE, "it continues in the room saved last")
	await _start_game(RoomManager.current_room_path, RoomManager.current_entry, false)
	_check(game.room.scene_file_path == COTTAGE, "CONTINUE starts in that room")


func test_sword_and_mouse_aiming() -> void:
	await _start_game(VILLAGE, &"Start")
	GameState.give_item(Items.SWORD)
	var walker := WALKER_SCENE.instantiate() as AlienWalker
	walker.max_health = 1
	walker.heart_drop_chance = 0.0
	walker.position = game.player.position + Vector2(18, 0)
	game.room.add_actor(walker)
	game.player.facing = Vector2.RIGHT
	await _frames(1)
	game.player.start_attack()
	# Wait on the enemy's id number, not the enemy itself: a lambda that holds
	# a node prints an engine error once that node is freed.
	var walker_id := walker.get_instance_id()
	var gone := await _wait_until(func() -> bool: return not is_instance_id_valid(walker_id), 60)
	_check(gone, "one sword hit defeats an enemy with one heart")
	# Mouse aiming: a click swings towards the mouse pointer, here at an enemy
	# on the left of the hero, who faces right.
	await _frames(20)
	walker = WALKER_SCENE.instantiate() as AlienWalker
	walker.max_health = 1
	walker.heart_drop_chance = 0.0
	walker.position = game.player.position + Vector2(-18, 0)
	game.room.add_actor(walker)
	await _frames(1)
	game.player.attack_towards(walker.global_position + Vector2(0, -20))
	_check(game.player.facing == Vector2.LEFT, "a swing aimed to the left faces left")
	walker_id = walker.get_instance_id()
	gone = await _wait_until(func() -> bool: return not is_instance_id_valid(walker_id), 60)
	_check(gone, "a swing aimed at an enemy defeats it")
	# The bow aims in eight directions: up and to the right here.
	GameState.give_item(Items.BOW)
	game.player.shoot_towards(game.player.global_position + Vector2(100, -130))
	var arrow: Arrow = null
	for node: Node in game.player.get_parent().get_children():
		if node is Arrow:
			arrow = node as Arrow
	_check(arrow != null, "a shot aimed with the mouse fires an arrow")
	if arrow != null:
		var aim := arrow.direction
		_check(aim.x > 0.6 and aim.y < -0.6, "the arrow flies up and right (%s)" % aim)


func test_exits_and_doors_lead_to_other_rooms() -> void:
	await _start_game(VILLAGE, &"Start")
	game.player.position = Vector2(39 * T + 8, 12 * T)
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == FIELDS and not game.is_busy()
	)
	_check(arrived, "the east exit of the village leads to the fields")
	if arrived:
		var entry := game.room.get_entry_position(&"West")
		_check(game.player.position.distance_to(entry) < 2.0, "the hero arrives at the West entry")
		_check(RoomManager.current_room_path == FIELDS, "RoomManager knows the new room")
	# The cottage door is open: walking into it leads inside.
	await _stop_game()
	await _start_game(VILLAGE, &"Cottage")
	Input.action_press(&"move_up")
	var inside := await _wait_until(
		func() -> bool: return game.room.scene_file_path == COTTAGE and not game.is_busy(), 200
	)
	Input.action_release(&"move_up")
	_check(inside, "the cottage door leads into the cottage")
	# The storehouse is locked until the hero has a key.
	game.load_room(VILLAGE, &"Storehouse")
	await _frames(2)
	Input.action_press(&"move_up")
	await _frames(40)
	_check(game.room.scene_file_path == VILLAGE, "the locked storehouse stays shut without a key")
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
	_check(GameState.has_flag(&"village_storehouse_door"), "the opened door is remembered")
	# Inside: a heart container chest, and the way back out at the bottom.
	for chest_node: Node in game.room.get_node(^"Actors").get_children():
		var chest := chest_node as Chest
		if chest != null and chest.item_id == Items.HEART_CONTAINER:
			chest.open()
	_check(GameState.max_health == 4, "the storehouse chest holds a heart container")
	Input.action_press(&"move_down")
	var back := await _wait_until(
		func() -> bool: return game.room.scene_file_path == VILLAGE and not game.is_busy(), 200
	)
	Input.action_release(&"move_down")
	_check(back, "walking out of the storehouse leads back to the village")
	# The path south of the village leads to the beach, and the stairs lead
	# down its cliff to the sand.
	game.player.position = Vector2(5 * T, 21 * T)
	await _frames(1)
	Input.action_press(&"move_down")
	var at_beach := await _wait_until(
		func() -> bool: return game.room.scene_file_path == BEACH and not game.is_busy(), 200
	)
	_check(at_beach, "the path south of the village leads to the beach")
	if at_beach:
		var top := game.player.position.y
		await _frames(90)
		var y := game.player.position.y
		_check(y > 8 * T, "the stairs lead down the cliff (y from %.1f to %.1f)" % [top, y])
	Input.action_release(&"move_down")


func test_messages_stay_in_their_room() -> void:
	await _start_game(VILLAGE, &"Start")
	GameState.show_message("A MESSAGE FROM THE VILLAGE")
	game.load_room(FIELDS, &"West")
	await _frames(2)
	var message := game.get_hud().current_message()
	_check(message == "", 'a message is cleared in the next room (got "%s")' % message)
	# Villagers: the sword button next to one starts a conversation.
	game.load_room(VILLAGE, &"Start")
	await _frames(2)
	var elder := _find_actor("ElderWren") as Villager
	_check(elder != null, "the village has Elder Wren")
	if elder == null:
		return
	game.player.position = elder.position + Vector2(0, 30)
	await _frames(2)
	_check((elder.get_node(^"Prompt") as PixelText).visible, "a hint shows next to a villager")
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	var box := game.get_dialogue_box()
	_check(box != null, "the sword button next to a villager talks")
	if box == null:
		return
	_check(get_tree().paused, "the world waits while someone talks")
	_check(box.current_text().contains("NEW FACE"), "the elder says his first line")
	await get_tree().create_timer(DialogueBox.START_DELAY + 0.05).timeout
	_press_key(KEY_ENTER)
	_check(box.is_line_complete(), "Enter shows the whole line at once")
	for _i: int in elder.talk.size() * 2:
		if is_instance_valid(box):
			_press_key(KEY_ENTER)
	await get_tree().create_timer(0.2).timeout
	_check(not is_instance_valid(box), "the box closes after the last line")
	_check(not get_tree().paused, "the world goes on after talking")
	GameState.give_item(Items.SWORD, 1, false)
	_check(elder.current_lines() == elder.later_talk, "the elder says more after the sword")


func test_message_box_never_hides_the_hero() -> void:
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	var hud := game.get_hud()
	GameState.show_message("HELLO")
	await _frames(2)
	_check(not hud.is_message_at_top(), "high on the screen, the message box is at the bottom")
	# The floor of the cave: the camera stops at the room's edge, so the hero
	# stands low on the screen.
	game.player.position = Vector2(30.5 * T, 20 * T)
	var moved_up := await _wait_until(func() -> bool: return hud.is_message_at_top(), 30)
	_check(moved_up, "low on the screen, the message box moves to the top")
	game.player.position = game.room.get_entry_position(&"Top")
	var moved_down := await _wait_until(func() -> bool: return not hud.is_message_at_top(), 30)
	_check(moved_down, "high on the screen again, the message box moves back down")


func test_lava_hurts_in_top_down_rooms() -> void:
	await _start_game(FIELDS, &"West")
	_remove_enemies()
	# On the ring of lava around the heart container.
	game.player.position = Vector2(5.5 * T, 5.75 * T)
	await _frames(3)
	_check(
		GameState.health == 2, "stepping into lava costs a heart (hearts: %d)" % GameState.health
	)
	_check(game.player.is_invincible(), "the hero blinks (cannot be hurt) right after a hit")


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


func test_crystals_and_cracked_walls() -> void:
	await _start_game(FIELDS, &"West")
	_lots_of_hearts()
	_remove_enemies()
	var crystal := _find_actor("CrystalBarrier") as CrystalBarrier
	_check(crystal != null, "the fields have a crystal barrier")
	if crystal == null:
		return
	crystal.take_hit(1, crystal.position, &"sword")
	await _frames(2)
	_check(is_instance_valid(crystal), "a sword does not break a crystal")
	_check(game.get_hud().current_message().contains("TOO HARD"), "hitting a crystal gives a hint")
	GameState.give_item(Items.BOW)
	for _attempt: int in 4:
		var bottom_left := not GameState.has_flag(&"fields_crystal_bottom")
		if not bottom_left and GameState.has_flag(&"fields_crystal_top"):
			break
		game.player.position = Vector2(32.5 * T, 408 if bottom_left else 380)
		game.player.facing = Vector2.RIGHT
		await _frames(2)
		game.player.shoot_arrow()
		await _frames(40)
	_check(GameState.has_flag(&"fields_crystal_bottom"), "an arrow shatters the lower crystal")
	_check(GameState.has_flag(&"fields_crystal_top"), "an arrow shatters the upper crystal")
	# Bombs: a cracked wall in the beach cliff hides the way into the grotto.
	await _stop_game()
	await _start_game(BEACH, &"North")
	_lots_of_hearts()
	_remove_enemies()
	var wall := _find_actor("CrackedWall") as CrackedWall
	_check(wall != null, "the beach cliff has a cracked wall")
	if wall == null:
		return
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
	_check(GameState.has_flag(&"beach_cliff_wall"), "the broken wall is remembered")
	_check(GameState.health == hearts, "a hero who stepped back is not hurt")
	await _frames(70)
	var close_ref: WeakRef = weakref(game.player.place_bomb())
	_check(close_ref.get_ref() != null, "a second bomb is set down")
	await _wait_until(func() -> bool: return close_ref.get_ref() == null, 240)
	_check(GameState.health == hearts - 1, "a hero standing next to a bomb loses a heart")
	game.player.position = Vector2(16 * T, 7 * T + 26)
	await _frames(70)
	Input.action_press(&"move_up")
	var inside := await _wait_until(
		func() -> bool: return game.room.scene_file_path == GROTTO and not game.is_busy(), 300
	)
	Input.action_release(&"move_up")
	_check(inside, "the opening in the cliff leads into the sea grotto")
	if inside:
		var rock := _find_actor("CrackedWall") as CrackedWall
		_check(rock != null and rock.picture != null, "the grotto hides its treasure behind rock")


func test_cave_has_gravity_and_jumping() -> void:
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	_check(game.player.side_view, "the cave is a side-view room")
	var landed := await _wait_until(func() -> bool: return game.player.is_on_floor(), 60)
	_check(landed, "the hero stands on the ledge")
	var floor_y := game.player.position.y
	Input.action_press(&"jump")
	await _frames(12)
	var rise := floor_y - game.player.position.y
	_check(rise > 20.0, "pressing jump lifts the hero (rose %.1f px)" % rise)
	Input.action_release(&"jump")
	var back := await _wait_until(func() -> bool: return game.player.is_on_floor(), 120)
	_check(back, "the hero lands again after a jump")


func test_planks_can_be_jumped_through() -> void:
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	# On the cave floor, under the lowest plank (2 tiles up).
	game.player.position = Vector2(17.5 * T, 20 * T)
	await _wait_until(func() -> bool: return game.player.is_on_floor(), 60)
	Input.action_press(&"jump")
	await _frames(30)
	Input.action_release(&"jump")
	await _wait_until(func() -> bool: return game.player.is_on_floor(), 120)
	var y := game.player.position.y
	_check(absf(y - 18 * T) < 1.5, "jumping from below lands on top of the plank (y = %.1f)" % y)


func test_cave_chest_gives_the_bow() -> void:
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	var chest := _find_actor("Chest") as Chest
	_check(chest != null, "the cave has a chest")
	if chest == null:
		return
	# Beside the chest, touching its open zone but not its solid box.
	game.player.position = chest.position + Vector2(-28, 0)
	await _frames(5)
	_check(GameState.has_item(Items.BOW), "the cave chest gives the bow")


func test_lava_hurts_in_side_view_rooms() -> void:
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	# Drop into the lava pit in the cave floor (tiles 32 and 33 of row 20).
	game.player.position = Vector2(33 * T, 19 * T)
	var hurt := await _wait_until(func() -> bool: return GameState.health < 3, 120)
	_check(hurt, "falling into lava costs a heart")


func test_spikes_hurt() -> void:
	await _start_game(CAVE, &"Top")
	_remove_enemies()
	var spikes := _find_actor("Spikes") as HarmfulArea
	_check(spikes != null, "the cave has metal spikes")
	if spikes == null:
		return
	# On the brick shelf, a little left of the spikes, then walk into them.
	game.player.position = spikes.position + Vector2(-48, 0)
	await _wait_until(func() -> bool: return game.player.is_on_floor(), 60)
	Input.action_press(&"move_right")
	var hurt := await _wait_until(func() -> bool: return GameState.health < 3, 120)
	Input.action_release(&"move_right")
	_check(hurt, "walking into metal spikes costs a heart")


func test_pause_stops_the_world() -> void:
	await _start_game(VILLAGE, &"Start")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	var pause_menu := game.get_pause_menu()
	_check(get_tree().paused, "Esc pauses the game")
	_check(pause_menu != null, "the pause menu opens")
	if pause_menu == null:
		return
	var choices := pause_menu.get_choices()
	_check(choices.item_text(&"music").contains("%"), "the menu shows the music volume")
	# Right on MUSIC turns it up (the player's own settings are put back).
	var had_settings := FileAccess.file_exists(Sound.SAVE_PATH)
	var settings := PackedByteArray()
	if had_settings:
		settings = FileAccess.get_file_as_bytes(Sound.SAVE_PATH)
	var volume := Sound.music_volume
	Sound.set_music_volume(0.5)
	_press_key(KEY_DOWN)
	_press_key(KEY_RIGHT)
	_check(is_equal_approx(Sound.music_volume, 0.6), "right turns the music up")
	_check(choices.item_text(&"music").contains("60%"), "the menu shows the new volume")
	Sound.set_music_volume(volume)
	_restore_file(Sound.SAVE_PATH, had_settings, settings)
	# Down to CONTROLS and Enter opens the Controls menu; Esc closes it.
	for _i: int in 3:
		_press_key(KEY_DOWN)
	_check(choices.selected_id() == &"controls", "down reaches CONTROLS")
	_press_key(KEY_ENTER)
	var controls := pause_menu.open_controls_menu()
	_check(controls.get_parent() == pause_menu, "Enter opens the Controls menu")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(controls), "Esc closes the Controls menu")
	_check(get_tree().paused, "the game stays paused under the Controls menu")
	var before := game.player.position
	Input.action_press(&"move_right")
	await _frames(10)
	Input.action_release(&"move_right")
	_check(game.player.position == before, "the hero cannot move while paused")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not get_tree().paused, "Esc again continues the game")
	_check(game.get_pause_menu() == null, "the pause menu closes")
	# SAVE AND QUIT saves (the tests stay in this scene instead of the title).
	GameState.delete_save()
	game.toggle_pause()
	game.get_pause_menu().get_choices().select(&"quit")
	_press_key(KEY_ENTER)
	await _frames(1)
	_check(GameState.has_save(), "SAVE AND QUIT saves the game")
	_check(not get_tree().paused, "SAVE AND QUIT leaves the pause")


func test_game_over_restarts_the_room() -> void:
	await _start_game(VILLAGE, &"Start")
	# A potion saves the hero once: losing the last heart refills them all.
	GameState.give_item(Items.POTION, 1, false)
	GameState.damage(GameState.health)
	await _frames(2)
	_check(GameState.health == GameState.max_health, "a potion refills every heart")
	_check(GameState.potions == 0, "the potion is used up")
	_check(not game.player.is_dead(), "the potion keeps the hero alive")
	# Without a potion, losing the last heart ends the game.
	GameState.damage(GameState.health - 1)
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


func test_beating_the_boss_reaches_victory() -> void:
	await _start_game(LAIR, &"West")
	_lots_of_hearts()
	var boss := _find_actor("HornedBrute") as HornedBrute
	_check(boss != null, "the lair has the boss")
	if boss == null:
		return
	_victory_seen = false
	game.victory_reached.connect(_on_victory_reached)
	for _hit: int in boss.max_health:
		if is_instance_valid(boss):
			boss.take_hit(1, boss.position + Vector2(-10, 0), &"sword")
		await _frames(2)
	_check(not is_instance_valid(boss), "the boss falls after enough hits")
	_check(GameState.has_flag(&"horned_brute"), "the boss is remembered as beaten")
	_check(Sound.current_music() == Game.VICTORY_MUSIC, "the victory fanfare plays")
	var won := await _wait_until(func() -> bool: return _victory_seen, 400)
	_check(won, "beating the boss leads to the victory screen")


# --- Helpers -------------------------------------------------------------


## Starts the game in a given room. new_game: forget items and hearts first.
func _start_game(room_path: String, entry: StringName, new_game: bool = true) -> void:
	if new_game:
		GameState.new_game()
	RoomManager.current_room_path = room_path
	RoomManager.current_entry = entry
	game = GAME_SCENE.instantiate() as Game
	game.start_new_game = false
	game.change_scenes = false
	add_child(game)
	await _frames(2)


func _stop_game() -> void:
	await _wait_until(func() -> bool: return not game.is_busy(), 300)
	game.queue_free()
	game = null
	await _frames(2)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().physics_frame


## Waits until condition returns true, for at most max_frames frames.
## Returns whether it became true.
func _wait_until(condition: Callable, max_frames: int = TIMEOUT_FRAMES) -> bool:
	for _i: int in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return bool(condition.call())


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _check_exit(path: String, room_exit: RoomExit, entries: Array[Node]) -> void:
	var label := "%s: exit %s" % [path, room_exit.name]
	var target := load(room_exit.target_room) as PackedScene
	_check(target != null, label + " leads to a room that does not exist")
	if target != null:
		var target_room := target.instantiate()
		var entry_path := NodePath("Entries/" + String(room_exit.target_entry))
		_check(target_room.has_node(entry_path), label + " names a missing entry point")
		target_room.free()
	var shape_node := room_exit.get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	var box: RectangleShape2D = null
	if shape_node != null:
		box = shape_node.shape as RectangleShape2D
	_check(box != null, label + " needs a CollisionShape2D with a rectangle")
	if box == null:
		return
	var zone := Rect2(room_exit.position - box.size / 2.0, box.size).grow(6.0)
	for marker: Node in entries:
		var spot := (marker as Node2D).position
		_check(not zone.has_point(spot), "%s is too close to entry %s" % [label, marker.name])


# Changes buttons in the Controls menu, the way a player would, then puts
# everything back.
func _check_controls_menu(menu: ControlsMenu) -> void:
	var saved := ConfigFile.new()
	var had_saved_file := saved.load(Controls.SAVE_PATH) == OK
	await _frames(1)
	_check(menu.row_text(&"attack").contains("LEFT CLICK"), "the menu lists the sword buttons")
	# Down to the SWORD row, Enter, then the new key.
	for _i: int in Controls.ACTIONS.find(&"attack"):
		_press_key(KEY_DOWN)
	_press_key(KEY_ENTER)
	_press_key(KEY_Q)
	_check(menu.row_text(&"attack").contains("Q"), "Enter, then Q, makes Q a sword button")
	_check(Controls.describe(&"attack", 3).contains("Q"), "the new button works for the sword")
	var taken := Controls.rebind(&"jump", 1, _key(KEY_Q))
	_check(taken == &"attack", "a button given to another action is taken away")
	_check(not Controls.describe(&"attack", 3).contains("Q"), "the sword lost that button")
	_check(FileAccess.file_exists(Controls.SAVE_PATH), "changed buttons are saved")
	_press_key(KEY_R)
	_check(Controls.describe(&"jump") == "SPACE OR Z", "R puts every button back")
	_check(not FileAccess.file_exists(Controls.SAVE_PATH), "R removes the saved buttons")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(menu), "Esc closes the Controls menu")
	if had_saved_file:
		saved.save(Controls.SAVE_PATH)


# Every sound loads, and the volumes work and are saved. The player's own
# settings file is put back afterwards.
func _check_sounds() -> void:
	for sound: StringName in Sound.SOUNDS:
		_check(Sound.get_sound(sound) != null, "the sound %s loads" % sound)
	Sound.play(&"coin")
	var had_file := FileAccess.file_exists(Sound.SAVE_PATH)
	var saved := FileAccess.get_file_as_bytes(Sound.SAVE_PATH) if had_file else PackedByteArray()
	var music_before := Sound.music_volume
	var sound_before := Sound.sound_volume
	Sound.set_music_volume(0.3)
	Sound.set_sound_volume(0.0)
	var music_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Sound.MUSIC_BUS))
	_check(is_equal_approx(music_db, linear_to_db(0.3)), "the music volume sets the Music bus")
	var sounds_bus := AudioServer.get_bus_index(Sound.SOUNDS_BUS)
	_check(AudioServer.is_bus_mute(sounds_bus), "sound volume 0 mutes the sound effects")
	var file := ConfigFile.new()
	file.load(Sound.SAVE_PATH)
	var stored: Variant = file.get_value(Sound.SECTION, "music", 0.0)
	_check(stored is float and is_equal_approx(stored as float, 0.3), "the music volume is saved")
	Sound.set_music_volume(music_before)
	Sound.set_sound_volume(sound_before)
	_restore_file(Sound.SAVE_PATH, had_file, saved)


# Puts a file back as it was: its old bytes, or no file when there was none.
func _restore_file(path: String, existed: bool, contents: PackedByteArray) -> void:
	if existed:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(contents)
		file.close()
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.device = KEYBOARD
	key.pressed = true
	return key


# A key press and release, sent to the game as if typed.
func _press_key(code: Key) -> void:
	var key := _key(code)
	get_viewport().push_input(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)


func _check_door(path: String, house: House) -> void:
	if house.interior_room == "":
		return
	var label := "%s: the door of %s" % [path, house.name]
	var target := load(house.interior_room) as PackedScene
	_check(target != null, label + " leads to a room that does not exist")
	if target == null:
		return
	var inside := target.instantiate()
	var entry_path := NodePath("Entries/" + String(house.interior_entry))
	_check(inside.has_node(entry_path), label + " names a missing entry point")
	inside.free()


func _is_solid(tiles: TileMapLayer, point: Vector2) -> bool:
	var data := tiles.get_cell_tile_data(tiles.local_to_map(point))
	return data != null and data.get_collision_polygons_count(0) > 0


func _find_actor(node_name: String) -> Node:
	return game.room.get_node(^"Actors").find_child(node_name, false, false)


func _remove_enemies() -> void:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()


func _lots_of_hearts() -> void:
	GameState.max_health = 50
	GameState.restore_full_health()


func _on_victory_reached() -> void:
	_victory_seen = true
