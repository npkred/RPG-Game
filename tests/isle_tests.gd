class_name IsleTests
extends LifeTests
## Game checks of the islands out at sea and their temples: the boats at
## the ends of the Sunhaven piers, Verdant Isle, the Jungle Temple (its power
## crystals and gate, the push block that opens the bow's nook) and
## Thornmaw, who guards the Jungle Sun Shard; Coral Isle, the Tide Temple
## (bombs, cracked walls and the block for the rune socket) and King Pincer,
## who guards the Tide Sun Shard; Ember Isle, its lava, the Ember Temple
## (burning arrows, its braziers and gate, the wind boots) and Cinderhulk,
## who guards the Ember Sun Shard. tests/run_tests.gd extends this script;
## this one extends tests/life_tests.gd.


# The boat at the end of the first pier waits until Tamsin has sent Hydra
# out; the sword button next to it rows to Verdant Isle, and the boat there
# rows back to the pier.
func test_boats_to_verdant_isle() -> void:
	await _start_game(SUNHAVEN, &"Pier1")
	var boat := _find_actor("BoatVerdant") as RowBoat
	_check(boat != null and not boat.visible, "the boat to Verdant Isle waits for the sword")
	if boat == null:
		await _stop_game()
		return
	GameState.set_flag(&"tamsin_sword")
	await _frames(3)
	_check(boat.visible, "then it waits at the end of the first pier")
	_check(boat.can_talk_with(game.player), "the hero steps off the pier right next to it")
	boat.start_talking()
	var there := func() -> bool: return game.room.scene_file_path == VERDANT and not game.is_busy()
	_check(await _wait_until(there, 180), "the boat rows the hero to Verdant Isle")
	var home := _find_actor("BoatHome") as RowBoat
	_check(home != null and home.can_talk_with(game.player), "a boat waits there to row back")
	if home != null:
		home.start_talking()
		var back := func() -> bool:
			return game.room.scene_file_path == SUNHAVEN and not game.is_busy()
		_check(await _wait_until(back, 180), "and rows back to the first pier")
		var pier := game.room.get_node(^"Entries/Pier1") as Node2D
		_check(game.player.position.distance_to(pier.position) < 4.0, "where the hero steps off")
	await _stop_game()


# The hall's gate stays shut until both power crystals are shattered with
# arrows. In the bow chamber the block pushed onto the socket opens the
# nook's gate, and its chest holds the bow.
func test_jungle_temple() -> void:
	await _start_game(JUNGLE_BOW, &"West")
	_remove_enemies()
	var gate := _find_actor("Gate") as EnergyGate
	var block := _find_actor("Block") as PushBlock
	_check(gate != null and not gate.is_open(), "the nook's gate is shut at first")
	if block == null or gate == null:
		await _stop_game()
		return
	# Push the block right, onto the socket.
	game.player.position = block.position + Vector2(-34, 0)
	_hold(&"move_right", true)
	var sunk := func() -> bool: return GameState.has_flag(&"jungle_socket")
	_check(await _wait_until(sunk, 600), "the block slides onto the socket and drops in")
	_hold(&"move_right", false)
	_check(await _wait_until(gate.is_open, 120), "and the nook's gate opens")
	var chest := _find_actor("BowChest") as Chest
	_check(chest != null and chest.item_id == Items.BOW, "the chest in the nook holds the bow")
	await _stop_game()
	await _start_game(JUNGLE_HALL, &"South")
	_remove_enemies()
	var hall_gate := _find_actor("Gate") as EnergyGate
	_check(hall_gate != null and not hall_gate.is_open(), "the hall's north gate is shut")
	for crystal_name: String in ["CrystalWest", "CrystalEast"]:
		var crystal := _find_actor(crystal_name) as CrystalBarrier
		_check(crystal != null, "a power crystal stands in an alcove")
		if crystal != null:
			crystal.take_hit(1, crystal.global_position + Vector2(0, 40), &"sword")
			_check(is_instance_valid(crystal), "a sword bounces off the crystal")
			crystal.take_hit(1, crystal.global_position + Vector2(0, 40), &"arrow")
	if hall_gate != null:
		_check(await _wait_until(hall_gate.is_open, 120), "two shattered crystals open the gate")
	await _stop_game()


# Thornmaw seals the lair's door while it lives, can only be hit out of the
# ground, spits seeds and calls vines, and leaves a heart container and the
# Jungle Sun Shard when it falls; the shard moves the main quest on.
func test_thornmaw() -> void:
	await _start_game(JUNGLE_LAIR, &"South")
	_lots_of_hearts()
	var boss := _find_actor("Thornmaw") as Thornmaw
	_check(boss != null, "Thornmaw waits in the lair")
	if boss == null:
		await _stop_game()
		return
	await _frames(5)
	_check(game.room.living_bosses().has(&"thornmaw"), "the lair has a living boss")
	var seal := _find_actor("BossSeal") as EnergyGate
	_check(seal != null and not seal.is_open(), "and a storm seal shuts its door")
	var health := boss.health
	boss.take_hit(1, boss.global_position + Vector2(0, 40), &"sword")
	_check(boss.health == health, "under the ground, nothing hits it")
	boss.surface()
	var up := func() -> bool: return boss.state == Thornmaw.State.UP
	_check(await _wait_until(up, 120), "it bursts out of the ground")
	boss.take_hit(1, boss.global_position + Vector2(0, 40), &"sword")
	_check(boss.health == health - 1, "out of the ground, a sword hurts it")
	var spat := func() -> bool: return boss.fans_fired > 0
	_check(await _wait_until(spat, 240), "it spits a fan of seeds")
	boss.health = 1
	boss.take_hit(1, boss.global_position + Vector2(0, 40), &"sword")
	var gone := func() -> bool: return GameState.has_flag(&"thornmaw")
	_check(await _wait_until(gone, 240), "Thornmaw falls")
	if seal != null:
		_check(await _wait_until(seal.is_open, 120), "and the storm seal breaks")
	var shard := func() -> bool: return _find_actor_of(SunShard) != null
	_check(await _wait_until(shard, 240), "the Jungle Sun Shard lies where it fell")
	var sun_shard := _find_actor_of(SunShard) as SunShard
	if sun_shard != null:
		game.player.global_position = sun_shard.global_position
		var got := func() -> bool: return GameState.has_item(Items.JUNGLE_SHARD)
		_check(await _wait_until(got, 60), "walking over the shard picks it up")
	_check(Items.shards_found() == 1, "one shard of three is found")
	await _stop_game()


# The boat at the end of the second pier waits for the first Sun Shard, then
# rows to Coral Isle, where Old Nerys keeps watch by the pier.
func test_boats_to_coral_isle() -> void:
	await _start_game(SUNHAVEN, &"Pier2")
	var boat := _find_actor("BoatCoral") as RowBoat
	_check(boat != null and not boat.visible, "the boat to Coral Isle waits for the first shard")
	if boat == null:
		await _stop_game()
		return
	GameState.items[Items.JUNGLE_SHARD] = true
	await _frames(3)
	_check(boat.visible, "then it waits at the end of the second pier")
	_check(boat.can_talk_with(game.player), "the hero steps off the pier right next to it")
	boat.start_talking()
	var there := func() -> bool: return game.room.scene_file_path == CORAL and not game.is_busy()
	_check(await _wait_until(there, 180), "the boat rows the hero to Coral Isle")
	var home := _find_actor("BoatHome") as RowBoat
	_check(home != null and home.can_talk_with(game.player), "a boat waits there to row back")
	_check(home != null and home.target_entry == &"Pier2", "back to the second pier")
	_check(_find_actor("OldNerys") is Villager, "Old Nerys lives by the pier")
	await _stop_game()


# The chest by the hall's door holds bombs, and a bomb opens the cracked wall
# in the east. In the deep hall the old block goes up, over the bridge and
# into the rune socket, which opens the hall's south gate; the big bomb bag
# waits behind another cracked wall.
func test_tide_temple() -> void:
	await _start_game(TIDE_HALL, &"North")
	_remove_enemies()
	var chest := _find_actor("BombChest") as Chest
	_check(chest != null and chest.item_id == Items.BOMBS, "a chest in the hall holds bombs")
	if chest != null:
		chest.open()
	_check(GameState.bombs > 0, "and gives the hero bombs")
	var wall := _find_actor("EastWall") as CrackedWall
	_check(wall != null, "a cracked wall shuts the way east")
	if wall != null:
		game.player.position = wall.position + Vector2(-40, -32)
		game.player.facing = Vector2.RIGHT
		await _frames(40)
		_check(game.player.place_bomb() != null, "the hero sets a bomb down by it")
		game.player.position = wall.position + Vector2(-220, -32)
		var opened := func() -> bool: return GameState.has_flag(&"tide_hall_wall")
		_check(await _wait_until(opened, 300), "the blast breaks it")
	var gate := _find_actor("Gate") as EnergyGate
	_check(gate != null and not gate.is_open(), "the south gate is shut")
	await _stop_game()
	await _start_game(TIDE_DEEP, &"West")
	_remove_enemies()
	var block := _find_actor("Block") as PushBlock
	_check(block != null and _find_actor("Socket") is BlockSocket, "a block and a socket")
	if block == null:
		await _stop_game()
		return
	# Up one tile, right along the bridge row, then up into the socket.
	var moves: Array[Vector2] = [Vector2.UP]
	for _i: int in 10:
		moves.append(Vector2.RIGHT)
	moves.append_array([Vector2.UP, Vector2.UP, Vector2.UP])
	var all_moved := true
	for step: Vector2 in moves:
		all_moved = all_moved and block.push(step)
		var still := func() -> bool:
			return GameState.has_flag(&"tide_socket") or not block.is_busy()
		await _wait_until(still, 60)
	_check(all_moved, "the block slides over the bridge")
	_check(GameState.has_flag(&"tide_socket"), "and sinks into the rune socket")
	_check(game.get_hud().current_message().contains("GATE"), "a rumble tells of the gate")
	var alcove := _find_actor("AlcoveWall") as CrackedWall
	if alcove != null:
		alcove.take_hit(1, alcove.position, &"bomb")
	_check(GameState.has_flag(&"tide_alcove_wall"), "a blast opens the alcove")
	var bag := _find_actor("BombBagChest") as Chest
	_check(bag != null and bag.item_id == Items.BOMB_BAG, "where the big bomb bag waits")
	await _stop_game()
	await _start_game(TIDE_HALL, &"South", false)
	await _frames(2)
	_check(_find_actor("Gate") == null, "back in the hall, the gate is gone")
	_check(GameState.has_flag(&"tide_gate"), "for good")
	await _stop_game()


# King Pincer seals the lair's door while it lives. Sword and arrow clang off
# its shell, a bomb still hurts; after a charge into a wall it is dizzy and
# open to the sword. Badly hurt, it blows a ring of bubbles when it gets
# up. It leaves the Tide Sun Shard when it falls.
func test_king_pincer() -> void:
	await _start_game(TIDE_LAIR, &"North")
	_lots_of_hearts()
	var boss := _find_actor("KingPincer") as KingPincer
	_check(boss != null, "King Pincer waits in the lair")
	if boss == null:
		await _stop_game()
		return
	await _frames(5)
	_check(game.room.living_bosses().has(&"king_pincer"), "the lair has a living boss")
	var seal := _find_actor("BossSeal") as EnergyGate
	_check(seal != null and not seal.is_open(), "and a storm seal shuts its door")
	var health := boss.health
	var spot := boss.global_position + Vector2(0, 40)
	boss.take_hit(1, spot, &"sword")
	boss.take_hit(1, spot, &"arrow")
	_check(boss.health == health and boss.clanged == 2, "sword and arrow clang off its shell")
	boss.take_hit(1, spot, &"bomb")
	_check(boss.health == health - 1, "a bomb still hurts it")
	var charging := func() -> bool: return boss.state == KingPincer.State.CHARGE
	_check(await _wait_until(charging, 400), "it winds up and charges")
	var dizzy := func() -> bool: return boss.state == KingPincer.State.DIZZY
	_check(await _wait_until(dizzy, 200), "a charge into the wall leaves it dizzy")
	await _swing_at(boss)
	_check(boss.health < health - 1, "while it is dizzy, a swing of the sword hurts it")
	boss.health = boss.max_health / 2
	boss.stun()
	var bubbles := func() -> bool: return _find_actor_of(EnemyShot) != null
	_check(await _wait_until(bubbles, 200), "badly hurt, it blows bubbles as it gets up")
	boss.stun()
	boss.health = 1
	boss.take_hit(1, boss.global_position + Vector2(0, 40), &"sword")
	var gone := func() -> bool: return GameState.has_flag(&"king_pincer")
	_check(await _wait_until(gone, 240), "King Pincer falls")
	if seal != null:
		_check(await _wait_until(seal.is_open, 120), "and the storm seal breaks")
	var shard := func() -> bool: return _find_actor_of(SunShard) != null
	_check(await _wait_until(shard, 240), "the Tide Sun Shard lies where it fell")
	var sun_shard := _find_actor_of(SunShard) as SunShard
	if sun_shard != null:
		game.player.global_position = sun_shard.global_position
		var got := func() -> bool: return GameState.has_item(Items.TIDE_SHARD)
		_check(await _wait_until(got, 60), "walking over the shard picks it up")
	await _stop_game()


# The boat at the end of the third pier waits for the second shard and rows
# to Ember Isle, where Sooty Pell keeps camp; a boat there rows back.
func test_boats_to_ember_isle() -> void:
	await _start_game(SUNHAVEN, &"Pier3")
	var boat := _find_actor("BoatEmber") as RowBoat
	_check(boat != null and not boat.visible, "the boat to Ember Isle waits for the second shard")
	if boat == null:
		await _stop_game()
		return
	GameState.items[Items.TIDE_SHARD] = true
	await _frames(3)
	_check(boat.visible, "then it waits at the end of the third pier")
	_check(boat.can_talk_with(game.player), "the hero steps off the pier right next to it")
	boat.start_talking()
	var there := func() -> bool: return game.room.scene_file_path == EMBER and not game.is_busy()
	_check(await _wait_until(there, 180), "the boat rows the hero to Ember Isle")
	var home := _find_actor("BoatHome") as RowBoat
	_check(home != null and home.can_talk_with(game.player), "a boat waits there to row back")
	_check(home != null and home.target_entry == &"Pier3", "back to the third pier")
	_check(_find_actor("SootyPell") is Villager, "Sooty Pell keeps camp by the pier")
	await _stop_game()


# A dash carries the hero over lava one tile wide unhurt, but not over the
# two tiles of the river; the wind boots' longer dash crosses those too.
func test_dash_over_lava() -> void:
	await _start_game(EMBER, &"Waystone")
	_lots_of_hearts()
	_remove_enemies()
	var hearts := GameState.health
	# Just north of the river (rows 14 and 15), well east of the bridge.
	var start := Vector2(30.5 * T, 14 * T - 2)
	_check(game.room.is_hazard_at(start + Vector2(0, 8)), "the river of lava runs there")
	var landed := await _dash_from(start, Vector2.DOWN)
	_check(game.room.is_hazard_at(landed + Vector2(0, -3)), "a plain dash ends in the river")
	_check(GameState.health < hearts, "and the lava burns")
	GameState.restore_full_health()
	hearts = GameState.health
	GameState.items[Items.WIND_BOOTS] = true
	landed = await _dash_from(start, Vector2.DOWN)
	_check(landed.y > 16 * T, "in the wind boots, the dash crosses it (%d)" % landed.y)
	_check(GameState.health == hearts, "without a burn")
	await _stop_game()
	await _start_game(EMBER_FORGE, &"West")
	_lots_of_hearts()
	_remove_enemies()
	hearts = GameState.health
	# Just west of the first stream (column 6).
	landed = await _dash_from(Vector2(6 * T - 2, 9.5 * T), Vector2.RIGHT)
	_check(landed.x > 7 * T, "a plain dash crosses a stream one tile wide (%d)" % landed.x)
	_check(GameState.health == hearts, "unhurt")
	await _stop_game()


# The temple's old fire burns in the hall: an arrow shot through it catches
# fire and lights a cold brazier across the lava; a plain arrow does not.
# With both braziers lit, the gate to the lair opens. The wind boots wait
# in the forge, east, and a bomb opens the alcove there.
func test_ember_temple() -> void:
	await _start_game(EMBER_HALL, &"North")
	_remove_enemies()
	var flame := _find_actor("EternalFlame") as Brazier
	var west := _find_actor("BrazierWest") as Brazier
	var east := _find_actor("BrazierEast") as Brazier
	var gate := _find_actor("Gate") as EnergyGate
	_check(flame != null and flame.is_lit(), "the temple's old fire burns in the hall")
	_check(west != null and east != null, "two braziers stand across the lava")
	_check(gate != null and not gate.is_open(), "and the gate to the lair is shut")
	if flame == null or west == null or east == null:
		await _stop_game()
		return
	_check(not west.is_lit() and not east.is_lit(), "both are cold")
	var middle := Vector2(0, -5)
	# A plain arrow, shot straight at the east brazier, stops at it.
	var plain := _shoot_from(east.position + middle + Vector2(0, -120), Vector2.DOWN)
	await _frames(30)
	_check(not is_instance_valid(plain), "a plain arrow stops at a cold brazier")
	_check(not east.is_lit(), "and does not light it")
	# Through the old fire towards the west brazier.
	var aim := (west.position - flame.position).normalized()
	var burning := _shoot_from(flame.position + middle - aim * 60.0, aim)
	await _frames(8)
	_check(is_instance_valid(burning) and burning.burning, "an arrow through the fire catches")
	_check(await _wait_until(west.is_lit, 90), "and the burning arrow lights the west brazier")
	aim = (east.position - flame.position).normalized()
	_shoot_from(flame.position + middle - aim * 60.0, aim)
	_check(await _wait_until(east.is_lit, 120), "the east one too")
	var open := func() -> bool: return GameState.has_flag(&"ember_gate")
	_check(await _wait_until(open, 120), "with both lit, the gate to the lair opens")
	await _stop_game()
	await _start_game(EMBER_FORGE, &"West")
	_remove_enemies()
	var chest := _find_actor("BootsChest") as Chest
	_check(chest != null and chest.item_id == Items.WIND_BOOTS, "the wind boots wait in the forge")
	if chest != null:
		chest.open()
	_check(GameState.has_item(Items.WIND_BOOTS), "and the hero puts them on")
	var alcove := _find_actor("AlcoveWall") as CrackedWall
	if alcove != null:
		alcove.take_hit(1, alcove.position, &"bomb")
	_check(GameState.has_flag(&"ember_alcove_wall"), "a blast opens the alcove")
	await _stop_game()


# Cinderhulk sleeps on one knee until the hero comes near, and seals the
# door while it lives. A sword hurts it; its smash sends a ring of fire
# waves; a third of its health gone sends it to one knee. It leaves the
# Ember Sun Shard when it falls.
func test_cinderhulk() -> void:
	await _start_game(EMBER_LAIR, &"North")
	_lots_of_hearts()
	var boss := _find_actor("Cinderhulk") as Cinderhulk
	_check(boss != null, "Cinderhulk waits in the lair")
	if boss == null:
		await _stop_game()
		return
	await _frames(5)
	_check(boss.state == Cinderhulk.State.ASLEEP, "asleep on one knee")
	_check(not boss.is_harmful(), "a sleeping giant does not hurt")
	var seal := _find_actor("BossSeal") as EnergyGate
	_check(seal != null and not seal.is_open(), "a storm seal shuts the door")
	game.player.position = boss.position + Vector2(0, -100)
	var awake := func() -> bool: return boss.state != Cinderhulk.State.ASLEEP
	_check(await _wait_until(awake, 30), "it wakes when the hero comes near")
	var health := boss.health
	await _swing_at(boss)
	_check(boss.health < health, "a swing of the sword hurts it")
	game.player.position = boss.position + Vector2(0, -140)
	boss.start_smash()
	var ring := func() -> bool: return boss.rings > 0
	_check(await _wait_until(ring, 90), "it raises a fist and smashes the floor")
	_check(_find_actor_of(EnemyShot) != null, "sending fire waves rolling out")
	boss.health = boss.max_health * 2 / 3 + 1
	boss.take_hit(2, boss.position + Vector2(0, -40), &"sword")
	_check(boss.state == Cinderhulk.State.KNEEL, "a third of its health gone, it kneels")
	boss.health = 1
	boss.take_hit(1, boss.position + Vector2(0, -40), &"sword")
	var gone := func() -> bool: return GameState.has_flag(&"cinderhulk")
	_check(await _wait_until(gone, 240), "Cinderhulk falls")
	if seal != null:
		_check(await _wait_until(seal.is_open, 120), "and the storm seal breaks")
	var shard := func() -> bool: return _find_actor_of(SunShard) != null
	_check(await _wait_until(shard, 240), "the Ember Sun Shard lies where it fell")
	var sun_shard := _find_actor_of(SunShard) as SunShard
	if sun_shard != null:
		game.player.global_position = sun_shard.global_position
		var got := func() -> bool: return GameState.has_item(Items.EMBER_SHARD)
		_check(await _wait_until(got, 60), "walking over the shard picks it up")
	await _stop_game()


# Puts the hero just beside foe, facing it, and swings the sword once.
func _swing_at(foe: Enemy) -> void:
	var hero := game.player
	hero.position = foe.position + Vector2(-48, 0)
	hero.facing = Vector2.RIGHT
	hero.protect(1.0)
	await _frames(2)
	hero.start_attack()
	await _frames(int(hero.attack_time * 60.0) + 4)


# Puts the hero at spot, dashes in direction and returns where the dash ended
# (a few frames later, once any burn has been felt).
func _dash_from(spot: Vector2, direction: Vector2) -> Vector2:
	var hero := game.player
	hero.position = spot
	hero.velocity = Vector2.ZERO
	hero.facing = direction
	await _frames(25)
	hero.start_dash()
	await _frames(int(hero.dash_time * 60.0) + 2)
	var end := hero.position
	await _frames(3)
	return end


# Shoots one of the hero's arrows from spot in direction.
func _shoot_from(spot: Vector2, direction: Vector2) -> Arrow:
	var arrow := (load("res://src/entities/projectiles/arrow.tscn") as PackedScene).instantiate()
	(arrow as Arrow).direction = direction
	(arrow as Arrow).position = spot
	game.room.add_actor(arrow)
	return arrow as Arrow


func _find_actor_of(kind: Variant) -> Node:
	for node: Node in game.room.get_node(^"Actors").get_children():
		if is_instance_of(node, kind):
			return node
	return null
