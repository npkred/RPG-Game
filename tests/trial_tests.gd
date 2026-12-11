class_name TrialTests
extends StormTests
## Game tests for the Champion's Trial after the end of the story: the boat
## out to the Champion's Ring, the gong, the five echoes and the prize.
## run_tests.gd extends this and lists the tests.

const ECHO_NAMES: Array[String] = [
	"THORNMAW", "KING PINCER", "CINDERHULK", "CAPTAIN VEX", "THALASSOR"
]
const CORSAIR_SCENE := "res://src/entities/enemies/corsair.tscn"


# Once the storm is broken, a boat on the south beach of Sunhaven rows out to
# the Champion's Ring, and a boat there rows back.
func test_boat_to_the_ring() -> void:
	await _start_game(SUNHAVEN, &"Ring")
	var boat := _find_actor("BoatRing") as RowBoat
	_check(boat != null and not boat.visible, "the boat to the ring waits for the end")
	if boat == null:
		await _stop_game()
		return
	GameState.set_flag(Game.WON_FLAG)
	await _frames(3)
	_check(boat.visible, "once the storm is broken it waits on the south beach")
	_check(boat.can_talk_with(game.player), "right where the hero comes down to it")
	boat.start_talking()
	var there := func() -> bool:
		return game.room.scene_file_path == CHAMPIONS_RING and not game.is_busy()
	_check(await _wait_until(there, 180), "the boat rows the hero to the Champion's Ring")
	_check(game.room.display_name == "THE CHAMPION'S RING", "the ring has its name")
	var home := _find_actor("BoatHome") as RowBoat
	_check(home != null and home.can_talk_with(game.player), "a boat waits there to row back")
	_check(home != null and home.target_entry == &"Ring", "back to the south beach")
	var gong := _find_actor("Gong") as ChampionGong
	_check(gong != null and not gong.is_running(), "the great gong waits at the north end")
	await _stop_game()


# The gong starts the trial: the five echoes rise one after another, each with
# its round on its title card. An echo saves nothing and drops no heart
# container or shard, what it called up fades with it, and hearts fall
# before the next round. Beating the last wins the Champion's Crest.
func test_champion_trial() -> void:
	var gong := await _start_trial_room()
	if gong == null:
		return
	gong.round_delay = 0.2
	var hero := game.player
	hero.position = gong.position + Vector2(0, 34)
	hero.facing = Vector2.UP
	await _frames(2)
	hero.start_attack()
	await _frames(int(hero.attack_time * 60.0) + 4)
	_check(gong.is_running(), "the sword strikes the gong and the trial begins")
	_check(Sound.current_music() == ChampionGong.FIGHT_MUSIC, "the fight music plays")
	var bar := game.get_hud().get_node(^"BossBar") as BossBar
	var actors := game.room.get_node(^"Actors")
	for i: int in ECHO_NAMES.size():
		var risen := func() -> bool: return gong.echo() != null
		_check(await _wait_until(risen, 120), "echo %d rises" % (i + 1))
		var echo := gong.echo()
		if echo == null:
			break
		var echo_name := ECHO_NAMES[i]
		_check(echo.boss_name == echo_name, "round %d: %s" % [i + 1, echo_name])
		_check(echo.get(&"boss_id") == &"", echo_name + " is an echo, with no Boss Id")
		_check(echo.boss_title.contains("ROUND %d OF 5" % (i + 1)), "its card names the round")
		_check(echo.position.distance_to(gong.echo_spot()) < 24.0, "in the middle of the ring")
		var shown := func() -> bool: return bar.boss_shown() == echo_name
		_check(await _wait_until(shown, 60), "its health bar comes up")
		var helper: Enemy = null
		if echo_name == "CAPTAIN VEX":
			# Something the echo called up, like its crew.
			helper = (load(CORSAIR_SCENE) as PackedScene).instantiate() as Enemy
			helper.position = gong.echo_spot() + Vector2(120, 0)
			actors.add_child(helper)
		if i == ECHO_NAMES.size() - 1:
			_check(Sound.current_music() == ChampionGong.LAST_MUSIC, "the last round's music")
		echo.die()
		await _frames(3)
		if helper != null:
			_check(not helper.is_alive(), "what the echo called up fades with it")
		var drops := actors.get_children().filter(
			func(node: Node) -> bool: return node is HeartContainer or node is SunShard
		)
		_check(drops.is_empty(), echo_name + "'s echo leaves no heart container or shard")
		if i < ECHO_NAMES.size() - 1:
			var hearts := actors.get_children().filter(
				func(node: Node) -> bool: return node is HeartPickup
			)
			_check(hearts.size() >= gong.hearts_between, "hearts fall before the next round")
	for flag: StringName in [&"thornmaw", &"king_pincer", &"cinderhulk", &"captain_vex"]:
		_check(not GameState.has_flag(flag), "an echo saves nothing: " + flag)
	_check(not gong.is_running() and gong.wins == 1, "beating the fifth wins the trial")
	_check(GameState.has_item(Items.CHAMPION_CREST), "the prize: the Champion's Crest")
	var room_music := Night.music_for(game.room)
	_check(Sound.current_music() == room_music, "and the ring's own music comes back")
	await _stop_game()


# Won again, the trial pays a purse of coins. Falling in the middle of it ends
# it: the ring starts again with the gong still.
func test_champion_trial_again() -> void:
	var gong := await _start_trial_room()
	if gong == null:
		return
	GameState.give_item(Items.CHAMPION_CREST, 1, false)
	gong.round_delay = 0.1
	gong.strike()
	var coins := 0
	for i: int in ECHO_NAMES.size():
		var risen := func() -> bool: return gong.echo() != null
		_check(await _wait_until(risen, 120), "echo %d rises again" % (i + 1))
		coins = GameState.coins
		if gong.echo() != null:
			gong.echo().die()
		await _frames(2)
	_check(gong.wins == 1, "the trial is won again")
	var purse := GameState.coins - coins >= gong.rematch_coins
	_check(purse, "for a purse of %d coins" % gong.rematch_coins)
	_check(GameState.has_item(Items.CHAMPION_CREST), "the crest stays")
	gong.strike()
	var risen_again := func() -> bool: return gong.echo() != null
	_check(await _wait_until(risen_again, 120), "the gong starts it once more")
	GameState.potions = 0
	var hero := game.player
	var old_id := hero.get_instance_id()
	GameState.damage(GameState.health - 1)
	hero.take_damage(1, hero.position + Vector2(10, 0))
	var back := func() -> bool:
		return game.player.get_instance_id() != old_id and not game.is_busy()
	_check(await _wait_until(back), "falling ends the trial: the ring starts again")
	var new_gong := _find_actor("Gong") as ChampionGong
	_check(new_gong != null and not new_gong.is_running(), "with the gong still")
	var foes := get_tree().get_nodes_in_group(&"bosses")
	_check(foes.is_empty(), "and no echo left in the ring")
	await _stop_game()


# Starts in the Champion's Ring after the end of the story, with plenty of
# hearts, and returns its gong (null, and the game stopped, if missing).
func _start_trial_room() -> ChampionGong:
	GameState.new_game()
	GameState.set_flag(Game.WON_FLAG)
	await _start_game(CHAMPIONS_RING, &"Boat", false)
	_lots_of_hearts()
	var gong := _find_actor("Gong") as ChampionGong
	_check(gong != null, "the Champion's Ring has its gong")
	if gong == null:
		await _stop_game()
		return null
	return gong
