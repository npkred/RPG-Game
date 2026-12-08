class_name SideAreaTests
extends LevelTests
## The longer game checks of the areas off the main path: the woods, the
## hollow, the old mine, the hatchery, the crypt, the Proving Ring, the
## Old Well, fishing on the Sunny Shore and the Gull Cliffs.
## tests/run_tests.gd extends this script; this one extends
## tests/level_tests.gd, which extends tests/creature_tests.gd, which extends
## tests/game_test_base.gd (what every test shares).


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
	await _check_archery()


# Rowan's archery range in the woods: only arrows count on a target, the
# first hit starts the clock, time running out sets every target up again,
# and hitting all of them in time wins Rowan's quiver: the bow then shoots
# three arrows at once.
func _check_archery() -> void:
	var archery := _find_actor("ArcheryRange") as ArcheryRange
	if archery == null:
		_check(false, "Rowan's archery range stands in the woods")
		return
	var targets := archery.targets()
	_check(targets.size() == 8, "the range has eight targets (%d)" % targets.size())
	if targets.is_empty():
		return
	var first := targets[0]
	first.take_hit(1, first.position, &"sword")
	_check(not first.is_hit and not archery.is_running(), "a sword does not count on a target")
	await _frames(30)
	game.player.position = first.position + Vector2(-80, 0)
	await _frames(2)
	game.player.shoot_arrow(Vector2.RIGHT)
	var hit := await _wait_until(func() -> bool: return first.is_hit, 60)
	_check(hit and archery.is_running(), "an arrow hits a target and starts the clock")
	_check(archery.targets_left() == targets.size() - 1, "the range counts the targets left")
	_check(game.get_hud().current_message().contains("CLOCK"), "a message says the clock runs")
	archery.time_left = 0.05
	await _frames(5)
	_check(not archery.is_running() and not first.is_hit, "when time is up the targets stand up")
	_check(game.get_hud().current_message().contains("TIME IS UP"), "a message says time is up")
	for target: ArcheryTarget in targets:
		target.take_hit(1, target.position, &"arrow")
	await _frames(2)
	_check(archery.is_won(), "hitting every target in time wins the range")
	_check(GameState.has_item(Items.QUIVER), "Rowan's quiver is the prize")
	_check(Items.icon(Items.QUIVER) != null, "the quiver has an icon for the HUD")
	for old: Node in game.room.get_node(^"Actors").find_children("*", "Arrow", false, false):
		old.free()
	await _frames(30)
	game.player.shoot_arrow(Vector2.UP)
	var arrows := game.room.get_node(^"Actors").find_children("*", "Arrow", false, false)
	_check(arrows.size() == 3, "with the quiver the bow shoots three arrows (%d)" % arrows.size())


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
# a rotten plank shakes under the hero, breaks, and is back later, and heat
# from the lava carries a gliding hero up to a hidden nook.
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
	# Heat rises over the first pit: with the cloak the hero rides it up and
	# glides into the nook in the rock, where Doran hid his savings.
	var heat := _find_actor("RisingHeat") as Updraft
	_check(heat != null, "heat rises over the mine's first lava pit")
	if heat == null:
		return
	GameState.give_item(Items.FEATHER_CLOAK, 1, false)
	await _drop_from(heat.global_position + Vector2(0, -6 * 32), 1, true)
	var up := await _ride_up(heat)
	_check(up, "the heat carries a gliding hero up (y %.0f)" % game.player.global_position.y)
	Input.action_press(&"move_left")
	var got := await _wait_until(func() -> bool: return GameState.has_flag(&"mine_savings"), 240)
	Input.action_release(&"move_left")
	Input.action_release(&"jump")
	_check(got, "from the top of the heat the hero glides into the nook with the savings")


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
# hollow, the mine, Doran's quest, the seer, the hatchery, the crypt and more.
func _check_side_areas() -> void:
	await _check_woods(VILLAGE, WOODS)
	await _stop_game()
	await _check_hollow(WOODS, HOLLOW, MINE)
	await _stop_game()
	await _check_mine(MINE)
	await _stop_game()
	await _check_doran(VILLAGE, MINE)
	await _stop_game()
	await _check_seer(VILLAGE)
	await _stop_game()
	await _check_hatchery(LAIR, HATCHERY)
	await _stop_game()
	await _check_crypt(SHRINE, CRYPT, COTTAGE)
	await _stop_game()
	await _check_ring(SHRINE, RING)
	await _stop_game()
	await _check_well(VILLAGE, WELL)
	await _stop_game()
	await _check_den(WELL, DEN)
	await _stop_game()
	await _check_fishing(BEACH)
	await _stop_game()
	await _check_cliffs(BEACH, CLIFFS)
	await _stop_game()
	await _check_glide_pieces()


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
# Once all four burn the kneeling knight rises (tests/story_tests.gd), and
# when it falls the crypt seal breaks on a heart container.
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
	var warden := _find_actor("CryptWarden") as CryptWarden
	_remove_enemies(warden)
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
			_check(hint.contains("3 BRAZIERS"), "the knight stirs: 3 braziers are left")
			var warm := (game.room.get_node(^"Darkness") as Darkness).light_spots().filter(
				func(spot: Vector4) -> bool: return spot.w > 0.5
			)
			_check(warm.size() == 2, "the lantern and the lit brazier give firelight")
	var woke := await _wait_until(func() -> bool: return warden != null and warden.is_awake(), 240)
	_check(woke and gate != null and not gate.is_open(), "the braziers wake it; the seal holds")
	if warden != null:
		warden.die()
	var opened := await _wait_until(func() -> bool: return gate == null or gate.is_open(), 30)
	_check(opened, "the crypt seal breaks once the Crypt Warden falls")
	var dark := game.room.get_node(^"Darkness") as Darkness
	var lifted := await _wait_until(dark.is_lifted, 240)
	_check(lifted, "with all four braziers burning the dark fades and the whole crypt is lit")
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
	var shade_now := game.room.get_node(^"Darkness") as Darkness
	_check(shade_now.is_lifted(), "the crypt stays lit on the next visit")


# The Proving Ring, east of the shrine: striking the gong shuts the doorway
# and sends three waves of foes, one after another. Once the last one falls
# the trial is won for good: the doorway opens, and so does the gate in front
# of the prize, a piece of heart.
func _check_ring(shrine_path: String, ring_path: String) -> void:
	await _start_game(shrine_path, &"Ring")
	_remove_enemies()
	Input.action_press(&"move_right")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == ring_path and not game.is_busy(), 120
	)
	Input.action_release(&"move_right")
	_check(arrived, "the shrine's garden leads east to the Proving Ring")
	if not arrived:
		return
	_lots_of_hearts()
	var gong := _find_actor("TrialGong") as TrialGong
	var door := _find_actor("TrialDoor") as EnergyGate
	var prize_gate := _find_actor("PrizeGate") as EnergyGate
	var first := _find_actor("Wave1") as Node2D
	if gong == null or door == null or prize_gate == null or first == null:
		_check(false, "the ring has a gong, a doorway gate, a prize gate and waves")
		return
	_check(gong.wave_count() == 3, "the trial has three waves (%d)" % gong.wave_count())
	_check(not door.visible and not first.visible, "the doorway is open and no foe is out")
	GameState.give_item(Items.SWORD)
	game.player.position = gong.position + Vector2(0, 24)
	game.player.facing = Vector2.UP
	await _frames(2)
	game.player.start_attack()
	var started := await _wait_until(gong.is_running, 30)
	_check(started, "a sword swing at the gong starts the trial")
	if not started:
		return
	_check(door.visible, "the doorway shuts while the trial is on")
	_check(game.get_hud().current_message().contains("BEGINS"), "a message says it begins")
	for wave: int in 3:
		var out := await _wait_until(
			func() -> bool: return gong.wave_index == wave and gong.foes_left() > 0, 200
		)
		_check(out, "wave %d comes" % (wave + 1))
		if not out:
			return
		if wave > 0:
			var says := game.get_hud().current_message()
			_check(
				says.contains("WAVE %d OF 3" % (wave + 1)), "a message names wave %d" % (wave + 1)
			)
		_check(not gong.is_won(), "the trial is not won before its last wave falls")
		var holder := game.room.get_node(^"Actors").get_child(first.get_index() + wave)
		for enemy: Enemy in game.room.enemies():
			if holder.is_ancestor_of(enemy):
				enemy.die()
	var won := await _wait_until(gong.is_won, 120)
	_check(won and GameState.has_flag(&"ring_trial"), "beating the last wave wins the trial")
	_check(game.get_hud().current_message().contains("WON"), "a message says the trial is won")
	var opened := await _wait_until(
		func() -> bool: return door.is_open() and prize_gate.is_open(), 60
	)
	_check(opened, "the doorway and the prize gate open")
	var piece := _find_actor("HeartPiece") as HeartPiece
	if piece == null or piece.pickup_id != &"ring_piece":
		_check(false, "the prize is a piece of heart")
		return
	await _frames(60)
	game.player.position = piece.position + Vector2(0, 40)
	Input.action_press(&"move_up")
	var got := await _wait_until(func() -> bool: return GameState.has_flag(&"ring_piece"), 90)
	Input.action_release(&"move_up")
	_check(got, "the hero walks through the open gate and takes the prize")
	await _stop_game()
	await _start_game(ring_path, &"West", false)
	gong = _find_actor("TrialGong") as TrialGong
	_check(gong != null and gong.is_won(), "the trial stays won")
	_check(_find_actor("Wave1") == null and _find_actor("TrialDoor") == null, "no foes, no gates")
	if gong != null:
		gong.take_hit(1, gong.position + Vector2(0, 30), &"sword")
		await _frames(2)
		var says := game.get_hud().current_message()
		_check(says.contains("ALREADY WON") and not gong.is_running(), "the gong only rings now")


# The Old Well, down the rope of the village well: a springboard throws the
# hero up onto the plank above; held jump throws them high enough for the
# plank with the big bomb bag, which lets the hero carry more bombs (also
# after loading). Jumping up into the shaft climbs back out.
func _check_well(village_path: String, well_path: String) -> void:
	await _start_game(village_path, &"Well")
	_remove_enemies()
	Input.action_press(&"move_up")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == well_path and not game.is_busy(), 120
	)
	Input.action_release(&"move_up")
	_check(arrived, "walking into the village well climbs down into the Old Well")
	if not arrived:
		return
	_lots_of_hearts()
	_remove_enemies()
	var boards: Array[Springboard] = []
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is Springboard:
			boards.append(node as Springboard)
	_check(boards.size() == 5, "the well has five springboards (%d)" % boards.size())
	if boards.size() != 5:
		return
	# The one on the floor throws the hero up onto the plank 5 tiles higher.
	var floor_board := boards[0]
	game.player.global_position = floor_board.global_position + Vector2(0, -40)
	game.player.velocity = Vector2.ZERO
	var thrown := await _wait_until(func() -> bool: return floor_board.bounces > 0, 60)
	await _frames(2)
	var speed := -game.player.velocity.y
	_check(thrown and speed > 500.0, "a springboard throws the hero up (%.0f)" % speed)
	var plank_y := floor_board.global_position.y - 5 * 32
	var up := await _wait_until(func() -> bool: return _standing_at(plank_y), 150)
	_check(up, "the hero lands on the plank five tiles up")
	# Held jump: high enough for the bomb bag's plank, 7 tiles up.
	var high_board := boards[4]
	game.player.global_position = high_board.global_position + Vector2(0, -40)
	game.player.velocity = Vector2.ZERO
	await _frames(12)
	Input.action_press(&"jump")
	var bag_y := high_board.global_position.y - 7 * 32
	var high := await _wait_until(func() -> bool: return _standing_at(bag_y), 180)
	Input.action_release(&"jump")
	_check(high, "with jump held, a springboard throws the hero up to the bomb bag")
	GameState.bombs = GameState.MAX_BOMBS
	Input.action_press(&"move_right")
	var got := await _wait_until(func() -> bool: return GameState.has_flag(&"well_bomb_bag"), 90)
	Input.action_release(&"move_right")
	_check(got and GameState.has_item(Items.BOMB_BAG), "the chest up there holds the big bomb bag")
	var full := GameState.MAX_BOMBS + Items.BOMB_BAG_FILL
	_check(GameState.bombs == full, "the bag comes with bombs in it (%d)" % GameState.bombs)
	GameState.give_item(Items.BOMBS, 50, false)
	_check(GameState.bombs == GameState.BAG_BOMBS, "with the bag the hero carries 40 bombs")
	GameState.save_game()
	GameState.load_game()
	_check(GameState.bombs == GameState.BAG_BOMBS, "the 40 bombs are still there after loading")
	# Out again: from the landing, a jump up into the shaft.
	await _frames(30)
	game.player.global_position = Vector2(10 * 32 + 16, 8 * 32 - 2)
	game.player.velocity = Vector2.ZERO
	await _frames(10)
	Input.action_press(&"jump")
	var out := await _wait_until(
		func() -> bool: return game.room.scene_file_path == village_path and not game.is_busy(), 120
	)
	Input.action_release(&"jump")
	_check(out, "jumping up into the shaft climbs back out to the village")


# The cracked wall at the foot of the Old Well breaks with a bomb's blast,
# and the doorway behind it leads into the Hopper Den. The Great Hopper there
# leaps at the hero; its landing sends a shockwave along the floor both ways,
# and a shockwave hurts. Badly hurt, it calls small hoppers. Beaten, it
# leaves a heart container, its brood falls with it, and it stays beaten.
func _check_den(well_path: String, den_path: String) -> void:
	await _start_game(well_path, &"Top")
	_remove_enemies()
	_lots_of_hearts()
	var wall := _find_actor("CrackedWall") as CrackedWall
	_check(wall != null, "the Old Well has a cracked wall")
	if wall == null:
		return
	wall.take_hit(1, wall.global_position, &"bomb")
	_check(GameState.has_flag(&"den_wall"), "a bomb's blast breaks it")
	game.player.global_position = Vector2(2 * 32 + 16, 28 * 32 - 2)
	game.player.velocity = Vector2.ZERO
	await _frames(10)
	Input.action_press(&"move_left")
	var inside := await _wait_until(
		func() -> bool: return game.room.scene_file_path == den_path and not game.is_busy(), 180
	)
	Input.action_release(&"move_left")
	_check(inside, "the doorway behind it leads into the Hopper Den")
	var boss := _find_actor("GreatHopper") as GreatHopper
	_check(boss != null, "the Great Hopper lairs in the den")
	if boss == null:
		return
	boss.contact_damage = 0
	_check(_find_actor("EnergyGate") != null, "an alien seal shuts the doorway behind the hero")
	var landed := await _wait_until(func() -> bool: return boss.waves_sent >= 2, 300)
	_check(landed and boss.leaps > 0, "it leaps at the hero, and its landing sends shockwaves")
	await _check_shockwave(boss)
	for _i: int in boss.max_health - ceili(boss.max_health / 2.0):
		boss.take_hit(1, boss.global_position, &"sword")
	_check(boss.is_angry(), "half its health gone, it gets angry")
	var called := await _wait_until(func() -> bool: return boss.brood_called > 0, 600)
	var brood := boss.brood()
	_check(called and not brood.is_empty(), "angry, it calls small hoppers")
	for _i: int in boss.health:
		boss.take_hit(1, boss.global_position, &"sword")
	await _frames(3)
	_check(not is_instance_valid(boss), "the Great Hopper can be beaten")
	_check(GameState.has_flag(&"great_hopper"), "and it stays beaten")
	var fallen := brood.all(func(hopper: Variant) -> bool: return not is_instance_valid(hopper))
	_check(fallen, "its brood falls with it")
	_check(_find_actor("HeartContainer") != null, "it leaves a heart container")
	var open := await _wait_until(func() -> bool: return GameState.has_flag(&"den_seal"), 120)
	_check(open, "and the seal opens")
	await _stop_game()
	await _start_game(den_path, &"Well", false)
	_check(_find_actor("GreatHopper") == null, "a beaten Great Hopper does not come back")


# The boss's shockwaves run along the floor, from where it landed; one sent at
# the hero (once the hero can be hurt again) costs a heart.
func _check_shockwave(boss: GreatHopper) -> void:
	var wave: EnemyShot = null
	for node: Node in boss.get_parent().get_children():
		if node is EnemyShot:
			wave = node as EnemyShot
	var low := wave != null and absf(wave.global_position.y - boss.global_position.y) < 2.0
	_check(low and absf(wave.direction.y) < 0.01, "the shockwaves run along the floor")
	await _wait_until(
		func() -> bool: return game.player.is_on_floor() and not game.player.is_invincible(), 120
	)
	var health := GameState.health
	var middle := game.room.get_bounds().get_center().x
	var side := signf(middle - game.player.global_position.x)
	var shot := GreatHopper.WAVE_SCENE.instantiate() as EnemyShot
	shot.direction = Vector2(-side, 0.0)
	shot.position = game.player.position + Vector2(side * 96.0, 0.0)
	game.room.add_actor(shot)
	var hurt := await _wait_until(func() -> bool: return GameState.health < health, 90)
	_check(hurt, "a shockwave hurts the hero")


# True when the hero stands on something with their feet at height y.
func _standing_at(y: float) -> bool:
	return game.player.is_on_floor() and absf(game.player.global_position.y - y) < 3.0


# Fishing on the Sunny Shore: the fishing post only says that a rod is needed
# until Maren hands hers over. Then the sword button by the post opens the
# fishing game, and the world waits until Esc puts the rod away.
func _check_fishing(beach_path: String) -> void:
	await _start_game(beach_path, &"North")
	_lots_of_hearts()
	_remove_enemies()
	var spot := _find_actor("FishingSpot") as FishingSpot
	var maren := _find_actor("AnglerMaren") as Villager
	_check(spot != null and maren != null, "Maren and her fishing post are on the shore")
	if spot == null or maren == null:
		return
	game.player.position = spot.position + Vector2(-30, 0)
	await _frames(2)
	var prompt := spot.get_node(^"Prompt") as PixelText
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
		return
	await _check_fishing_game(fishing)
	_check(maren.current_lines() == maren.last_talk, "Maren marvels at the golden carp")
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.25).timeout
	_check(spot.get_game() == null and not get_tree().paused, "Esc puts the rod away")


# The fishing game: pressing before the float goes under scares the fish, a
# bite is hooked with a press, and three presses with the marker in the green
# land the fish (its coins, and the kind is remembered); two misses snap the
# line. The golden carp bites only once the four other fish have been caught,
# and only until it is caught.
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
	fishing.marker = 1.0 if fishing.zone_start < 0.5 else 0.0
	fishing.press()
	var missed := fishing.misses == 1 and fishing.state == FishingGame.State.REEL
	_check(missed, "a press outside the green is a miss")
	_reel_in(fishing)
	_check(fishing.state == FishingGame.State.CAUGHT, "three good pulls land the fish")
	_check(GameState.coins == coins + 3, "a perch is worth 3 coins")
	_check(FishingGame.has_caught("perch"), "the kind of fish caught is remembered")
	await _hook_fish(fishing, all_fish[0])
	for _i: int in FishingGame.MISSES_ALLOWED:
		fishing.marker = 1.0 if fishing.zone_start < 0.5 else 0.0
		fishing.press()
	_check(fishing.state == FishingGame.State.LOST, "two misses snap the line")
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
	coins = GameState.coins
	await _hook_fish(fishing, all_fish[5])
	_reel_in(fishing)
	_check(FishingGame.has_caught("golden_carp"), "the golden carp can be landed")
	_check(GameState.coins == coins + 100, "the golden carp is worth 100 coins")
	_check(not _bites(fishing, "golden_carp"), "the golden carp bites only once")
	_check(fishing.kinds_caught() == Vector2i(5, 6), "the fish log counts the kinds caught")


# Casts if need be, waits for a bite, puts this fish on the line and hooks it.
func _hook_fish(fishing: FishingGame, fish: Dictionary) -> void:
	if fishing.state != FishingGame.State.WAIT:
		fishing.press()
	fishing.time_left = 0.0
	await _wait_until(func() -> bool: return fishing.state == FishingGame.State.BITE, 10)
	fishing.fish = fish
	fishing.press()


# Presses with the marker in the green until the fish is landed.
func _reel_in(fishing: FishingGame) -> void:
	for _i: int in FishingGame.PULLS_NEEDED:
		fishing.marker = fishing.zone_start + fishing.zone_size / 2.0
		fishing.press()


# True when this fish bites at least once in many tries.
func _bites(fishing: FishingGame, fish_id: String) -> bool:
	for _i: int in 300:
		if str(fishing.pick_fish().get("id", "")) == fish_id:
			return true
	return false


# The Gull Cliffs, through the gap in the shore's west cliff. Rising wind over
# the alien vent does nothing without the feather cloak. The cloak waits in a
# chest on the high outcrop; with it, holding jump while falling glides, and
# the wind carries a gliding hero up. The way to the west cliff top: glide
# from the outcrop into the wind, ride it up, and glide over to the cliff.
func _check_cliffs(beach_path: String, cliffs_path: String) -> void:
	await _start_game(beach_path, &"Cliffs")
	_remove_enemies()
	Input.action_press(&"move_left")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == cliffs_path and not game.is_busy(), 120
	)
	Input.action_release(&"move_left")
	_check(arrived, "the gap in the shore's west cliff leads to the Gull Cliffs")
	if not arrived:
		return
	_lots_of_hearts()
	_remove_enemies()
	await _check_alien_skimmer()
	var draft := _find_actor("Updraft") as Updraft
	var glide := game.player.get_node(^"Glide") as HeroGlide
	_check(draft != null and glide != null, "the cliffs have an updraft, and the hero can glide")
	if draft == null or glide == null:
		return
	var in_wind := draft.global_position + Vector2(0, -8 * 32)
	# Without the cloak the wind does nothing: the hero just falls.
	var fell := await _drop_from(in_wind, 30, true) > 60.0
	_check(fell and not glide.gliding, "without the feather cloak the wind does not lift the hero")
	Input.action_release(&"jump")
	game.player.global_position = Vector2(38 * 32, 13 * 32 - 2)
	game.player.velocity = Vector2.ZERO
	Input.action_press(&"move_right")
	var got := await _wait_until(func() -> bool: return GameState.has_flag(&"cliffs_cloak"), 120)
	Input.action_release(&"move_right")
	_check(got and GameState.has_item(Items.FEATHER_CLOAK), "the outcrop's chest holds the cloak")
	await _wait_until(func() -> bool: return not game.is_busy(), 120)
	# Gliding: a slow fall while jump is held, a fast one without.
	var open_air := Vector2(12 * 32 + 16, 3 * 32)
	var plain := await _drop_from(open_air, 40, false)
	var slow := await _drop_from(open_air, 40, true)
	var spread := glide.gliding
	var text := "with jump held the cloak glides (%.0f px, not %.0f)" % [slow, plain]
	_check(spread and slow < plain * 0.6, text)
	var rise := -await _drop_from(in_wind, 60, true)
	Input.action_release(&"jump")
	_check(rise > 64.0, "the wind carries a gliding hero up (%.0f px)" % rise)
	await _check_glide_route(draft)


# From the outcrop's edge: a jump and a glide into the wind, a ride up to its
# top, and a glide onto the west cliff top with the heart container's chest.
func _check_glide_route(draft: Updraft) -> void:
	game.player.global_position = Vector2(33 * 32 + 12, 13 * 32 - 2)
	game.player.velocity = Vector2.ZERO
	await _frames(20)
	Input.action_press(&"move_left")
	Input.action_press(&"jump")
	var reached := await _wait_until(func() -> bool: return draft.covers(_hero_spot()), 300)
	_check(reached, "a glide from the outcrop reaches the wind over the vent")
	var up := reached and await _ride_up(draft)
	_check(up, "the wind carries the hero up to its top")
	Input.action_press(&"move_left")
	var cliff_y := 8 * 32.0
	var landed := await _wait_until(func() -> bool: return _standing_at(cliff_y), 240)
	_check(landed, "from there the hero glides onto the west cliff top")
	var got := await _wait_until(func() -> bool: return GameState.has_flag(&"cliffs_heart"), 180)
	Input.action_release(&"move_left")
	Input.action_release(&"jump")
	_check(got, "the chest on the cliff top can be reached")


# A room with a living boss seals its exits with an energy gate (src/world/
# room.gd) until the boss falls; an exit that has its own gate waiting for
# the boss keeps just that one.
func test_boss_rooms_seal_their_exits() -> void:
	await _start_game(LAIR, &"West")
	_lots_of_hearts()
	var seal := _find_actor("BossSeal") as EnergyGate
	_check(seal != null, "the lair's way back to the fields is sealed while the brute lives")
	if seal == null:
		return
	await _frames(3)
	_check(game.get_hud().current_message().contains("SEAL"), "a message says the way out is shut")
	var brute := _find_actor("HornedBrute") as Enemy
	if brute != null:
		brute.queue_free()
	game.player.position = Vector2(112, 248)
	Input.action_press(&"move_left")
	await _frames(60)
	Input.action_release(&"move_left")
	_check(game.room.scene_file_path == LAIR, "walking into the seal does not leave the room")
	GameState.defeat_boss(&"horned_brute")
	var seal_ref: WeakRef = weakref(seal)
	var gone := await _wait_until(func() -> bool: return seal_ref.get_ref() == null, 120)
	_check(gone, "the seal shuts down once the boss falls")
	Input.action_press(&"move_left")
	var left := await _wait_until(func() -> bool: return game.room.scene_file_path == FIELDS, 180)
	Input.action_release(&"move_left")
	_check(left, "then the way back to the fields is open")
	await _stop_game()
	await _start_game(LAIR, &"West", false)
	_check(_find_actor("BossSeal") == null, "a beaten boss's room is not sealed again")
	await _stop_game()
	await _start_game(HOLLOW, &"South")
	var gates := _gates()
	_check(
		gates == ["BossSeal", "EnergyGate"],
		"the Hollow seals its south way with one gate (%s)" % [gates]
	)
	await _stop_game()
	await _start_game(DEN, &"Well")
	_check(_gates() == ["EnergyGate"], "the Hopper Den keeps only its own seal (%s)" % [_gates()])
	await _stop_game()
	await _start_game(CORE, &"South")
	_check(_gates() == ["BossSeal"], "the Overmind's core is sealed (%s)" % [_gates()])
	await _stop_game()


# The names of the energy gates in the room, sorted.
func _gates() -> Array[String]:
	var names: Array[String] = []
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is EnergyGate and not node.is_queued_for_deletion():
			names.append(String(node.name))
	names.sort()
	return names
