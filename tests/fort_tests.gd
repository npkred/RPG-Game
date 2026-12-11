class_name FortTests
extends IsleTests
## Game tests for Blackgale Rock and Blackgale Fort (docs/STORY.md, chapter
## 6): the boat from the fourth pier, the storm, the cannons, the locked
## gates, Bosun Wren and Captain Vex. tests/run_tests.gd runs them with the
## rest.


# The boat at the end of the fourth pier waits until the Great Lighthouse is
# lit, then rows to Blackgale Rock, where it always storms.
func test_boats_to_blackgale() -> void:
	await _start_game(SUNHAVEN, &"Pier4")
	var boat := _find_actor("BoatFort") as RowBoat
	_check(boat != null and not boat.visible, "the boat to Blackgale waits for the lighthouse")
	if boat == null:
		await _stop_game()
		return
	GameState.set_flag(&"lighthouse_lit")
	await _frames(3)
	_check(boat.visible, "then it waits at the end of the fourth pier")
	_check(boat.can_talk_with(game.player), "the hero steps off the pier right next to it")
	boat.start_talking()
	var there := func() -> bool:
		return game.room.scene_file_path == BLACKGALE and not game.is_busy()
	_check(await _wait_until(there, 180), "the boat rows the hero to Blackgale Rock")
	_check(game.room.stormy and game.room.outdoors, "a storm rages over the rock")
	var home := _find_actor("BoatHome") as RowBoat
	_check(home != null and home.can_talk_with(game.player), "a boat waits there to row back")
	_check(home != null and home.target_entry == &"Pier4", "back to the fourth pier")
	await _stop_game()


# A cannon fires only while the hero is in reach. A cannonball batted back
# with the sword flies home and wrecks its cannon; so does a bomb.
func test_cannons() -> void:
	await _start_game(FORT_ARMORY, &"West")
	_remove_enemies()
	_lots_of_hearts()
	var first := _find_actor("Cannon1") as Cannon
	var second := _find_actor("Cannon2") as Cannon
	_check(first != null and second != null, "cannons line the north wall of the armory")
	if first == null or second == null:
		await _stop_game()
		return
	game.player.position = first.position + Vector2(0, 128)
	var fired := func() -> bool: return first.shots > 0
	_check(await _wait_until(fired, 240), "a cannon fires while the hero is in reach")
	var ball := _find_actor_of(EnemyShot) as EnemyShot
	_check(ball != null and ball.direction.y > 0.0, "the cannonball flies down the room")
	if ball != null:
		_check(ball.bat_back(), "the sword can bat a cannonball back")
		var first_ref: WeakRef = weakref(first)
		var wrecked := func() -> bool: return first_ref.get_ref() == null
		_check(await _wait_until(wrecked, 120), "the batted ball flies home and wrecks its cannon")
	second.take_hit(1, second.position + Vector2(0, 40), &"bomb")
	await _frames(2)
	_check(not is_instance_valid(second), "a bomb wrecks a cannon too")
	await _stop_game()


# The cell gate in the armory takes a common key from the chest beside it.
# Bosun Wren, freed, gives two potions and the captain's key, the only key
# that fits the keep gate in the yard.
func test_fort_keys_and_wren() -> void:
	await _start_game(FORT_YARD, &"South")
	_remove_enemies()
	var keep := _find_actor("KeepGate") as LockedGate
	_check(keep != null and keep.is_shut(), "the keep gate is locked")
	if keep == null:
		await _stop_game()
		return
	GameState.keys = 1
	game.player.position = keep.position + Vector2(0, 10)
	await _frames(10)
	_check(keep.is_shut() and GameState.keys == 1, "a common key does not fit it")
	game.load_room(FORT_ARMORY, &"West")
	await _frames(3)
	_remove_enemies()
	GameState.keys = 0
	var cell := _find_actor("CellGate") as LockedGate
	var wren := _find_actor("BosunWren") as Villager
	var chest := _find_actor("KeyChest") as Chest
	_check(cell != null and cell.is_shut(), "a locked cell stands in the armory")
	_check(wren != null and chest != null, "with Bosun Wren inside and a chest close by")
	if cell == null or wren == null or chest == null:
		await _stop_game()
		return
	game.player.position = cell.position + Vector2(0, -38)
	await _frames(5)
	_check(wren.can_talk_with(game.player), "Wren can talk through the bars")
	game.player.position = cell.position + Vector2(0, -100)
	await _frames(3)
	chest.open()
	_check(GameState.keys == 1, "the chest holds a key")
	game.player.position = cell.position + Vector2(0, -38)
	var opened := func() -> bool: return GameState.has_flag(&"fort_cell_gate")
	_check(await _wait_until(opened, 60), "the key opens the cell")
	_check(GameState.keys == 0, "and the key is used up")
	await _frames(40)
	var potions := GameState.potions
	game.player.position = wren.position + Vector2(0, -30)
	await _frames(3)
	wren.start_talking()
	await _close_dialogue()
	_check(GameState.has_flag(&"captains_key"), "Wren hands over the captain's key")
	_check(GameState.potions == potions + 2, "and two potions")
	game.load_room(FORT_YARD, &"North")
	await _frames(3)
	_remove_enemies()
	keep = _find_actor("KeepGate") as LockedGate
	if keep != null:
		game.player.position = keep.position + Vector2(0, 40)
		await _frames(3)
		game.player.position = keep.position + Vector2(0, 10)
	var keep_open := func() -> bool: return GameState.has_flag(&"fort_keep_gate")
	_check(await _wait_until(keep_open, 60), "the captain's key opens the keep gate")
	await _stop_game()


# Captain Vex parries blows from the front, but is slow to turn: a blow from
# behind lands. A slash hurts the hero; after it Vex stands open. A third of
# Vex's health gone sends Vex to one knee to call two of the crew. Beaten,
# Vex leaves a heart container and the storm seal breaks.
func test_captain_vex() -> void:
	await _start_game(FORT_DECK, &"South")
	_lots_of_hearts()
	var boss := _find_actor("CaptainVex") as CaptainVex
	_check(boss != null, "Captain Vex waits on the roof of the keep")
	if boss == null:
		await _stop_game()
		return
	var seal := _find_actor("BossSeal") as EnergyGate
	_check(seal != null and not seal.is_open(), "a storm seal shuts the stairs")
	boss.guard_time = 99.0
	game.player.position = boss.position + Vector2(-90, 0)
	await _frames(20)
	_check(boss.facing() < 0.0 and boss.is_guarding(), "Vex faces the hero, cutlass up")
	var health := boss.health
	await _swing_at(boss)
	_check(boss.parried > 0 and boss.health == health, "a blow from the front is parried")
	boss.state = CaptainVex.State.GUARD
	var hero := game.player
	hero.position = boss.position + Vector2(-60, 0)
	await _frames(3)
	boss.position = hero.position + Vector2(-48, 0)
	hero.facing = Vector2.LEFT
	hero.protect(1.0)
	await _frames(2)
	_check(boss.facing() < 0.0, "Vex has not turned round yet")
	hero.start_attack()
	await _frames(int(hero.attack_time * 60.0) + 4)
	_check(boss.health < health, "a blow from behind lands")
	await _frames(40)
	_check(boss.facing() > 0.0, "then Vex turns round")
	hero.position = boss.position + Vector2(40, 0)
	hero.velocity = Vector2.ZERO
	var before := GameState.health
	boss.start_slash()
	var slashed := func() -> bool: return boss.slashes > 0
	_check(await _wait_until(slashed, 60), "Vex raises the cutlass and slashes")
	var hurt := func() -> bool: return GameState.health < before
	_check(await _wait_until(hurt, 30), "the slash hurts a hero in front")
	var open := func() -> bool: return boss.state == CaptainVex.State.OPEN
	_check(await _wait_until(open, 60), "then Vex stands open")
	health = boss.health
	await _swing_at(boss)
	_check(boss.health < health, "and a blow from the front lands")
	boss.health = boss.max_health * 2 / 3 + 1
	boss.take_hit(2, boss.position + Vector2(-40, 0), &"bomb")
	_check(boss.state == CaptainVex.State.KNEEL, "a third of Vex's health gone, Vex kneels")
	_check(boss.crew_called == 2, "and whistles up two of the crew")
	await _frames(3)
	var crew := get_tree().get_nodes_in_group(&"enemies").filter(
		func(foe: Node) -> bool: return foe is ShieldBearer
	)
	_check(crew.size() >= 2, "two corsairs come running")
	_remove_enemies(boss)
	boss.health = 1
	boss.take_hit(1, boss.position + Vector2(-40, 0), &"bomb")
	var gone := func() -> bool: return GameState.has_flag(&"captain_vex")
	_check(await _wait_until(gone, 240), "Captain Vex falls")
	if seal != null:
		_check(await _wait_until(seal.is_open, 120), "and the storm seal breaks")
	var heart := func() -> bool: return _find_actor_of(HeartContainer) != null
	_check(await _wait_until(heart, 240), "Vex leaves a heart container")
	await _stop_game()
