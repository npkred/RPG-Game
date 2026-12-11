class_name StormTests
extends FortTests
## Game tests for the Eye of the Storm and Thalassor, the last boss
## (docs/STORY.md, chapter 7): the boat out from Blackgale Rock, how
## Thalassor fights, the end of the story and the calm sea after it.
## run_tests.gd extends this and lists the tests.


# Once Captain Vex is beaten, a second boat at the end of the Blackgale
# jetty rows into the Eye of the Storm, and a boat there rows back.
func test_boat_to_the_eye() -> void:
	await _start_game(BLACKGALE, &"Storm")
	var boat := _find_actor("BoatStorm") as RowBoat
	_check(boat != null and not boat.visible, "the boat to the Eye waits for Captain Vex")
	if boat == null:
		await _stop_game()
		return
	GameState.set_flag(&"captain_vex")
	await _frames(3)
	_check(boat.visible, "then it waits at the end of the jetty")
	_check(boat.can_talk_with(game.player), "right where the hero steps ashore")
	boat.start_talking()
	var there := func() -> bool: return game.room.scene_file_path == EYE and not game.is_busy()
	_check(await _wait_until(there, 180), "the boat rows the hero into the Eye of the Storm")
	_check(game.room.stormy and game.room.outdoors, "the storm howls round the Eye")
	var home := _find_actor("BoatHome") as RowBoat
	_check(home != null and home.can_talk_with(game.player), "a boat waits there to row back")
	_check(home != null and home.target_entry == &"Storm", "back to the Blackgale jetty")
	await _stop_game()


# Thalassor sleeps under the whirlpool until the hero comes near. Its scales
# turn the sword while its eye is shut; a bomb still hurts. It opens its eye
# to spit a fan of orbs, and one batted back leaves it reeling, open to the
# sword.
func test_thalassor_scales_and_orbs() -> void:
	var boss := await _start_storm_fight()
	if boss == null:
		return
	_check(not boss.is_harmful(), "under the water it cannot hurt the hero")
	var bar := game.get_hud().get_node(^"BossBar") as BossBar
	_check(bar.boss_shown() == "", "no boss bar while it sleeps")
	var health := boss.health
	boss.take_hit(3, boss.position + Vector2(0, 40), &"bomb")
	_check(boss.health == health, "and nothing reaches it there")
	game.player.position = boss.position + Vector2(0, 180)
	var up := func() -> bool: return boss.state == Thalassor.State.GUARD
	_check(await _wait_until(up, 150), "it rises when the hero comes near")
	_check(bar.boss_shown() == "THALASSOR", "then its bar comes up")
	boss.guard_time = 99.0
	_check(boss.is_shielded() and boss.is_harmful(), "risen, its eye is shut")
	await _swing_at(boss)
	_check(boss.clanged > 0 and boss.health == health, "its scales turn the sword (CLANG!)")
	boss.take_hit(2, boss.position + Vector2(0, 40), &"bomb")
	_check(boss.health < health, "a bomb still hurts it")
	var hero := game.player
	hero.position = boss.position + Vector2(0, 170)
	hero.velocity = Vector2.ZERO
	boss.start_attack(Thalassor.State.SPIT)
	_check(boss.is_eye_open(), "it opens its eye to spit")
	var spat := func() -> bool: return boss.fans > 0
	_check(await _wait_until(spat, 60), "then a fan of water orbs flies")
	var shots := game.room.get_node(^"Actors").get_children().filter(
		func(node: Node) -> bool: return node is EnemyShot
	)
	_check(shots.size() == boss.spit_orbs, "%d orbs in the fan" % boss.spit_orbs)
	if shots.is_empty():
		await _stop_game()
		return
	await _frames(25)
	boss.state = Thalassor.State.GUARD
	health = boss.health
	# The middle orb flies straight at the hero; it is batted back home.
	var middle := shots[shots.size() / 2] as EnemyShot
	_check(is_instance_valid(middle) and middle.bat_back(), "the sword bats an orb back")
	var reeling := func() -> bool: return boss.state == Thalassor.State.REEL
	_check(await _wait_until(reeling, 90), "the batted orb leaves it reeling")
	_check(boss.health < health and boss.is_eye_open(), "it hurts, and the eye is open")
	health = boss.health
	await _swing_at(boss)
	_check(boss.health < health, "while it reels the sword lands")
	await _stop_game()


# It raises its head, a shadow grows where it aims, and it crashes down on
# the hero; then it lies dazed with its eye open, and swims home after.
func test_thalassor_strike() -> void:
	var boss := await _start_storm_fight()
	if boss == null:
		return
	boss.wake()
	boss.guard_time = 99.0
	var up := func() -> bool: return boss.state == Thalassor.State.GUARD
	_check(await _wait_until(up, 150), "Thalassor rises")
	var hero := game.player
	var home := boss.position
	hero.position = home + Vector2(-60, 190)
	hero.velocity = Vector2.ZERO
	var before := GameState.health
	boss.start_attack(Thalassor.State.AIM)
	var crashed := func() -> bool: return boss.strikes > 0
	_check(await _wait_until(crashed, 120), "it aims, then strikes")
	_check(boss.position.distance_to(hero.position) < 24.0, "its head crashes down on the hero")
	var hurt := func() -> bool: return GameState.health < before
	_check(await _wait_until(hurt, 20), "and the crash hurts")
	_check(boss.state == Thalassor.State.DAZED and boss.is_eye_open(), "then it lies dazed")
	var health := boss.health
	hero.protect(2.0)
	await _swing_at(boss)
	_check(boss.health < health, "and the sword lands")
	var back := func() -> bool: return boss.state == Thalassor.State.GUARD and boss.position == home
	_check(await _wait_until(back, 300), "then it swims back to the whirlpool")
	await _stop_game()


# It calls lightning: a ring on the ground warns where each bolt falls, the
# first right under the hero. Then the bolts strike and hurt.
func test_thalassor_storm() -> void:
	var boss := await _start_storm_fight()
	if boss == null:
		return
	boss.wake()
	boss.guard_time = 99.0
	var up := func() -> bool: return boss.state == Thalassor.State.GUARD
	_check(await _wait_until(up, 150), "Thalassor rises")
	var hero := game.player
	hero.position = boss.position + Vector2(140, 170)
	hero.velocity = Vector2.ZERO
	var before := GameState.health
	boss.start_attack(Thalassor.State.STORM)
	await _frames(1)
	var bolts := game.room.get_node(^"Actors").get_children().filter(
		func(node: Node) -> bool: return node is StormBolt
	)
	_check(boss.storms == 1 and bolts.size() == boss.storm_bolts, "it calls down the lightning")
	_check(GameState.health == before, "rings warn first; nothing has struck yet")
	if bolts.is_empty():
		await _stop_game()
		return
	var first := bolts[0] as StormBolt
	var struck := func() -> bool: return not is_instance_valid(first) or first.has_struck()
	_check(await _wait_until(struck, 90), "then the bolts strike")
	var hurt := func() -> bool: return GameState.health < before
	_check(await _wait_until(hurt, 20), "and a hero who stayed in the ring is hurt")
	await _stop_game()


# Each third of its health lost sends it under the whirlpool, where nothing
# reaches it, and two storm gulls come. When it falls the storm breaks and
# the adventure is won.
func test_thalassor_falls() -> void:
	var boss := await _start_storm_fight()
	if boss == null:
		return
	game.victory_reached.connect(_on_victory_reached)
	_victory_seen = false
	boss.wake()
	boss.guard_time = 99.0
	var up := func() -> bool: return boss.state == Thalassor.State.GUARD
	_check(await _wait_until(up, 150), "Thalassor rises")
	boss.dive_time = 1.0
	boss.health = boss.max_health * 2 / 3 + 1
	boss.take_hit(2, boss.position + Vector2(0, 40), &"bomb")
	_check(boss.state == Thalassor.State.DIVE, "a third of its health gone, it dives")
	_check(boss.gulls_called == 2, "and calls two storm gulls")
	var health := boss.health
	boss.take_hit(2, boss.position + Vector2(0, 40), &"bomb")
	_check(boss.health == health, "under the whirlpool nothing reaches it")
	await _frames(3)
	var gulls := get_tree().get_nodes_in_group(&"enemies").filter(
		func(foe: Node) -> bool: return foe != boss
	)
	_check(gulls.size() >= 2, "the gulls come screeching")
	var risen := func() -> bool: return boss.state == Thalassor.State.GUARD
	_check(await _wait_until(risen, 240), "then it rises again")
	_remove_enemies(boss)
	boss.health = 1
	boss.take_hit(2, boss.position + Vector2(0, 40), &"bomb")
	var gone := func() -> bool: return GameState.has_flag(&"thalassor")
	_check(await _wait_until(gone, 240), "Thalassor falls")
	_check(GameState.has_flag(Game.WON_FLAG), "the storm is broken")
	var won := func() -> bool: return _victory_seen
	_check(await _wait_until(won, 600), "and the adventure is won")
	await _stop_game()


# After the end the Eye is calm: no boss, no storm, a new name and music.
func test_calm_eye() -> void:
	GameState.new_game()
	GameState.set_flag(&"thalassor")
	GameState.set_flag(Game.WON_FLAG)
	await _start_game(EYE, &"Boat", false)
	_check(_find_actor("Thalassor") == null, "Thalassor is gone from the whirlpool")
	_check(game.room.display_name == "THE CALM EYE", "the Eye has a new name")
	var rain := game.room.find_child("Rain", true, false) as Rain
	_check(rain == null or not rain.stormy, "and the storm is over")
	await _stop_game()


# Starts in the Eye of the Storm with plenty of hearts and returns Thalassor
# still asleep under the whirlpool (null, and the game stopped, if missing).
func _start_storm_fight() -> Thalassor:
	await _start_game(EYE, &"Boat")
	_lots_of_hearts()
	var boss := _find_actor("Thalassor") as Thalassor
	_check(boss != null, "Thalassor sleeps in the Eye of the Storm")
	if boss == null:
		await _stop_game()
		return null
	_check(boss.state == Thalassor.State.SUBMERGED, "under the whirlpool")
	return boss
