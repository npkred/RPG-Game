class_name StoryTests
extends CreatureTests
## Game checks of the story (docs/STORY.md) as it is built: the portal in the
## Alien Lair that burns until the hero carries the three Kingstones, Elder
## Wren who tells where they are, each stone in its place (the Sun stone
## from Captain Aldric, once the Crypt Warden falls), the HUD and the QUESTS
## page following along, the five knights in pods on the mothership, the
## Kingstones shattering the Overmind's shield, the escape from the falling
## ship (run from tests/run_tests.gd once the Overmind falls), the ending
## pages, and the village after the end.
## tests/smithy_tests.gd extends this script; this one extends
## tests/creature_tests.gd.


func test_the_three_kingstones() -> void:
	# The road so far: the sword, the bow and the crystals of the fields.
	await _start_game(LAIR, &"West")
	GameState.give_item(Items.SWORD, 1, false)
	GameState.give_item(Items.BOW, 1, false)
	GameState.set_flag(&"fields_crystal_top")
	GameState.set_flag(&"fields_crystal_bottom")
	# The brute is beaten: the portal is open, but it burns.
	GameState.defeat_boss(&"horned_brute")
	_remove_enemies()
	var portal := _find_actor("Portal") as Portal
	if portal == null:
		_check(false, "the lair has a portal")
		return
	var opened := await _wait_until(func() -> bool: return portal.is_open(), 60)
	_check(opened, "the portal is open once the brute is beaten")
	_check(not portal.is_safe(), "it burns while the hero has no Kingstone")
	game.player.global_position = portal.global_position + Vector2(0, 2)
	await _frames(30)
	_check(game.room.scene_file_path == LAIR, "the burning portal does not let the hero through")
	var away := game.player.global_position.distance_to(portal.global_position)
	_check(away > 20.0, "it throws the hero back (%.0f px away)" % away)
	_check(game.get_hud().current_message().contains("KINGSTONES"), "and says what it needs")
	await _check_elder_story()
	await _check_earth_stone()
	await _check_crypt_warden()
	await _check_sea_stone()
	_check(Journal.goals().get("main", "") == "lair", "with all three, back to the portal")
	game.load_room(LAIR, &"West")
	await _frames(3)
	portal = _find_actor("Portal") as Portal
	_check(portal != null and portal.is_safe(), "with all three stones the portal is safe")
	await _check_knights()
	await _check_overmind_stones()
	await _check_story_ending()


# After the brute, Elder Wren tells of the Kingstones: the QUESTS page and
# the HUD then show them.
func _check_elder_story() -> void:
	game.load_room(VILLAGE, &"Start")
	await _frames(2)
	var hud_bar := game.get_hud().get_node(^"Bar") as HudBar
	_check(not hud_bar.shows_kingstones(), "no Kingstone sockets before the elder's story")
	_check(Journal.goals().get("main", "") == "village", "the QUESTS page sends the hero home")
	var elder := _find_actor("ElderWren") as Villager
	_check(elder != null, "Elder Wren is in the village")
	if elder == null:
		return
	var lines := elder.current_lines()
	_check(lines.size() > 2 and lines[1].contains("KINGSTONES"), "the elder tells of the stones")
	elder.start_talking()
	await _close_dialogue()
	_check(GameState.has_flag(&"kingstones_told"), "the elder's story is remembered")
	_check(hud_bar.shows_kingstones(), "the HUD shows the three Kingstone sockets")
	_check(Journal.goals().get("main", "") == "mine", "the QUESTS page points to the mine")
	GameState.give_item(Items.SUN_STONE, 1, false)
	_check(elder.current_lines()[0].contains("SUN KINGSTONE"), "the elder knows the sun stone")
	GameState.items.erase(Items.SUN_STONE)


# The Earth stone lies at the far end of the Old Mine: walking into it takes
# it, and its message counts it.
func _check_earth_stone() -> void:
	game.load_room(MINE, &"West")
	await _frames(2)
	_remove_enemies()
	var stone := _find_actor("Kingstone") as Kingstone
	_check(stone != null and stone.item_id == Items.EARTH_STONE, "the earth stone is in the mine")
	if stone == null:
		return
	_check(stone.is_shown(), "it is there from the start")
	game.player.global_position = stone.global_position
	var taken := await _wait_until(func() -> bool: return GameState.has_item(Items.EARTH_STONE), 60)
	_check(taken, "walking into the earth stone takes it")
	var message := game.get_hud().current_message()
	_check(message.contains("1 OF 3"), "its message counts it: %s" % message)
	_check(Journal.goals().get("main", "") == "village", "the sea stone is next, down the well")


# The Sun stone: a knight kneels asleep in the crypt and rises as the Crypt
# Warden once all four braziers burn. Beaten, it frees Captain Aldric, who
# gives the stone and goes home to the village.
func _check_crypt_warden() -> void:
	GameState.give_item(Items.LANTERN, 1, false)
	game.load_room(CRYPT, &"Shrine")
	await _frames(2)
	var warden := _find_actor("CryptWarden") as CryptWarden
	var aldric := _find_actor("CaptainAldric") as Villager
	_check(warden != null and aldric != null, "a knight kneels in the crypt")
	if warden == null or aldric == null:
		return
	_remove_enemies(warden)
	_check(not warden.is_awake() and not warden.is_harmful(), "the knight is asleep")
	_check(not aldric.is_here() and not aldric.visible, "Captain Aldric is not there yet")
	_check(game.room.living_bosses().is_empty(), "asleep, it is not a boss yet")
	warden.take_hit(3, warden.global_position + Vector2(-20, 0), &"sword")
	_check(warden.health == warden.max_health, "it cannot be hurt while it sleeps")
	GameState.set_flag(&"crypt_brazier_nw")
	var hud := game.get_hud()
	var stirs := await _wait_until(func() -> bool: return hud.current_message().contains("3 B"), 30)
	_check(stirs, "each brazier lit makes it stir: %s" % hud.current_message())
	for corner: String in ["ne", "sw", "se"]:
		GameState.set_flag(StringName("crypt_brazier_" + corner))
	var woke := await _wait_until(warden.is_awake, 240)
	_check(woke, "with all four braziers burning it rises")
	_check(_find_actor("BossSeal") != null, "and an alien seal shuts the way out")
	_check(hud.get_node(^"BossBar").visible, "the Crypt Warden's health bar shows")
	_lots_of_hearts()
	game.player.global_position = warden.global_position + Vector2(44, 0)
	var raised := await _wait_until(
		func() -> bool: return warden.state == CryptWarden.State.WIND_UP, 120
	)
	var hurt := await _wait_until(func() -> bool: return GameState.health < 50, 60)
	_check(raised and hurt, "up close it raises its sword and strikes")
	warden.health = 8
	var foes := get_tree().get_nodes_in_group(&"enemies").size()
	warden.take_hit(1, warden.global_position + Vector2(-20, 0), &"sword")
	await _frames(3)
	var brood := get_tree().get_nodes_in_group(&"enemies").size() - foes
	_check(brood == 2, "below half health its parasite spits out two hatchlings (%d)" % brood)
	_remove_enemies(warden)
	var spot := warden.global_position
	warden.die()
	var freed := await _wait_until(aldric.is_here, 60)
	_check(freed and aldric.visible, "the parasite dies and Captain Aldric wakes")
	_check(aldric.global_position.distance_to(spot) < 1.0, "where the Warden fell")
	var gate := _find_actor("EnergyGate") as EnergyGate
	var opened := await _wait_until(func() -> bool: return gate == null or gate.is_open(), 60)
	_check(opened, "and the crypt seal breaks")
	await _check_aldric(aldric)


# Aldric gives the Sun stone, then leaves for the village.
func _check_aldric(aldric: Villager) -> void:
	var aldric_id := aldric.get_instance_id()
	aldric.start_talking()
	await _close_dialogue()
	_check(GameState.has_item(Items.SUN_STONE), "Aldric gives the hero the Sun Kingstone")
	_check(Items.kingstones_found() == 2, "two Kingstones carried")
	var gone := await _wait_until(func() -> bool: return not is_instance_id_valid(aldric_id), 60)
	_check(gone, "then he leaves the crypt")
	game.load_room(VILLAGE, &"Start")
	await _frames(2)
	var home := _find_actor("CaptainAldric") as Villager
	_check(home != null and home.is_here(), "and is home in the village")
	_check(Journal.goals().get("main", "") == "village", "the sea stone is next, down the well")


# The Sea stone appears in the Great Hopper's den once the boss falls.
func _check_sea_stone() -> void:
	game.load_room(DEN, &"Well")
	await _frames(2)
	var stone := _find_actor("Kingstone") as Kingstone
	var boss := _find_actor("GreatHopper") as Enemy
	_check(stone != null and boss != null, "the den has the Great Hopper and a Kingstone")
	if stone == null or boss == null:
		return
	_check(not stone.is_shown() and not stone.visible, "the sea stone hides while the boss lives")
	boss.die()
	var shown := await _wait_until(func() -> bool: return stone.is_shown(), 60)
	_check(shown and stone.visible, "the sea stone appears when the boss falls")
	_remove_enemies()
	game.player.global_position = stone.global_position
	var taken := await _wait_until(func() -> bool: return GameState.has_item(Items.SEA_STONE), 60)
	_check(taken, "the hero takes the sea stone")
	_check(game.get_hud().current_message().contains("ALL THREE"), "the third stone says so")
	game.load_room(DEN, &"Well")
	await _frames(2)
	_check(_find_actor("Kingstone") == null, "a stone the hero has does not come back")


# On the mothership five knights sleep in alien pods. Three hits break a
# pod: the knight hands over a gift and appears by the portal. Broken pods
# stay broken.
func _check_knights() -> void:
	game.load_room(SHIP, &"Portal")
	await _frames(2)
	_remove_enemies()
	var pods: Array[AlienPod] = []
	for node: Node in get_tree().get_nodes_in_group(&"pods"):
		pods.append(node as AlienPod)
	_check(pods.size() == 5, "five knights sleep in pods on the mothership (%d)" % pods.size())
	var pod := _find_actor("AlienPodCedric") as AlienPod
	var knight := _find_actor("KnightCedric") as Villager
	if pod == null or knight == null:
		_check(false, "Sir Cedric sleeps in a pod and waits by the portal")
		return
	_check(not knight.is_here() and not knight.visible, "a knight in a pod is not by the portal")
	# A real swing from below cracks the glass.
	game.player.global_position = pod.global_position + Vector2(0, 30)
	game.player.facing = Vector2.UP
	game.player.start_attack()
	var hud := game.get_hud()
	var cracked := await _wait_until(
		func() -> bool: return hud.current_message().contains("CRACKS")
	)
	_check(cracked and not pod.is_broken(), "a sword hit cracks the pod and says to go on")
	var potions := GameState.potions
	pod.take_hit(1, pod.global_position, &"arrow")
	pod.take_hit(1, pod.global_position, &"bomb")
	_check(pod.is_broken(), "the third hit breaks the pod")
	_check(GameState.potions == potions + 1, "Sir Cedric gives the hero a potion")
	_check(hud.current_message().contains("SIR CEDRIC IS FREE"), "and the screen says so")
	var here := await _wait_until(func() -> bool: return knight.is_here(), 30)
	_check(here and knight.visible, "then he stands guard by the portal")
	pod.take_hit(1, pod.global_position, &"sword")
	_check(GameState.potions == potions + 1, "a broken pod gives nothing more")
	var hearts := GameState.max_health
	for other: AlienPod in pods:
		for _i: int in other.hits:
			other.take_hit(1, other.global_position, &"sword")
	_check(GameState.max_health > hearts, "Sir Osric gives the hero a heart container")
	var done := false
	for quest: Dictionary in Journal.entries():
		if str(quest.get("id", "")) == "knights":
			done = bool(quest.get("done", false))
	_check(done, "the QUESTS page ticks off the captured knights")
	game.load_room(SHIP, &"Portal")
	await _frames(2)
	var guards := 0
	for node: Node in get_tree().get_nodes_in_group(&"villagers"):
		if node.name.begins_with("Knight"):
			guards += 1
	_check(guards == 5, "all five knights guard the portal after leaving (%d)" % guards)
	pod = _find_actor("AlienPodCedric") as AlienPod
	_check(pod != null and pod.is_broken(), "and their pods stay broken")


# In the core the three Kingstones fly into the Overmind's shield and break
# it for good. Then its eye stays shut while its wisps live.
func _check_overmind_stones() -> void:
	game.load_room(CORE, &"South")
	await _frames(2)
	_lots_of_hearts()
	var overmind := _find_actor("Overmind") as Overmind
	if overmind == null:
		_check(false, "the core has the Overmind")
		return
	_check(overmind.is_shielded(), "the Overmind starts behind its shield")
	var broken := await _wait_until(func() -> bool: return overmind.is_shield_broken(), 300)
	_check(broken and not overmind.is_shielded(), "the hero's Kingstones shatter its shield")
	_check(game.get_hud().current_message().contains("SHATTERS"), "and the screen says so")
	await _frames(3)
	_check(overmind.living_wisps() > 0, "wisps come to guard its shut eye")
	var full := overmind.health
	overmind.take_hit(3, overmind.position + Vector2(0, 40), &"sword")
	_check(overmind.health == full and not overmind.is_eye_open(), "a shut eye cannot be hurt")
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if node != overmind and node is Enemy:
			(node as Enemy).die()
	var opened := await _wait_until(func() -> bool: return overmind.is_eye_open(), 120)
	_check(opened, "with its wisps gone, its eye opens")
	overmind.take_hit(3, overmind.position + Vector2(0, 40), &"arrow")
	_check(overmind.health < full, "and an arrow in the open eye hurts it")


# The ending pages the game opens once the Overmind falls: five pictures with
# text that fits, the victory screen next, and the last page ends them.
func _check_story_ending() -> void:
	var scene := load(Game.ENDING_SCENE) as PackedScene
	var ending := scene.instantiate() as StoryIntro if scene != null else null
	if ending == null:
		_check(false, "the game has its ending pages")
		return
	var next := ending.next_scene
	_check(next.ends_with("victory_screen.tscn") and ResourceLoader.exists(next), "then victory")
	# Not on to the victory screen from here: the test only listens for the end.
	ending.next_scene = ""
	ending.music = null
	var ended: Array[bool] = [false]
	ending.finished.connect(func() -> void: ended[0] = true)
	add_child(ending)
	var pages := StoryIntro.pages(ending.data_file)
	_check(pages.size() == 5 and ending.page_count() == 5, "the ending has five pages")
	_check_story_pages(pages)
	await get_tree().create_timer(StoryIntro.START_DELAY + 0.05).timeout
	_check(ending.page_index() == 0, "the ending starts on its first page")
	for i: int in pages.size() * 2:
		ending.advance()
	await get_tree().create_timer(StoryIntro.FADE_TIME + 0.2).timeout
	_check(ended[0], "turning its last page ends it")


# Once the Overmind falls the ship starts to fall: a clock runs, pieces of
# the ceiling hurt, no waystone travel, too slow means trying again from the
# core, a saved game goes on with it, the aliens in the hall have fled and
# wreckage blocks the straight way. The portal home wins. Needs the game
# from tests/run_tests.gd standing in the core with the Overmind just beaten.
func _check_escape() -> void:
	var escape := game.get_escape()
	_check(escape != null and escape.is_running(), "the ship starts to fall when the Overmind dies")
	if escape == null:
		return
	_check(game.get_hud().current_message().contains("PORTAL"), "and the screen says to run")
	_check(Sound.current_music() == ShipEscape.MUSIC, "the escape has its own music")
	_check(not Waystone.can_travel(get_tree()), "no waystone travel during the escape")
	# Only the pieces the test drops from here on.
	escape.wreck_gap = 1000.0
	await _wait_until(func() -> bool: return not game.player.is_invincible(), 120)
	var health := GameState.health
	var piece := escape.drop_wreck(game.player.global_position)
	await _wait_until(func() -> bool: return not is_instance_valid(piece) or piece.has_landed())
	_check(GameState.health < health, "a piece of the ceiling that lands on the hero hurts")
	escape.time_left = 0.05
	var lost := await _wait_until(
		func() -> bool: return game.get_hud().current_big_text() == ShipEscape.TIME_UP_TEXT, 30
	)
	_check(lost, "when the clock runs out the ship goes down with the hero")
	var again := await _wait_until(func() -> bool: return not game.is_busy(), 400)
	again = again and game.room.scene_file_path == CORE
	_check(again and escape.time_left > escape.escape_time - 2.0, "who tries again from the core")
	await _stop_game()
	await _start_game(CORE, &"South", false)
	game.victory_reached.connect(_on_victory_reached)
	escape = game.get_escape()
	_check(escape != null and escape.is_running(), "a saved game goes on with the escape")
	if escape == null:
		return
	escape.wreck_gap = 1000.0
	game.load_room(SHIP, &"Core")
	await _frames(2)
	var aliens := 0
	var wrecks := 0
	for node: Node in game.room.get_node(^"Actors").get_children():
		if not node.is_queued_for_deletion():
			aliens += 1 if node is Enemy else 0
			wrecks += 1 if node is ShipWreck else 0
	_check(aliens == 0, "the aliens in the great hall have fled")
	_check(wrecks == 8, "wreckage lies across the great hall")
	game.player.position = Vector2(20 * 32, 14 * 32)
	Input.action_press(&"move_down")
	await _frames(60)
	Input.action_release(&"move_down")
	var y := game.player.position.y
	_check(y < 16 * 32, "it blocks the straight way down to the portal (hero at y %.0f)" % y)
	var portal := _find_actor("Portal") as Portal
	game.player.global_position = portal.global_position
	var won := await _wait_until(func() -> bool: return _victory_seen, 400)
	_check(won and game.get_escape() == null, "the portal home ends the adventure")
	_check(GameState.has_flag(ShipEscape.ESCAPED_FLAG), "the escape is remembered")
	_check(Sound.current_music() == Game.VICTORY_MUSIC, "the victory fanfare plays")
	_check(RoomManager.current_room_path == ShipEscape.HOME_ROOM, "a saved game goes on at home")
	await _check_after_the_end()


# After the end: at home the five knights stand guard and the people talk
# about what happened, and the lair's portal is gone with the ship.
func _check_after_the_end() -> void:
	game.load_room(VILLAGE, &"Start")
	await _frames(2)
	var knights := 0
	for node: Node in get_tree().get_nodes_in_group(&"villagers"):
		if str(node.name).begins_with("Knight") and (node as Villager).is_here():
			knights += 1
	_check(knights == 5, "the five knights are home in the village")
	var said: Dictionary[String, String] = {}
	for who: String in ["ElderWren", "BakerMira", "Pip"]:
		var villager := _find_actor(who) as Villager
		said[who] = " ".join(villager.current_lines()) if villager != null else ""
	_check(said["ElderWren"].contains("SECOND GREEN STAR"), "Elder Wren speaks of the second star")
	_check(said["BakerMira"].contains("KNIGHTS ARE HOME"), "Mira bakes for the knights")
	_check(said["Pip"].contains("BALL OF FIRE"), "Pip saw the ship fall")
	var welcome := _find_actor("HintSign") as HintSign
	var home := welcome != null and welcome.current_message().contains("WELCOME HOME")
	_check(home, "the sign at the start welcomes the hero home")
	await _check_healed_fields()
	game.load_room(LAIR, &"West")
	await _frames(2)
	var portal := _find_actor("Portal") as Portal
	var gone := portal != null and portal.is_gone() and not portal.visible
	_check(gone, "the lair's portal is gone with the ship")


## After the end, the silver gong in the Proving Ring starts the Champion's
## Trial: the Horned Brute, the Burrower Queen and the Crypt Warden, one after
## another, each with its health bar and none of them remembered as beaten.
## Its prize, the Champion's Crest, mends a heart while no foe hurts the hero.
func test_the_champion_trial() -> void:
	await _start_game(RING, &"West")
	var gong := _find_actor("ChampionGong") as TrialGong
	_check(gong != null and not gong.visible, "the silver gong waits for the end of the adventure")
	await _stop_game()
	GameState.new_game()
	GameState.set_flag(ShipEscape.ESCAPED_FLAG)
	GameState.give_item(Items.SWORD, 1, false)
	await _start_game(RING, &"West", false)
	_lots_of_hearts()
	gong = _find_actor("ChampionGong") as TrialGong
	var door := _find_actor("ChampionDoor") as EnergyGate
	if gong == null or door == null or not gong.visible:
		_check(false, "after the end the ring has a silver gong and its gate")
		return
	var bar := game.get_hud().get_node(^"BossBar") as BossBar
	_check(bar.boss_shown() == "", "no boss bar before the trial")
	game.player.position = gong.position + Vector2(0, 24)
	game.player.facing = Vector2.UP
	await _frames(2)
	game.player.start_attack()
	var started := await _wait_until(gong.is_running, 30)
	_check(
		started and door.visible, "a swing at the silver gong starts the trial and shuts the gate"
	)
	if not started:
		return
	_check(game.get_hud().current_message().contains("CHAMPION"), "it is the Champion's Trial")
	var names: Array[String] = ["HORNED BRUTE", "BURROWER QUEEN", "CRYPT WARDEN"]
	for wave: int in names.size():
		var out := await _wait_until(
			func() -> bool: return gong.wave_index == wave and gong.foes_left() > 0, 200
		)
		_check(out and bar.boss_shown() == names[wave], "the %s comes, with its bar" % names[wave])
		if not out:
			return
		var holder := _find_actor("ChampionWave%d" % (wave + 1))
		for enemy: Enemy in game.room.enemies():
			if holder.is_ancestor_of(enemy):
				enemy.die()
	var won := await _wait_until(gong.is_won, 120)
	_check(
		won and GameState.has_item(Items.CHAMPION_CREST), "the trial is won: the Champion's Crest"
	)
	_check(game.get_hud().current_message().contains("CREST"), "a message names the crest")
	var remembered := false
	for id: StringName in [&"horned_brute", &"burrower_queen", &"crypt_warden", &""]:
		remembered = remembered or GameState.has_flag(id)
	_check(not remembered, "the trial's bosses are not remembered as beaten")
	await _wait_until(door.is_open, 60)
	HeroStats.mend_time = 0.2
	GameState.max_health = 6
	GameState.health = 3
	var mended := await _wait_until(func() -> bool: return GameState.health == 6, 120)
	_check(mended, "with the crest the hearts mend")
	HeroStats.mend_time = 8.0


## The fallen ship: before the end a rockfall shuts the gap in the shore's
## east cliff; after it the rocks are gone and the way leads to the wreck,
## where burning heaps of hull lie and a chest holds the scout eye. With the
## eye the map marks each place where something is still hidden, but never
## the mothership, which is gone. Elder Wren and Pip talk about the eye.
func test_the_fallen_ship() -> void:
	await _start_game(BEACH, &"Wreck")
	var sign := _find_actor("HintSign3") as HintSign
	_check(sign != null and sign.current_message().contains("NO WAY"), "a sign: no way past")
	Input.action_press(&"move_right")
	await _frames(60)
	Input.action_release(&"move_right")
	_check(game.room.scene_file_path == BEACH, "before the end the rockfall blocks the way east")
	await _stop_game()
	GameState.new_game()
	GameState.set_flag(ShipEscape.ESCAPED_FLAG)
	GameState.give_item(Items.SWORD, 1, false)
	await _start_game(BEACH, &"Wreck", false)
	_lots_of_hearts()
	await _frames(1)
	_check(_find_actor("Rockfall") == null, "after the end the rockfall is gone")
	sign = _find_actor("HintSign3") as HintSign
	_check(sign != null and sign.current_message().contains("WRECK"), "the sign points east")
	Input.action_press(&"move_right")
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == FALLEN_SHIP and not game.is_busy(), 200
	)
	Input.action_release(&"move_right")
	_check(arrived and game.room.display_name == "FALLEN SHIP", "the way east leads to the wreck")
	if not arrived:
		return
	_check(_find_actor("ShipWreck") != null, "burning heaps of hull lie on the sand")
	_remove_enemies()
	var chest := _find_actor("Chest2") as Chest
	if chest != null:
		chest.open()
	await _frames(2)
	_check(GameState.has_item(Items.SCOUT_EYE), "a chest in the wreck holds the scout eye")
	_check(game.get_hud().current_message().contains("SCOUT EYE"), "a message names the eye")
	await _check_scout_eye_map()


# With the scout eye: the map marks the places where something is still
# hidden and counts them; the mothership is gone, so it is never marked and
# Orla no longer sells its hint.
func _check_scout_eye_map() -> void:
	GameState.set_flag(WorldMap.visited_flag(SHIP))
	game.toggle_pause()
	var world_map := game.get_pause_menu().open_map()
	var marks := world_map.hidden_marks()
	_check(marks.get("shore", 0) == 3, "the map marks 3 hidden things on the shore %s" % [marks])
	_check(not marks.has("ship"), "the map never marks the mothership after the end")
	var summary := (world_map.get_node(^"Summary") as PixelText).text
	_check(summary.contains("HIDDEN 22"), "the map counts what is still hidden (%s)" % summary)
	_press_key(KEY_ESCAPE)
	await _frames(1)
	game.toggle_pause()
	var hint := FortuneTeller.next_hint()
	for id: Variant in Journal.load_data().get("secrets", []):
		if str(id) != "ship_secret_wall":
			GameState.set_flag(StringName(str(id)))
	for id: Variant in Journal.load_data().get("heart_pieces", []):
		GameState.set_flag(StringName(str(id)))
	_check(not hint.is_empty() and FortuneTeller.next_hint().is_empty(), "Orla skips the ship")
	game.load_room(VILLAGE, &"Start")
	await _frames(2)
	for who: String in ["ElderWren", "Pip"]:
		var villager := _find_actor(who) as Villager
		var said := " ".join(villager.current_lines()) if villager != null else ""
		_check(said.contains("WRECK"), "%s talks about the wreck" % who)


## After the end the Corrupted Fields are green again: a new name, and no
## purple ground or alien walls left.
func _check_healed_fields() -> void:
	game.load_room(FIELDS, &"West")
	await _frames(2)
	_check(game.room.display_name == "GREEN FIELDS", "the fields have a new name")
	var blighted := 0
	for cell: Vector2i in game.room.tiles.get_used_cells():
		if game.room.tiles.get_cell_atlas_coords(cell) in [Vector2i(6, 0), Vector2i(8, 0)]:
			blighted += 1
	_check(blighted == 0, "no purple ground or alien wall is left in the fields (%d)" % blighted)


## Gives the hero the three Kingstones, without messages.
func _give_kingstones() -> void:
	for stone: StringName in Items.KINGSTONES:
		GameState.give_item(stone, 1, false)
