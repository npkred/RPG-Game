class_name GameTestBase
extends Node
## What the game tests in tests/run_tests.gd share: starting and stopping the
## game, waiting, made-up key presses, recording what went wrong, and a few
## longer checks. run_tests.gd extends this script.

const GAME_SCENE: PackedScene = preload("res://src/main/game.tscn")
const GUARD_SCENE: PackedScene = preload("res://src/entities/enemies/alien_guard.tscn")
const POT_SCENE: PackedScene = preload("res://src/entities/objects/pot.tscn")
const SPIDER_SCENE: PackedScene = preload("res://src/entities/enemies/cave_spider.tscn")
const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
## Frames to wait at most for something to happen (60 frames = 1 second).
const TIMEOUT_FRAMES := 600
## Device number of the keyboard, for made-up key presses.
const KEYBOARD := 16
const VILLAGE := "res://src/world/overworld/village_top.tscn"
const FIELDS := "res://src/world/overworld/fields_top.tscn"
const CAVE := "res://src/world/caves/cave_01_shaft_side.tscn"
const LAIR := "res://src/world/dungeons/dungeon_01_lair_top.tscn"
const COTTAGE := "res://src/world/interiors/house_01_cottage_top.tscn"
const STOREHOUSE := "res://src/world/interiors/house_02_storehouse_top.tscn"
const BEACH := "res://src/world/overworld/beach_top.tscn"
const GROTTO := "res://src/world/caves/cave_02_grotto_side.tscn"
const SHIP := "res://src/world/dungeons/dungeon_02_mothership_top.tscn"
const CORE := "res://src/world/dungeons/dungeon_03_core_top.tscn"
const SHRINE := "res://src/world/overworld/shrine_top.tscn"
const WOODS := "res://src/world/overworld/woods_top.tscn"
const HOLLOW := "res://src/world/overworld/hollow_top.tscn"
const MINE := "res://src/world/caves/cave_03_mine_side.tscn"
const HATCHERY := "res://src/world/dungeons/dungeon_04_hatchery_top.tscn"
const CRYPT := "res://src/world/dungeons/dungeon_05_crypt_top.tscn"
## Every room of the game. Add new rooms here so they get checked too.
const ROOMS := [
	VILLAGE,
	FIELDS,
	CAVE,
	LAIR,
	COTTAGE,
	STOREHOUSE,
	BEACH,
	GROTTO,
	SHIP,
	CORE,
	SHRINE,
	WOODS,
	HOLLOW,
	MINE,
	HATCHERY,
	CRYPT,
]

var game: Game = null
var _failures: Array[String] = []
var _victory_seen: bool = false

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


# The alien guard: its shield stops hits from the front but not from behind
# or from a bomb, and it turns to face the hero, slowly. Needs a running game.
func _check_alien_guard() -> void:
	var guard := GUARD_SCENE.instantiate() as AlienGuard
	guard.heart_drop_chance = 0.0
	guard.coin_drop_chance = 0.0
	guard.max_health = 5
	guard.position = game.player.position + Vector2(90, 0)
	game.room.add_actor(guard)
	guard.set_physics_process(false)
	guard.facing = Vector2.LEFT
	await _frames(1)
	var hero := game.player.global_position
	guard.take_hit(1, hero, &"sword")
	_check(guard.health == 5 and guard.blocked_hits == 1, "the guard's shield stops a hit")
	guard.take_hit(1, guard.global_position + Vector2(60, 0), &"sword")
	_check(guard.health == 4, "a hit from behind gets past the guard's shield")
	guard.take_hit(1, hero, &"bomb")
	_check(guard.health == 3, "a bomb blast goes round the guard's shield")
	guard.facing = Vector2.RIGHT
	guard.set_physics_process(true)
	# 30 frames: the knockback from the last hit first, then turning.
	await _frames(30)
	var turned := guard.facing.angle_to(Vector2.LEFT)
	_check(absf(turned) < PI - 0.1, "the guard turns towards the hero")
	_check(absf(turned) > PI / 2.0, "the guard turns slowly (%.2f)" % turned)
	guard.queue_free()
	await _frames(1)


# A pot breaks at one sword hit and, with a sure chance, leaves a coin. Needs
# a running game.
func _check_pot() -> void:
	var pot := POT_SCENE.instantiate() as Pot
	pot.heart_chance = 0.0
	pot.coin_chance = 1.0
	pot.position = game.player.position + Vector2(-90, 0)
	game.room.add_actor(pot)
	await _frames(1)
	var coins_before := _coins_in_room()
	pot.take_hit(1, game.player.global_position, &"sword")
	await _frames(2)
	_check(not is_instance_valid(pot), "one hit breaks a pot")
	_check(_coins_in_room() == coins_before + 1, "a broken pot can leave a coin")


func _coins_in_room() -> int:
	var actors := game.room.get_node(^"Actors")
	return actors.get_children().filter(func(n: Node) -> bool: return n is CoinPickup).size()


# A cave spider hung from the ceiling above the hero drops down, then climbs
# back up its thread. Needs a running side-view room with ceiling over the hero.
func _check_cave_spider(anchor: Vector2) -> void:
	_lots_of_hearts()
	var spider := SPIDER_SCENE.instantiate() as CaveSpider
	spider.position = anchor
	game.room.add_actor(spider)
	var dropped := await _wait_until(func() -> bool: return spider.position.y > anchor.y + 60.0, 90)
	_check(dropped, "a cave spider drops when the hero walks under it")
	var back := await _wait_until(
		func() -> bool: return spider.state == CaveSpider.State.HANGING, 400
	)
	_check(back, "the spider climbs back up its thread")
	spider.queue_free()
	await _frames(1)


# The Whispering Woods, through the path north of the village: a burrower
# cannot be hit and does not hurt while buried, comes up near the hero and
# spits; beating every creature sets the room's Clear Flag, and Rowan the
# hunter then hands over the steel arrowheads.
func _check_woods(village_path: String, woods_path: String) -> void:
	await _start_game(village_path, &"Woods")
	Input.action_press(&"move_up")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == woods_path and not game.is_busy(), 200
	)
	Input.action_release(&"move_up")
	_check(arrived, "the path north of the village leads to the woods")
	if not arrived:
		return
	_lots_of_hearts()
	var burrowers: Array[AlienBurrower] = []
	for enemy: Enemy in game.room.enemies():
		if enemy is AlienBurrower:
			burrowers.append(enemy as AlienBurrower)
	_check(burrowers.size() == 4, "four burrowers dig under the woods")
	if burrowers.is_empty():
		return
	var worm := burrowers[0]
	var buried := worm.state == AlienBurrower.State.BURIED
	_check(buried and not worm.is_harmful(), "a buried burrower does not hurt")
	worm.take_hit(5, worm.global_position + Vector2(10, 0), &"sword")
	_check(worm.health == worm.max_health, "nothing can hit a buried burrower")
	worm.global_position = game.player.global_position + Vector2(90, 0)
	var up := await _wait_until(func() -> bool: return worm.state == AlienBurrower.State.UP, 240)
	_check(up and worm.is_harmful(), "a burrower comes up near the hero")
	var spat := await _wait_until(func() -> bool: return worm.shots_fired > 0, 120)
	_check(spat, "a burrower spits at the hero")
	worm.take_hit(1, game.player.global_position, &"sword")
	_check(worm.health == worm.max_health - 1, "a burrower that is up can be hit")
	_check(worm.state == AlienBurrower.State.SINKING, "a hit sends the burrower back down")
	for enemy: Enemy in game.room.enemies():
		enemy.die()
	await _frames(2)
	_check(GameState.has_flag(&"woods_cleared"), "beating every creature sets the Clear Flag")
	_check(game.get_hud().current_message().contains("QUIET"), "a message says it is quiet")
	var rowan := _find_actor("HunterRowan") as Villager
	_check(rowan != null, "Rowan the hunter camps in the woods")
	if rowan == null:
		return
	rowan.start_talking()
	await _close_dialogue()
	_check(GameState.has_item(Items.BOW_UPGRADE), "Rowan hands over the steel arrowheads")
	GameState.give_item(Items.BOW, 1, false)
	game.player.shoot_arrow(Vector2.LEFT)
	var arrow := game.room.get_node(^"Actors").find_children("*", "Arrow", false, false)
	_check(arrow.size() == 1 and (arrow[0] as Arrow).damage == 2, "steel arrows hit twice as hard")


# The hollow north of the woods: the Burrower Queen cannot be hit and does not
# hurt while buried, comes up near the hero, spits a fan of globs, is not sent
# down by a hit, calls small burrowers on her next visit, takes her brood with
# her when she falls and leaves a heart container. She stays beaten, and her
# seal on the tunnel east to the old mine is gone with her.
func _check_hollow(woods_path: String, hollow_path: String, mine_path: String) -> void:
	await _start_game(woods_path, &"North")
	Input.action_press(&"move_up")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == hollow_path and not game.is_busy(), 200
	)
	Input.action_release(&"move_up")
	_check(arrived, "the trail north of the woods leads to the hollow")
	if not arrived:
		return
	_lots_of_hearts()
	var queen := _find_actor("BurrowerQueen") as BurrowerQueen
	_check(queen != null, "the burrower queen nests in the hollow")
	if queen == null:
		return
	await _frames(2)
	_check(_find_actor("EnergyGate") != null, "an alien seal closes the tunnel to the mine")
	var boss_bar := game.get_hud().get_node(^"BossBar") as BossBar
	_check(boss_bar.boss_shown() == "BURROWER QUEEN", "the queen has a boss bar")
	queen.take_hit(5, queen.global_position + Vector2(10, 0), &"sword")
	var safe := queen.health == queen.max_health and not queen.is_harmful()
	_check(safe, "a buried queen cannot be hit and does not hurt")
	var up := await _wait_until(func() -> bool: return queen.state == BurrowerQueen.State.UP, 400)
	_check(up and queen.is_harmful(), "the queen comes up near the hero")
	var spat := await _wait_until(func() -> bool: return queen.fans_fired > 0, 200)
	_check(spat, "the queen spits a fan of globs")
	queen.take_hit(1, game.player.global_position, &"sword")
	_check(queen.health == queen.max_health - 1, "a queen that is up can be hit")
	_check(queen.state == BurrowerQueen.State.UP, "a hit does not send the queen down")
	var called := await _wait_until(func() -> bool: return queen.brood_called > 0, 900)
	_check(called and queen.brood().size() == 2, "on her next visit the queen calls two burrowers")
	var hearts := GameState.max_health
	for _hit: int in queen.max_health:
		if is_instance_valid(queen):
			queen.surface()
			queen.take_hit(1, game.player.global_position, &"sword")
		await _frames(1)
	await _frames(3)
	_check(not is_instance_valid(queen), "the queen falls after enough hits")
	_check(GameState.has_flag(&"burrower_queen"), "the queen is remembered as beaten")
	_check(game.room.enemies().is_empty(), "her brood falls with her")
	_check(game.get_hud().current_message().contains("QUEEN FALLS"), "a message says she fell")
	var heart := game.room.find_children("*", "HeartContainer", true, false)
	_check(heart.size() == 1, "the queen leaves a heart container")
	if heart.size() == 1:
		game.player.global_position = (heart[0] as Node2D).global_position
		var grew := await _wait_until(func() -> bool: return GameState.max_health == hearts + 1)
		_check(grew, "her heart container gives one more heart")
	await _stop_game()
	await _start_game(hollow_path, &"South", false)
	await _frames(2)
	_check(_find_actor("BurrowerQueen") == null, "a beaten queen does not come back")
	_check(GameState.has_flag(&"hollow_seal"), "the seal breaks when the queen falls")
	_check(_find_actor("EnergyGate") == null, "the broken seal stays gone")
	game.player.global_position = Vector2(20 * 32, 8 * 32 + 8)
	Input.action_press(&"move_right")
	var in_mine := await _wait_until(
		func() -> bool: return game.room.scene_file_path == mine_path and not game.is_busy(), 200
	)
	Input.action_release(&"move_right")
	_check(in_mine, "the tunnel east of the hollow leads to the old mine")


# The old mine: the hero rides a lift over the lava and another up the shaft,
# and a rotten plank shakes under the hero, breaks, and is back later.
func _check_mine(mine_path: String) -> void:
	await _start_game(mine_path, &"West")
	_lots_of_hearts()
	_remove_enemies()
	var lifts: Array[MovingPlatform] = []
	var planks: Array[CrumblingPlatform] = []
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is MovingPlatform:
			lifts.append(node as MovingPlatform)
		elif node is CrumblingPlatform:
			planks.append(node as CrumblingPlatform)
	_check(lifts.size() == 2 and planks.size() == 15, "the mine has two lifts and rotten planks")
	if lifts.size() != 2 or planks.is_empty():
		return
	var lift := lifts[0]
	var start := lift.global_position
	game.player.global_position = start + Vector2(0, -2)
	await _frames(150)
	var moved := lift.global_position.x - start.x
	var on_lift := absf(game.player.global_position.x - lift.global_position.x) < 30.0
	_check(moved > 64.0 and on_lift, "the hero rides the lift over the lava (%.0f px)" % moved)
	_check(GameState.health == GameState.max_health, "the lift keeps the hero out of the lava")
	var shaft := lifts[1]
	game.player.global_position = shaft.global_position + Vector2(0, -2)
	var top := await _wait_until(func() -> bool: return shaft.progress() >= 1.0, 400)
	await _frames(2)
	var y := game.player.global_position.y
	_check(top and y < 7 * 32, "the shaft lift carries the hero up to the ledge (y %.0f)" % y)
	var plank := planks[planks.size() - 4]
	game.player.global_position = plank.global_position + Vector2(0, -2)
	var broke := await _wait_until(
		func() -> bool: return plank.state == CrumblingPlatform.State.GONE, 120
	)
	_check(broke, "a rotten plank breaks under the hero")
	var fell := await _wait_until(
		func() -> bool: return game.player.global_position.y > plank.global_position.y + 40.0, 90
	)
	_check(fell, "the hero falls through the broken plank")
	game.player.global_position = Vector2(37 * 32, 16 * 32)
	var back := await _wait_until(
		func() -> bool: return plank.state == CrumblingPlatform.State.SOLID, 300
	)
	_check(back, "a broken plank comes back after a while")


# Doran the miner asks for his lucky pickaxe, which lies in the old mine. Once
# it is found he gives his lucky charm, and with it foes leave hearts twice as
# often (but never with a chance above Loot.CHARM_MAX_CHANCE).
func _check_doran(village_path: String, mine_path: String) -> void:
	await _start_game(village_path, &"Start")
	_check(is_equal_approx(Loot.heart_chance_for(0.25), 0.25), "no charm: hearts as often")
	var doran := _find_actor("DoranMiner") as Villager
	_check(doran != null, "Doran the miner lives in the village")
	if doran == null:
		return
	doran.start_talking()
	await _close_dialogue()
	_check(GameState.has_flag(&"doran_asked"), "Doran asks for his pickaxe")
	_check(not GameState.has_item(Items.LUCKY_CHARM), "Doran keeps his charm until then")
	# The queen is beaten, so the way into the mine is open.
	GameState.set_flag(&"burrower_queen")
	await _stop_game()
	await _start_game(mine_path, &"West", false)
	_remove_enemies()
	var pickaxe := _find_actor("QuestItem") as QuestItem
	_check(pickaxe != null, "Doran's pickaxe lies in the mine")
	if pickaxe == null:
		return
	game.player.position = pickaxe.position
	var found := await _wait_until(func() -> bool: return GameState.has_flag(&"pickaxe_found"), 30)
	_check(found, "walking over the pickaxe picks it up")
	await _frames(2)
	_check(game.get_hud().current_message().contains("PICKAXE"), "a message names the pickaxe")
	await _stop_game()
	await _start_game(village_path, &"Start", false)
	doran = _find_actor("DoranMiner") as Villager
	doran.start_talking()
	await _close_dialogue()
	_check(GameState.has_item(Items.LUCKY_CHARM), "Doran gives his lucky charm for the pickaxe")
	_check(Items.icon(Items.LUCKY_CHARM) != null, "the lucky charm has an icon for the HUD")
	var low := Loot.heart_chance_for(0.25)
	var high := Loot.heart_chance_for(0.6)
	_check(is_equal_approx(low, 0.5), "with the charm hearts drop twice as often")
	_check(is_equal_approx(high, Loot.CHARM_MAX_CHANCE), "but never too often")
	_check(
		_journal_texts("text").has("DORAN HAS HIS PICKAXE BACK, AND YOU WEAR HIS LUCKY CHARM."),
		"the journal ticks off Doran's pickaxe"
	)


# The optional places off the main road, one after the other: the woods, the
# hollow, the mine, Doran's quest, the hatchery and the crypt.
func _check_side_areas() -> void:
	await _check_woods(VILLAGE, WOODS)
	await _stop_game()
	await _check_hollow(WOODS, HOLLOW, MINE)
	await _stop_game()
	await _check_mine(MINE)
	await _stop_game()
	await _check_doran(VILLAGE, MINE)
	await _stop_game()
	await _check_hatchery(LAIR, HATCHERY)
	await _stop_game()
	await _check_crypt(SHRINE, CRYPT, COTTAGE)


# The alien hatchery east of the lair: its door opens once the horned brute is
# beaten. Eggs never hurt, but let out hatchlings that run at the hero. The
# room is cleared only when the eggs and every hatchling are gone, and then the
# chamber door opens on the wind boots, which make the hero faster.
func _check_hatchery(lair_path: String, hatchery_path: String) -> void:
	await _start_game(lair_path, &"Hatchery")
	_lots_of_hearts()
	_remove_enemies()
	var door := _find_actor("EnergyGate") as EnergyGate
	_check(door != null and not door.is_open(), "an alien door shuts the lair's east side")
	Input.action_press(&"move_right")
	await _frames(40)
	_check(game.room.scene_file_path == lair_path, "the closed door keeps the hero in the lair")
	GameState.set_flag(&"horned_brute")
	var opened := await _wait_until(func() -> bool: return door.is_open(), 30)
	_check(opened, "the lair's east door opens once the brute is beaten")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == hatchery_path and not game.is_busy(),
		200
	)
	Input.action_release(&"move_right")
	_check(arrived, "the way east of the lair leads to the hatchery")
	if not arrived:
		return
	var start := game.player.global_position
	game.player.velocity = Vector2.ZERO
	await _frames(2)
	var slow := await _walk_right(30)
	var eggs: Array[AlienEgg] = []
	for enemy: Enemy in game.room.enemies():
		if enemy is AlienEgg:
			eggs.append(enemy as AlienEgg)
	_check(eggs.size() == 6, "six eggs fill the hatchery (%d)" % eggs.size())
	if eggs.is_empty():
		return
	_check(not eggs[0].is_harmful(), "touching an egg does not hurt")
	# Stand well away from the first egg, so the hatchling has room to run.
	game.player.global_position = eggs[0].global_position + Vector2(-150, 60)
	game.player.velocity = Vector2.ZERO
	await _frames(2)
	var worm := eggs[0].hatch()
	_check(game.room.enemies().has(worm), "an egg lets out a hatchling")
	var far := worm.global_position.distance_to(game.player.global_position)
	await _frames(80)
	var near := worm.global_position.distance_to(game.player.global_position)
	_check(near < far - 20.0, "the hatchling runs at the hero (%.0f to %.0f)" % [far, near])
	for _round: int in 2:
		for enemy: Enemy in game.room.enemies():
			if enemy != worm:
				enemy.take_hit(99, game.player.global_position, &"sword")
		await _frames(3)
	var left := game.room.enemies()
	_check(left.size() == 1 and left[0] == worm, "eggs can be smashed (%d left)" % left.size())
	_check(
		not GameState.has_flag(&"hatchery_cleared"), "a living hatchling keeps the room stirring"
	)
	worm.take_hit(99, game.player.global_position, &"sword")
	var cleared := await _wait_until(func() -> bool: return GameState.has_flag(&"hatchery_cleared"))
	_check(cleared, "the hatchery is cleared once the last hatchling falls")
	await _frames(2)
	_check(game.get_hud().current_message().contains("FALLS SILENT"), "a message says it is clear")
	var gate := _find_actor("EnergyGate") as EnergyGate
	_check(gate == null or gate.is_open(), "the chamber door opens")
	var chest := _find_actor("Chest") as Chest
	if chest == null:
		_check(false, "a chest waits in the back chamber")
		return
	game.player.position = chest.position + Vector2(0, 24)
	Input.action_press(&"move_up")
	var got := await _wait_until(func() -> bool: return chest.opened, 60)
	Input.action_release(&"move_up")
	_check(got and GameState.has_item(Items.WIND_BOOTS), "the chest gives the wind boots")
	_check(Items.icon(Items.WIND_BOOTS) != null, "the wind boots have an icon for the HUD")
	game.player.global_position = start
	game.player.velocity = Vector2.ZERO
	await _frames(2)
	var fast := await _walk_right(30)
	_check(fast > slow * 1.1, "the wind boots make the hero faster (%.0f to %.0f)" % [slow, fast])
	# A save from before the door was added: the brute is beaten, the door
	# never opened. It must not shut the hero out.
	await _stop_game()
	GameState.flags.erase(&"lair_east_door")
	await _start_game(lair_path, &"Hatchery", false)
	await _frames(2)
	_check(_find_actor("EnergyGate") == null, "a door whose brute fell earlier is not there")
	_check(GameState.has_flag(&"lair_east_door"), "and it is remembered as open")


# The Sunken Crypt down the stairs of the shrine's sanctum is dark, and the
# hero sees further with the lantern from the cottage shop. A cold brazier
# stays cold without the lantern; with it, walking up lights it for good.
# Once all four burn, the crypt seal breaks on a heart container.
func _check_crypt(shrine_path: String, crypt_path: String, cottage_path: String) -> void:
	GameState.set_flag(&"shrine_seal")
	await _start_game(shrine_path, &"Crypt")
	_remove_enemies()
	game.player.position = Vector2(14 * 32 + 16, 12 * 32 + 24)
	Input.action_press(&"move_right")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == crypt_path and not game.is_busy(), 120
	)
	Input.action_release(&"move_right")
	_check(arrived, "stairs in the shrine's sanctum lead down to the crypt")
	if not arrived:
		return
	_remove_enemies()
	var shade := game.room.get_node_or_null(^"Darkness") as Darkness
	_check(game.room.dark and shade != null, "the crypt is dark")
	_check(Darkness.hero_radius() == Darkness.HERO_RADIUS, "without a lantern the hero sees little")
	var braziers: Array[Brazier] = []
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is Brazier:
			braziers.append(node as Brazier)
	_check(braziers.size() == 4, "four braziers stand in the crypt (%d)" % braziers.size())
	if braziers.size() != 4:
		return
	game.player.position = braziers[0].position + Vector2(0, 26)
	await _frames(5)
	_check(not braziers[0].is_lit(), "a brazier stays cold without the lantern")
	_check(game.get_hud().current_message().contains("COLD"), "a message says it is cold")
	await _stop_game()
	await _start_game(cottage_path, &"Door", false)
	GameState.add_coins(30)
	var lantern: ShopItem = null
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is ShopItem and (node as ShopItem).item_id == Items.LANTERN:
			lantern = node as ShopItem
	_check(lantern != null, "the cottage sells a lantern")
	if lantern == null:
		return
	game.player.position = lantern.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.has_item(Items.LANTERN), "30 coins buy the lantern")
	_check(Items.icon(Items.LANTERN) != null, "the lantern has an icon for the HUD")
	await _stop_game()
	await _start_game(crypt_path, &"Shrine", false)
	_lots_of_hearts()
	_remove_enemies()
	_check(Darkness.hero_radius() == Darkness.LANTERN_RADIUS, "with the lantern the hero sees far")
	var gate := _find_actor("EnergyGate") as EnergyGate
	braziers.clear()
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is Brazier:
			braziers.append(node as Brazier)
	for brazier: Brazier in braziers:
		game.player.position = brazier.position + Vector2(0, 26)
		var lit := await _wait_until(brazier.is_lit, 30)
		_check(lit, "walking up with the lantern lights brazier %s" % brazier.brazier_id)
		if brazier == braziers[0]:
			await _frames(2)
			var hint := game.get_hud().current_message()
			_check(hint.contains("3 MORE"), "the seal says how many braziers are left")
			var warm := (game.room.get_node(^"Darkness") as Darkness).light_spots().filter(
				func(spot: Vector4) -> bool: return spot.w > 0.5
			)
			_check(warm.size() == 2, "the lantern and the lit brazier give firelight")
	var opened := await _wait_until(func() -> bool: return gate == null or gate.is_open(), 30)
	_check(opened, "the crypt seal breaks once all four braziers burn")
	var chest := _find_actor("Chest") as Chest
	if chest == null:
		_check(false, "a chest waits behind the crypt seal")
		return
	var hearts := GameState.max_health
	game.player.position = chest.position + Vector2(0, 24)
	Input.action_press(&"move_up")
	var got := await _wait_until(func() -> bool: return chest.opened, 60)
	Input.action_release(&"move_up")
	_check(got and GameState.max_health == hearts + 1, "the crypt chest holds a heart container")
	await _stop_game()
	await _start_game(crypt_path, &"Shrine", false)
	var still := true
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is Brazier and not (node as Brazier).is_lit():
			still = false
	_check(still and _find_actor("EnergyGate") == null, "the braziers burn on and the seal is gone")


# Walks right for a number of frames and returns how far the hero got.
func _walk_right(count: int) -> float:
	var from := game.player.global_position.x
	Input.action_press(&"move_right")
	await _frames(count)
	Input.action_release(&"move_right")
	return game.player.global_position.x - from


# The victory screen counts the quests, secrets and pieces of heart, and how
# much of the adventure is done: 0 for a new game, 100 once everything in
# data/world/journal.json has happened.
func _check_completion(victory: Node, stats: String) -> void:
	_check(stats.contains("TIME") and stats.contains("FOES"), "the victory screen shows stats")
	_check(stats.contains("QUESTS") and stats.contains("PIECES"), "and counts what was found")
	var complete := (victory.get_node(^"Complete") as PixelText).text
	_check(complete.contains("COMPLETE"), "the victory screen says how much is complete")
	GameState.new_game()
	_check(Journal.completion() == 0, "a new adventure is 0 percent complete")
	var data := Journal.load_data()
	for key: String in ["secrets", "heart_pieces"]:
		for id: Variant in data.get(key, []):
			GameState.set_flag(StringName(str(id)))
	var some := Journal.completion()
	_check(some > 0 and some < 100, "secrets and pieces count towards it (%d)" % some)
	for quest: Dictionary in data.get("quests", []):
		for step: Dictionary in quest.get("steps", []):
			var until: Variant = step.get("until", "")
			for id: Variant in until if until is Array else [until]:
				GameState.set_flag(StringName(str(id)))
	_check(Journal.completion() == 100, "everything done is 100 percent")
	GameState.new_game()


# Waystones: walking up to one wakes it; the map then offers every awake
# waystone, the arrow keys pick one and Enter travels there, to the entry in
# front of it. No travel while a boss fights.
func _check_waystones(village_path: String, woods_path: String, hollow_path: String) -> void:
	await _start_game(village_path, &"Start")
	var stone := _find_actor("Waystone") as Waystone
	_check(stone != null, "a waystone stands in the village")
	if stone == null:
		return
	_check(not stone.is_awake(), "a waystone sleeps at first")
	game.player.position = game.room.get_entry_position(Waystone.ENTRY)
	_check(await _wait_until(stone.is_awake, 30), "walking up to a waystone wakes it")
	await _frames(2)
	_check(game.get_hud().current_message().contains("WAYSTONE"), "a message tells how to travel")
	# As if the woods stone was woken on an earlier visit.
	GameState.set_flag(WorldMap.visited_flag(woods_path))
	GameState.set_flag(Waystone.flag_of(&"woods"))
	game.toggle_pause()
	var world_map := game.get_pause_menu().open_map()
	var targets := world_map.travel_targets()
	var both := targets.size() == 2 and targets.has("village") and targets.has("woods")
	_check(both, "the map offers the awake waystones (%s)" % [targets])
	_check(world_map.selected_place() == "village", "the map picks the waystone nearest the hero")
	_press_key(KEY_UP)
	_check(world_map.selected_place() == "woods", "up picks the woods, north of the village")
	_press_key(KEY_ENTER)
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == woods_path and not game.is_busy(), 120
	)
	_check(arrived, "Enter on the map travels to the woods")
	_check(not get_tree().paused, "travelling goes back to the game")
	var woods_stone := _find_actor("Waystone") as Waystone
	if arrived and woods_stone != null:
		var gap := game.player.position.distance_to(woods_stone.position)
		_check(gap < 64.0, "the hero arrives in front of the waystone (%.0f px)" % gap)
	await _stop_game()
	# In the hollow with the queen still alive, the map offers no travel.
	GameState.set_flag(Waystone.flag_of(&"hollow"))
	await _start_game(hollow_path, Waystone.ENTRY, false)
	game.toggle_pause()
	world_map = game.get_pause_menu().open_map()
	_check(world_map.travel_targets().is_empty(), "no travel while a boss fights")
	_press_key(KEY_ENTER)
	await _frames(2)
	_check(game.room.scene_file_path == hollow_path, "Enter only closes the map then")


# The shield: sold once in the cottage for 40 coins. It stops a shot flying at
# the hero's front, but not one from behind, and not while the sword swings.
func _check_shield(cottage_path: String) -> void:
	await _start_game(cottage_path, &"Door")
	_lots_of_hearts()
	GameState.add_coins(40)
	var shop: ShopItem = null
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is ShopItem and (node as ShopItem).item_id == Items.SHIELD:
			shop = node as ShopItem
	_check(shop != null, "the cottage sells a shield")
	if shop == null:
		return
	game.player.position = shop.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.has_item(Items.SHIELD) and GameState.coins == 0, "40 coins buy the shield")
	_check(GameState.has_flag(&"cottage_shield"), "the shield is sold only once")
	game.player.position = Vector2(8 * 32, 3 * 32 + 24)
	game.player.facing = Vector2.RIGHT
	await _frames(2)
	_check(not await _shot_hurts(Vector2.RIGHT), "the shield stops a shot from the front")
	_check(await _shot_hurts(Vector2.LEFT), "a shot from behind still hurts")
	GameState.give_item(Items.SWORD)
	game.player.facing = Vector2.RIGHT
	game.player.start_attack()
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = Vector2.LEFT
	_check(not HeroShield.would_block(game.player, shot), "the shield is down while swinging")
	shot.free()


# Fires an enemy shot at the hero from one side, once the hero can be hurt
# again. Returns whether it hurt.
func _shot_hurts(side: Vector2) -> bool:
	await _wait_until(func() -> bool: return not game.player.is_invincible(), 120)
	var health := GameState.health
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = -side
	shot.speed = 240.0
	shot.position = game.player.position + side * 70.0 + Vector2(0, -20)
	game.room.add_actor(shot)
	var shot_id := shot.get_instance_id()
	var gone := await _wait_until(func() -> bool: return not is_instance_id_valid(shot_id), 60)
	_check(gone, "the shot from the %s reaches the hero" % ("right" if side.x > 0 else "left"))
	return GameState.health < health


# The QUESTS page follows the flags: quests appear once heard of, show their
# next step, and go to the end ticked off once done. Puts the flags back.
func _check_journal(pause_menu: PauseMenu) -> void:
	var flags := GameState.flags.duplicate()
	var items := GameState.items.duplicate()
	var titles := _journal_texts("title")
	_check(titles == ["SAVE THE KINGDOM"], "a new journal holds only the main quest")
	_check(_journal_texts("text")[0].contains("WEAPON"), "the journal first asks for a weapon")
	GameState.set_flag(&"goat_asked")
	_check(_journal_texts("title").has("BRAM'S LOST GOAT"), "Bram's goat is in the journal")
	GameState.set_flag(&"goat_found")
	_check(_journal_texts("text")[1].contains("HOME"), "the goat quest moves on")
	GameState.set_flag(&"farmer_goat_reward")
	GameState.items[Items.SWORD] = true
	GameState.items[Items.BOW] = true
	GameState.set_flag(&"fields_crystal_top")
	_check(_journal_texts("text")[0].contains("BOTH"), "one crystal is not enough")
	GameState.set_flag(&"shrine_seal")
	var last: Dictionary = Journal.entries().back()
	_check(last["done"] == true, "a finished quest goes to the end of the journal")
	_check(_journal_texts("title")[1] == "THE FORGOTTEN SHRINE", "a quest begun shows up")
	_check(Journal.count("secrets") == Vector2i(1, 4), "the journal counts the secrets")
	var lines := Journal.wrap("AAA BBB CCC", 7).split("\n")
	_check(lines == PackedStringArray(["AAA BBB", "CCC"]), "journal text wraps at spaces")
	var journal := pause_menu.open_journal()
	await _frames(1)
	_check(journal.shown_titles().size() == 3, "the QUESTS page shows the three quests")
	var summary := (journal.get_node(^"Summary") as PixelText).text
	_check(summary.contains("SECRETS 1 OF 4"), "the QUESTS page counts the secrets")
	_press_key(KEY_DOWN)
	_check(journal.shown_titles()[0] == "SAVE THE KINGDOM", "nothing to scroll on a short list")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(journal), "Esc closes the QUESTS page")
	GameState.flags = flags
	GameState.items = items


# The creature book: every enemy scene is listed with a picture; beating an
# enemy counts its kind, the count is saved, and the CREATURES page shows a
# beaten kind with its name and count but an unbeaten one only as ???.
func _check_bestiary(pause_menu: PauseMenu) -> void:
	var listed: Array[String] = []
	for creature: Dictionary in Bestiary.creatures():
		listed.append(str(creature["scene"]))
		var named := str(creature["scene"]).get_file().get_basename() == str(creature["id"])
		_check(
			named and Bestiary.picture(creature) != null, "creature %s is set up" % creature["id"]
		)
		_check(Journal.wrap(str(creature["text"])).count("\n") < 2, "its text fits in two lines")
	for folder: String in ["res://src/entities/enemies/", "res://src/entities/bosses/"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn") and file != "enemy.tscn":
				_check(listed.has(folder + file), "the creature book lists " + file)
	var before := GameState.defeated.duplicate()
	GameState.defeated.clear()
	_check(Bestiary.count().x == 0, "no creature is known at first")
	var guard := GUARD_SCENE.instantiate() as Enemy
	game.room.add_actor(guard)
	guard.die()
	_check(Bestiary.defeated(&"alien_guard") == 1, "beating an alien guard counts its kind")
	GameState.save_game()
	GameState.defeated.clear()
	GameState.load_game()
	_check(Bestiary.defeated(&"alien_guard") == 1, "the kinds beaten are saved")
	var book := pause_menu.open_bestiary()
	await _frames(1)
	var ids: Array[String] = []
	for creature: Dictionary in Bestiary.creatures():
		ids.append(str(creature["id"]))
	book.pick(ids.find("alien_guard"))
	_check(book.shown_text().contains("ALIEN GUARD   BEATEN 1"), "the page shows a beaten kind")
	book.pick(ids.find("overmind"))
	_check(book.shown_text().begins_with("???"), "an unbeaten kind shows only as ???")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(book), "Esc closes the CREATURES page")
	GameState.defeated = before


func _journal_texts(key: String) -> Array[String]:
	var texts: Array[String] = []
	for entry: Dictionary in Journal.entries():
		texts.append(str(entry[key]))
	return texts


# Old Nell's lucky shell lies in the grotto: walking over it picks it up.
# Needs the grotto running.
func _check_lucky_shell() -> void:
	var shell := _find_actor("QuestItem") as QuestItem
	_check(shell != null, "the lucky shell lies in the grotto")
	if shell == null:
		return
	game.player.position = shell.position
	var found := await _wait_until(
		func() -> bool: return GameState.has_flag(&"lucky_shell_found"), 30
	)
	_check(found, "walking over the lucky shell picks it up")


# The push-block puzzle in the old shrine: walking into a stone pushes it a
# tile, a pillar stops it, a stone pushed onto a socket drops in for good,
# and filling every socket breaks the seal. Starts the shrine room.
func _check_shrine_puzzle(shrine_path: String) -> void:
	await _stop_game()
	await _start_game(shrine_path, &"North")
	_remove_enemies()
	var west := _find_actor("PushBlock") as PushBlock
	var east := _find_actor("PushBlock2") as PushBlock
	var start := west.position
	game.player.position = start + Vector2(0, -24)
	Input.action_press(&"move_down")
	var moved := await _wait_until(func() -> bool: return west.position.y > start.y + 31.0, 120)
	Input.action_release(&"move_down")
	_check(moved, "walking into a stone pushes it one tile")
	await _frames(20)
	_check(east.push(Vector2.RIGHT), "a stone slides along the floor")
	await _wait_until(func() -> bool: return not east.is_busy(), 60)
	_check(not east.push(Vector2.RIGHT), "a pillar stops a stone")
	for _i: int in 4:
		await _wait_until(func() -> bool: return not west.is_busy(), 60)
		west.push(Vector2.LEFT)
	await _frames(40)
	_check(GameState.has_flag(&"shrine_socket_west"), "a stone pushed onto a socket drops in")
	_check(not is_instance_valid(west), "the stone sinks into the socket")
	for node: Node in get_tree().get_nodes_in_group(&"block_sockets"):
		(node as BlockSocket).fill()
	await _frames(5)
	_check(GameState.has_flag(&"shrine_seal"), "filling every socket breaks the old seal")
	await _stop_game()
	await _start_game(shrine_path, &"North", false)
	_check(_find_actor("PushBlock") == null, "a stone in a socket stays there")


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


func _find_actor(node_name: String) -> Node:
	return game.room.get_node(^"Actors").find_child(node_name, false, false)


# Presses Enter until the dialogue box has shown every line and closed.
func _close_dialogue() -> void:
	await get_tree().create_timer(DialogueBox.START_DELAY + 0.05).timeout
	for _i: int in 40:
		if not is_instance_valid(game.get_dialogue_box()):
			break
		_press_key(KEY_ENTER)
		await _frames(1)
	# The Game lets the world go on a moment after the box closes.
	await get_tree().create_timer(0.2).timeout
	await _frames(2)


func _remove_enemies() -> void:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()


func _lots_of_hearts() -> void:
	GameState.max_health = 50
	GameState.restore_full_health()


func _on_victory_reached() -> void:
	_victory_seen = true
