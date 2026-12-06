extends Node
## Plays the real game without a window and checks the main features: moving,
## dashing, chests and their items, the shop, potions, the sword, the bow, room
## exits, house doors and locks, lava, spikes, water, cave platforming, the
## boss, game over, pausing, and that every room is wired up correctly.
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
## Every room of the game. Add new rooms here so they get checked too.
const ROOMS := [VILLAGE, FIELDS, CAVE, LAIR, COTTAGE, STOREHOUSE]
const ACTIONS := [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"shoot", &"dash"
]
## Frames to wait at most for something to happen (60 frames = 1 second).
const TIMEOUT_FRAMES := 600
## Size of one tile in pixels. Positions below are written in tiles.
const T := 32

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
	var tests: Array[Callable] = [
		test_rooms_are_wired_correctly,
		test_title_and_victory_screens_load,
		test_new_game_starts_in_the_village,
		test_hero_walks_in_top_down_rooms,
		test_chests_give_items,
		test_sword_defeats_an_enemy,
		test_exits_and_doors_lead_to_other_rooms,
		test_messages_stay_in_their_room,
		test_message_box_never_hides_the_hero,
		test_lava_hurts_in_top_down_rooms,
		test_hero_wades_through_water,
		test_crystal_needs_arrows,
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
		room.free()


func test_title_and_victory_screens_load() -> void:
	var title := (load(TITLE_SCENE) as PackedScene).instantiate()
	add_child(title)
	await _frames(2)
	var title_text := title.get_node(^"Title") as PixelText
	var project_name := str(ProjectSettings.get_setting("application/config/name"))
	_check(title_text.text == project_name, "the title screen shows the project name")
	title.queue_free()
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


func test_sword_defeats_an_enemy() -> void:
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


func test_messages_stay_in_their_room() -> void:
	await _start_game(VILLAGE, &"Start")
	GameState.show_message("A MESSAGE FROM THE VILLAGE")
	game.load_room(FIELDS, &"West")
	await _frames(2)
	var message := game.get_hud().current_message()
	_check(message == "", 'a message is cleared in the next room (got "%s")' % message)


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


func test_crystal_needs_arrows() -> void:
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
	game.toggle_pause()
	_check(get_tree().paused, "pausing pauses the game")
	_check(game.get_hud().current_big_text() == "PAUSED", "PAUSED is shown")
	var before := game.player.position
	Input.action_press(&"move_right")
	await _frames(10)
	Input.action_release(&"move_right")
	_check(game.player.position == before, "the hero cannot move while paused")
	game.toggle_pause()
	_check(not get_tree().paused, "pausing again continues the game")
	_check(game.get_hud().current_big_text() == "", "PAUSED disappears again")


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
	game.show_victory_screen = false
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
