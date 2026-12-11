extends Node
## What tests/take_screenshots.gd shares: the paths of the rooms, waiting,
## saving a picture, showing a room or a conversation, and the longer
## sequences of pictures (the dog, the smith, the pods, the escape...).

const GAME_SCENE: PackedScene = preload("res://src/main/game.tscn")
const TITLE_SCENE: PackedScene = preload("res://src/main/main.tscn")
const VICTORY_SCENE: PackedScene = preload("res://src/ui/menus/victory_screen.tscn")
const STORY_SCENE: PackedScene = preload("res://src/ui/menus/story_intro.tscn")
const ENDING_SCENE: PackedScene = preload("res://src/ui/menus/story_ending.tscn")
const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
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
const RING := "res://src/world/overworld/ring_top.tscn"
const WELL := "res://src/world/caves/cave_04_well_side.tscn"
const DEN := "res://src/world/caves/cave_05_den_side.tscn"
const CLIFFS := "res://src/world/overworld/gull_cliffs_side.tscn"
const FALLEN_SHIP := "res://src/world/overworld/fallen_ship_top.tscn"
const HARBOR := "res://src/world/overworld/harbor_top.tscn"
const CASINO := "res://src/world/interiors/house_07_casino_top.tscn"
const FURNITURE_SHOP := "res://src/world/interiors/house_08_furniture_top.tscn"
const STORE := "res://src/world/interiors/house_03_store_top.tscn"
const TAVERN := "res://src/world/interiors/house_04_tavern_top.tscn"
const INN := "res://src/world/interiors/house_05_inn_top.tscn"
const ISLE := "res://src/world/overworld/isle_top.tscn"
const TOWER := "res://src/world/interiors/house_06_lighthouse_side.tscn"
const FARM := "res://src/world/overworld/farm_top.tscn"
const SENTRY_PATH := "res://src/entities/enemies/alien_sentry.tscn"

var _out_dir: String = "user://screenshots"
var _game: Game = null


# The escape from the falling ship: the Overmind falls and the clock starts,
# then the great hall with its wreckage and the ceiling coming down, then
# the village after the end with the knights home.
func _show_escape() -> void:
	await _show_room(CORE, &"South", Vector2(320, 300), "")
	var overmind := _game.room.get_node(^"Actors/Overmind") as Overmind
	overmind.open_eye()
	overmind.take_hit(overmind.health, overmind.position + Vector2(0, 40), &"arrow")
	for _i: int in 400:
		if _game.get_escape() != null:
			break
		await get_tree().physics_frame
	for _i: int in 40:
		await get_tree().physics_frame
	await _save("32b_escape_starts")
	_game.get_hud().hide_message()
	_game.load_room(SHIP, &"Core")
	_game.player.position = Vector2(640, 430)
	for _i: int in 100:
		await get_tree().physics_frame
	await _save("32c_escape_hall")
	# Through the portal: home, where the knights now stand guard.
	var portal := _game.room.get_node(^"Actors/Portal") as Portal
	_game.player.global_position = portal.global_position
	for _i: int in 400:
		if _game.get_escape() == null and not _game.is_busy():
			break
		await get_tree().physics_frame
	_game.get_hud().hide_big_text()
	await _game.get_hud().fade(0.0, 0.05).finished
	await _show_room(VILLAGE, &"Start", Vector2(944, 450), "32d_knights_home")


# After the end: the Champion's Trial in the Proving Ring, with the Horned
# Brute out, then the Champion's Crest won.
func _show_champion() -> void:
	await _show_room(RING, &"West", Vector2(448, 410), "")
	var gong := _game.room.get_node(^"Actors/ChampionGong") as TrialGong
	gong.take_hit(1, gong.position + Vector2(0, 30), &"sword")
	for _i: int in 200:
		if gong.foes_left() > 0:
			break
		await get_tree().physics_frame
	_game.player.position = Vector2(448, 336)
	await _frames(20)
	await _save("50c_champion_trial")
	for _i: int in 600:
		if gong.is_won():
			break
		for enemy: Enemy in _game.room.enemies():
			if enemy.visible and enemy.is_alive():
				enemy.die()
		await get_tree().physics_frame
	await _frames(40)
	await _save("50d_champion_crest")
	# The purple has faded from the fields.
	await _show_room(FIELDS, &"West", Vector2(520, 380), "05b_green_fields")
	# East of the shore, the wreck of the mothership; its scout eye marks the
	# map wherever something is still hidden.
	await _show_room(FALLEN_SHIP, &"Shore", Vector2(17 * 32, 10 * 32), "56_fallen_ship")
	GameState.give_item(Items.SCOUT_EYE, 1, false)
	await _show_map("56b_scout_eye_map")
	GameState.items.erase(Items.SCOUT_EYE)


# Back home after the trial: the trophy cabinet in the cottage with all six
# trophies, each still twinkling (src/entities/objects/trophy_shelf.gd).
func _show_trophies() -> void:
	for id: StringName in TrophyShelf.EARNED_BY:
		if id != Items.CHAMPION_CREST:
			GameState.set_flag(id)
	if not GameState.has_item(Items.CHAMPION_CREST):
		GameState.give_item(Items.CHAMPION_CREST, 1, false)
	await _show_room(COTTAGE, &"Door", Vector2(256, 168), "")
	_game.get_hud().hide_message()
	(_game.get_hud().get_node(^"RoomName") as PixelText).text = ""
	await _frames(5)
	await _save("10d_trophies")


# The five ending pages, each with its whole text.
func _show_ending() -> void:
	var ending := ENDING_SCENE.instantiate() as StoryIntro
	ending.next_scene = ""
	ending.music = null
	add_child(ending)
	for i: int in ending.page_count():
		await get_tree().create_timer(StoryIntro.FADE_TIME + 0.2).timeout
		ending.advance()
		await _frames(3)
		await _save("14a_ending_%d" % (i + 1))
		ending.advance()
	ending.queue_free()


# Shows a room with the hero at spot and takes a picture (none when
# file_name is empty).
func _show_room(room_path: String, entry: StringName, spot: Vector2, file_name: String) -> void:
	GameState.restore_full_health()
	_game.load_room(room_path, entry)
	_game.player.position = spot
	await _frames(40)
	if file_name != "":
		await _save(file_name)


# The stray dog in the woods, petted; then the hero's dog sitting beside the
# hero in the village, digging something up and what it found
# (src/entities/npcs/dog.gd). The dog stays out of the later pictures.
func _show_dog() -> void:
	await _show_room(WOODS, &"South", Vector2(600, 520), "")
	_game.get_hud().hide_message()
	var stray := _game.room.get_node(^"Actors/StrayDog") as StrayDog
	_game.player.position = stray.position + Vector2(32, 12)
	await _frames(5)
	stray.start_talking()
	await _frames(20)
	_game.get_dialogue_box().advance()
	await _frames(20)
	await _save("35j_stray_dog")
	_game.get_dialogue_box().queue_free()
	get_tree().paused = false
	await _show_room(VILLAGE, &"Start", Vector2(560, 400), "")
	_game.get_hud().hide_message()
	var dog := get_tree().get_first_node_in_group(&"dog") as Dog
	dog.position = _game.player.position + Vector2(-38, 6)
	var sprite := dog.get_node(^"Sprite") as Sprite2D
	for _i: int in 600:
		if sprite.frame == Dog.FRAME_SIT:
			break
		await _frames(1)
	await _save("35k_dog")
	_game.player.position = Vector2(336, 728)
	for _i: int in 300:
		if dog.state == Dog.State.DIG:
			break
		await _frames(1)
	await _frames(20)
	await _save("35l_dog_digging")
	for _i: int in 600:
		if GameState.has_flag(&"dug_village"):
			break
		await _frames(1)
	await _frames(10)
	await _save("35m_dog_found")
	GameState.flags.erase(Dog.ADOPTED_FLAG)
	_game.get_hud().hide_message()


# Hedda the smith's forge in the village with a piece of alien scrap near the
# hero, then Hedda talking, then the hero in starmetal mail, a steel plate
# knocked away with a CLANG! (src/core/armor.gd). None of it stays for the
# later pictures.
func _show_smithy() -> void:
	GameState.scrap = 7
	GameState.set_flag(ScrapPickup.FOUND_FLAG)
	GameState.counters_changed.emit()
	await _show_room(VILLAGE, &"Start", Vector2(1150, 300), "")
	_game.get_hud().hide_message()
	var actors := _game.room.get_node(^"Actors")
	# Far enough from the hero that it does not fly to them yet.
	Loot.drop_scrap(actors, _game.player.position + Vector2(-40, 56), 1)
	await _frames(30)
	await _save("35n_smithy")
	var hedda := actors.get_node(^"HeddaSmith") as Villager
	_game.player.position = hedda.position + Vector2(32, 12)
	await _frames(5)
	await _show_talk(hedda, "35o_smith_talk")
	GameState.set_flag(Armor.TEMPERED_FLAG)
	GameState.give_item(Items.MAIL, 1, false)
	actors.get_node(^"IronMail").queue_free()
	_game.player.position = Vector2(1150, 300)
	await _frames(10)
	_game.player.take_damage(1, _game.player.position + Vector2(20, 0))
	await _frames(12)
	await _save("35p_mail_plates")
	# With the Golden Edge, the Starmetal Edge on Hedda's table; then its
	# violet swing.
	actors.get_node(^"StarmetalMail").queue_free()
	GameState.give_item(Items.SWORD_UPGRADE, 1, false)
	_game.player.position = Vector2(1185, 290)
	_game.get_hud().hide_message()
	await _frames(30)
	await _save("35q_star_edge")
	GameState.set_flag(Items.SWORD_TEMPERED_FLAG)
	# Given again, as a purchase would: the HUD shows the new blade.
	GameState.give_item(Items.SWORD_UPGRADE, 1, false)
	actors.get_node(^"StarmetalEdge").queue_free()
	# Not blinking any more from the blow in the picture before.
	for _i: int in 120:
		if not _game.player.is_invincible():
			break
		await _frames(1)
	_game.player.facing = Vector2.LEFT
	_game.player.start_attack()
	await _frames(5)
	await _save("35r_star_edge_swing")
	GameState.items.erase(Items.MAIL)
	GameState.items.erase(Items.SWORD_UPGRADE)
	var smith_flags: Array[StringName] = [
		Armor.TEMPERED_FLAG, ScrapPickup.FOUND_FLAG, &"smith_met", Items.SWORD_TEMPERED_FLAG
	]
	for flag: StringName in smith_flags:
		GameState.flags.erase(flag)
	GameState.scrap = 0
	GameState.counters_changed.emit()
	Armor.fill()
	_game.get_hud().hide_message()


# The hero's sword batting an alien orb back: the orb, gold now, flies back
# at the alien sentry that fired it (src/entities/projectiles/enemy_shot.gd).
func _show_batted_orb() -> void:
	await _show_room(VILLAGE, &"Start", Vector2(420, 420), "")
	_game.get_hud().hide_message()
	_game.player.facing = Vector2.RIGHT
	var sentry := (load(SENTRY_PATH) as PackedScene).instantiate() as Enemy
	sentry.position = _game.player.position + Vector2(190, 10)
	_game.room.add_actor(sentry)
	# It stands still and holds its fire: the orb below is the picture's own.
	sentry.set_physics_process(false)
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = Vector2.LEFT
	shot.position = _game.player.position + Vector2(110, -30)
	_game.room.add_actor(shot)
	for _i: int in 120:
		if shot.position.x - _game.player.position.x < 60.0:
			break
		await get_tree().physics_frame
	_game.player.start_attack()
	for _i: int in 60:
		if not is_instance_valid(shot) or shot.batted:
			break
		await get_tree().physics_frame
	for _i: int in 6:
		await get_tree().physics_frame
	await _save("43b_orb_batted")
	sentry.queue_free()


# The sword's combo (src/entities/player/hero_combo.gd): the third swing, the
# finisher, with the streak in the HUD; then a long streak, FURY.
func _show_combo() -> void:
	var hero := _game.player
	var combo := hero.get_node(^"Combo") as HeroCombo
	var walker_scene := load("res://src/entities/enemies/alien_walker.tscn") as PackedScene
	var foe := walker_scene.instantiate() as Enemy
	foe.max_health = 40
	# On the walls' layer: the sword hits it, it does not hurt the hero.
	foe.collision_layer = 1
	foe.position = hero.position + Vector2(38, 0)
	_game.room.add_actor(foe)
	foe.set(&"wander_speed", 0.0)
	foe.set(&"chase_speed", 0.0)
	await _frames(20)
	for i: int in HeroCombo.STEPS:
		foe.position = hero.position + Vector2(38, 0)
		hero.facing = Vector2.RIGHT
		hero.start_attack()
		if i == HeroCombo.STEPS - 1:
			await _frames(6)
			await _save("04j_finisher")
		await _frames(int(hero.attack_time * 60.0) + 2)
	combo.streak = HeroCombo.FURY_HITS + 3
	await _frames(40)
	foe.position = hero.position + Vector2(38, 0)
	hero.facing = Vector2.RIGHT
	hero.start_attack()
	await _frames(6)
	await _save("04k_fury")
	foe.queue_free()
	combo.streak = 0
	await _frames(20)


# An elite alien walker in the fields, glowing gold, just after its ELITE!
func _show_elite() -> void:
	var walker := _game.room.get_node_or_null(^"Actors/AlienWalker") as Enemy
	if walker == null:
		return
	walker.make_elite()
	_game.player.position = walker.position + Vector2(110, 30)
	await _frames(25)
	await _save("05c_elite")
	# The banner for a feat just earned (src/ui/hud/feat_banner.gd).
	_game.get_hud().show_feat("GOLDEN FOE")
	await _frames(30)
	await _save("05d_feat_banner")
	# Gone again, so it does not stay in the next pictures.
	var banner := _game.get_hud().get_node(^"FeatBanner") as FeatBanner
	banner.set_process(false)
	banner.visible = false


# The Crypt Warden raising its sword at the hero, who is kept alive.
func _show_warden() -> void:
	var warden := _game.room.get_node_or_null(^"Actors/CryptWarden") as CryptWarden
	if warden == null:
		return
	_game.player.position = warden.position + Vector2(48, 4)
	for _i: int in 240:
		GameState.restore_full_health()
		if warden.state == CryptWarden.State.WIND_UP and warden.is_awake():
			break
		await get_tree().physics_frame
	await _frames(12)
	await _save("48f_crypt_warden")


# Sir Cedric asleep in his pod, the glass cracking, then breaking; then all
# five knights freed and guarding the portal, and one of them talking. The
# pods are whole again afterwards, for the other pictures.
func _show_pods() -> void:
	await _show_room(SHIP, &"Portal", Vector2(272, 500), "28b_ship_pod")
	var pod := _game.room.get_node_or_null(^"Actors/AlienPodCedric") as AlienPod
	if pod == null:
		return
	pod.take_hit(1, pod.global_position, &"sword")
	await _frames(10)
	await _save("28c_pod_cracked")
	pod.take_hit(1, pod.global_position, &"sword")
	pod.take_hit(1, pod.global_position, &"sword")
	await _frames(4)
	await _save("28d_pod_broken")
	var names: Array[String] = ["cedric", "isolde", "gareth", "brenna", "osric"]
	for knight: String in names:
		GameState.set_flag(StringName("pod_" + knight))
	await _show_room(SHIP, &"Portal", Vector2(640, 712), "28e_knights_guard")
	await _show_talk(_game.room.get_node(^"Actors/KnightBrenna") as Villager, "28f_knight_talk")
	for knight: String in names:
		GameState.flags.erase(StringName("pod_" + knight))


# Talks to a villager and shows their first line whole, with the portrait.
func _show_talk(villager: Villager, file_name: String) -> void:
	if villager == null:
		return
	villager.start_talking()
	await _frames(20)
	_game.get_dialogue_box().advance()
	await _frames(20)
	await _save(file_name)
	_game.get_dialogue_box().queue_free()
	get_tree().paused = false


# The Hopper Den: the Great Hopper's shockwaves after a landing, then the boss
# angry and its brood. The hero's hearts are filled while waiting (counted in
# physics frames: the game's own clock).
func _show_den() -> void:
	# Far from the doorway, so a knock does not send the hero out.
	await _show_room(DEN, &"Well", Vector2(5 * 32 + 16, 10 * 32), "")
	var boss := _game.room.get_node(^"Actors/GreatHopper") as GreatHopper
	boss.contact_damage = 0
	for _i: int in 300:
		if not is_instance_valid(boss) or boss.waves_sent > 0:
			break
		GameState.restore_full_health()
		await get_tree().physics_frame
	for _i: int in 12:
		GameState.restore_full_health()
		await get_tree().physics_frame
	await _save("53_den_boss")
	if not is_instance_valid(boss):
		return
	for _i: int in 6:
		boss.take_hit(1, boss.global_position, &"sword")
	# Until it has called its brood, and half a second more.
	var left := 30
	for _i: int in 630:
		if not is_instance_valid(boss) or left <= 0:
			break
		if boss.brood_called > 0:
			left -= 1
		GameState.restore_full_health()
		await get_tree().physics_frame
	await _save("53b_den_angry")


# Lands the fish on the line at once: a full catch bar, the green on the fish.
func _land_now(fishing: FishingGame) -> void:
	fishing.run_in = 99.0
	for _i: int in 30:
		if fishing.state != FishingGame.State.REEL:
			break
		fishing.catch_bar = 0.999
		fishing.zone_start = clampf(fishing.fish_at - 0.05, 0.0, 1.0 - fishing.zone_size)
		await _frames(1)
	await _frames(10)


# Fishing on the Sunny Shore: Maren and her fishing post, then the fishing
# game while the golden carp is reeled in, and the carp landed.
func _show_fishing() -> void:
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _show_room(BEACH, &"North", Vector2(11 * 32 + 16, 14 * 32 + 20), "54_fishing_spot")
	var spot := _game.room.get_node(^"Actors/FishingSpot") as FishingSpot
	spot.start_talking()
	await _frames(10)
	var fishing := spot.get_game()
	if fishing == null:
		return
	fishing.time_left = 0.0
	await _frames(3)
	fishing.fish = FishingGame.load_fish()[5]
	fishing.press()
	fishing.run_in = 99.0
	for _i: int in 30:
		fishing.catch_bar = 0.65
		fishing.zone_start = clampf(fishing.fish_at - 0.06, 0.0, 1.0 - fishing.zone_size)
		await _frames(1)
	await _save("54b_fishing_reel")
	fishing.run_in = 0.0
	await _frames(3)
	for _i: int in 4:
		fishing.press()
	await _frames(3)
	await _save("54b2_fishing_run")
	for _i: int in fishing.presses_needed():
		fishing.press()
	await _land_now(fishing)
	await _save("54c_golden_carp")
	fishing.stop()
	await get_tree().create_timer(0.2).timeout


# Fishing by any water: a line cast into the village pond, a trout landed,
# then the FISH page of the HERO screen (Tab) with a catch in it.
func _show_pond_fishing() -> void:
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _show_room(VILLAGE, &"Start", Vector2(17.5 * 32, 14.5 * 32), "")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	_game.player.facing = Vector2.DOWN
	_game.get_hud().hide_message()
	await _frames(4)
	await _save("54d_pond_hint")
	if not FishingLine.try_cast(_game.player):
		return
	await _frames(20)
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	if fishing == null:
		return
	await _save("54e_pond_fishing")
	fishing.time_left = 0.0
	await _frames(3)
	fishing.fish = FishBag.fish_data(&"brook_trout")
	fishing.press()
	await _land_now(fishing)
	await _save("54f_pond_trout")
	fishing.stop()
	await get_tree().create_timer(0.3).timeout
	for id: StringName in [&"minnow", &"perch", &"perch", &"silver_eel", &"red_crab", &"flounder"]:
		FishBag.add(id)
		GameState.set_flag(StringName(FishingGame.CAUGHT_PREFIX + id))
	GameState.set_flag(&"caught_old_boot")
	var screen := _game.open_hero_screen()
	screen.show_tab(HeroScreen.Tab.FISH)
	screen.focus_spot(1)
	await _frames(6)
	await _save("54g_bag")
	screen.close()
	await get_tree().create_timer(0.3).timeout


# Hydra's farm behind the cottage: a few rows of crops, some watered, some
# ready to pick, with the prompt over the patch the hero faces; then the seed
# stand and the shipping bin by the gate. The field is grass again after.
func _show_farm() -> void:
	var kinds: Array[StringName] = [&"turnip", &"carrot", &"pumpkin", &"starmelon"]
	for x: int in range(8, 18):
		for y: int in range(5, 10):
			var crop: StringName = kinds[(x - 8) / 3 % 4] if y > 5 else &""
			Farm.plots[Vector2i(x, y)] = {"crop": crop, "age": y - 6, "wet": x % 4 != 1}
	Farm.give(&"carrot_seeds", 5)
	Farm.basket[&"turnip"] = 3
	Farm.last_day = DayNight.day()
	await _show_room(FARM, &"South", Vector2(18 * 32 + 16, 5 * 32 + 20), "")
	_game.get_hud().hide_message()
	_game.player.facing = Vector2.LEFT
	await _frames(20)
	await _save("11b_farm")
	await _show_room(FARM, &"South", Vector2(15 * 32, 16 * 32), "11c_farm_stand")
	Farm.reset()


# Market Row, the village's west street with the inn, the tavern, the casino,
# the general store and the furniture shop; Meadow Harbor with the docks and
# Captain Corwin, a line cast into deep water off a dock, and inside Tobin's
# store, the Salty Gull (talking to Greta) and the inn (next to a bed).
func _show_harbor() -> void:
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _show_room(VILLAGE, &"Harbor", Vector2(-940, 384), "56c_market_row_west")
	await _show_room(VILLAGE, &"Harbor", Vector2(-380, 384), "56d_market_row_east")
	await _show_room(VILLAGE, &"Harbor", Vector2(-620, 560), "56e_market_square")
	await _show_room(HARBOR, &"East", Vector2(19 * 32, 12 * 32), "57_harbor")
	await _show_room(HARBOR, &"East", Vector2(25 * 32 + 16, 17 * 32), "57b_harbor_docks")
	await _show_room(HARBOR, &"East", Vector2(8 * 32 + 16, 20 * 32 + 16), "")
	_game.player.facing = Vector2.RIGHT
	if FishingLine.try_cast(_game.player):
		await _frames(20)
		await _save("57c_deep_water_fishing")
		var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
		if line != null and line.get_game() != null:
			line.get_game().stop()
		await get_tree().create_timer(0.3).timeout
	await _show_room(STORE, &"Door", Vector2(6 * 32, 4 * 32 + 24), "57d_general_store")
	await _show_room(TAVERN, &"Door", Vector2(6 * 32 + 16, 4 * 32 + 16), "57e_tavern")
	var greta := _game.room.get_node(^"Actors/GretaBarkeep") as Villager
	await _show_talk(greta, "57f_tavern_greta")
	await _show_room(INN, &"Door", Vector2(10 * 32 + 20, 5 * 32 + 14), "57g_inn")


# The deep sea off the docks: Captain Corwin's deal (eight kinds of fish for
# his sturdy line), the starfin landed, and the BAG with the deep-sea fish.
func _show_deep_sea() -> void:
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _show_room(HARBOR, &"East", Vector2(24 * 32 + 16, 20 * 32 + 8), "")
	var corwin := _game.room.get_node(^"Actors/CaptainCorwin") as Villager
	await _show_talk(corwin, "57h_corwin_deal")
	await _show_room(HARBOR, &"East", Vector2(8 * 32 + 16, 20 * 32 + 16), "")
	_game.player.facing = Vector2.RIGHT
	if not FishingLine.try_cast(_game.player):
		return
	await _frames(20)
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	if fishing == null:
		return
	fishing.time_left = 0.0
	await _frames(3)
	fishing.fish = FishBag.fish_data(&"starfin")
	fishing.press()
	await _land_now(fishing)
	await _save("57i_starfin_landed")
	fishing.stop()
	await get_tree().create_timer(0.3).timeout
	for id: StringName in [&"sea_bass", &"sea_bass", &"lanternfish", &"giant_tuna", &"flounder"]:
		FishBag.add(id)
		GameState.set_flag(StringName(FishingGame.CAUGHT_PREFIX + id))
	var screen := _game.open_hero_screen()
	screen.show_tab(HeroScreen.Tab.FISH)
	screen.focus_spot(15)
	await _frames(6)
	await _save("57j_bag_deep_fish")
	screen.close()
	await get_tree().create_timer(0.3).timeout


# The Salty Gull's card table: Marlow telling the rules of High or Low, then
# a game with a right guess turned over.
func _show_cards() -> void:
	await _show_room(TAVERN, &"Door", Vector2(10 * 32 + 16, 8 * 32 + 20), "")
	var marlow := _game.room.get_node(^"Actors/MarlowDealer") as CardDealer
	if marlow == null:
		return
	_game.player.facing = Vector2.UP
	await _show_talk(marlow, "57m_marlow_cards")
	await _frames(10)
	GameState.coins = 42
	marlow.start_talking()
	await _frames(4)
	var cards := marlow.get_game() as CardGame
	if cards == null:
		return
	cards.stacked = [4, 8]
	cards.deal()
	await _frames(30)
	cards.guess(true)
	await _frames(14)
	await _save("57n_high_or_low")
	cards.stop()
	await get_tree().create_timer(0.3).timeout


# The Lucky Star casino on Market Row: the hall, Viola, a slot machine
# spinning and then on the jackpot, and a hand of blackjack.
func _show_casino() -> void:
	await _show_room(CASINO, &"Door", Vector2(320, 290), "57s_casino")
	var viola := _game.room.get_node(^"Actors/ViolaHost") as Villager
	_game.player.position = viola.position + Vector2(-28, 0)
	_game.player.facing = Vector2.RIGHT
	await _show_talk(viola, "57t_casino_viola")
	GameState.coins = 500
	var opened := await _open_game("Slot2")
	var slots := opened as SlotGame
	if slots != null:
		slots.stacked = [5, 5, 5]
		slots.spin()
		await _frames(24)
		await _save("57u_slots_spinning")
		await _wait_until_still(slots)
		await _frames(30)
		await _save("57v_slots_jackpot")
		slots.stop()
		await get_tree().create_timer(0.3).timeout
	opened = await _open_game("BlackjackTable")
	var table := opened as BlackjackGame
	if table != null:
		table.stacked = [9, 5, 7, 22, 2, 34]
		table.deal()
		await _frames(100)
		table.hit()
		await _frames(150)
		await _save("57w_blackjack")
		table.stop()
		await get_tree().create_timer(0.3).timeout


# Hearth & Home on Market Row: the shop, Juniper, the catalogue on the sofa,
# then decorating the cottage at the planning desk and the cottage after.
func _show_furniture() -> void:
	await _show_room(FURNITURE_SHOP, &"Door", Vector2(288, 250), "57x_furniture_shop")
	var juniper := _game.room.get_node(^"Actors/JuniperCarpenter") as Villager
	_game.player.position = juniper.position + Vector2(0, 50)
	_game.player.facing = Vector2.UP
	await _show_talk(juniper, "57y_furniture_juniper")
	GameState.coins = 260
	var opened := await _open_game("JuniperCarpenter")
	var catalog := opened as FurnitureCatalog
	if catalog != null:
		catalog.choose(&"sofa")
		await _frames(10)
		await _save("57z_furniture_catalog")
		catalog.stop()
		await get_tree().create_timer(0.3).timeout
	for id: StringName in [&"sofa", &"fish_tank", &"sea_painting", &"floor_lamp", &"star_rug"]:
		Decor.owned[id] = 1
	await _show_room(COTTAGE, &"Door", Vector2(150, 316), "")
	opened = await _open_game("PlanDesk")
	var mode := opened as DecorateMode
	if mode == null:
		return
	for spot: Array in [[&"star_rug", Vector2i(4, 6)], [&"sofa", Vector2i(4, 5)]]:
		mode.selected = spot[0]
		mode.move_cursor(spot[1])
		mode.press()
	mode.selected = &"sea_painting"
	mode.move_cursor(Vector2i(16, 1))
	mode.press()
	mode.selected = &"fish_tank"
	mode.move_cursor(Vector2i(6, 7))
	await _frames(10)
	await _save("57za_decorating")
	mode.press()
	mode.selected = &"floor_lamp"
	mode.move_cursor(Vector2i(3, 5))
	mode.press()
	mode.stop()
	await get_tree().create_timer(0.3).timeout
	_game.player.position = Vector2(272, 260)
	await _frames(30)
	await _save("57zb_decorated_cottage")


func _open_game(actor: String) -> TableGame:
	var dealer := _game.room.get_node_or_null("Actors/" + actor) as CardDealer
	if dealer == null:
		return null
	dealer.start_talking()
	await _frames(4)
	return dealer.get_game()


func _wait_until_still(slots: SlotGame) -> void:
	for _i: int in 300:
		if slots.state == SlotGame.State.IDLE:
			return
		await _frames(1)


# Lighthouse Isle: the dock and the reef by day, Keeper Tamsin, a cast onto
# the reef, the dark climb inside the lighthouse, its great lamp lit, and the
# lighthouse shining over the sea at night. The lamp and the lantern are put
# out again after.
func _show_isle() -> void:
	await _show_room(ISLE, &"Dock", Vector2(19 * 32 + 16, 19 * 32), "57o_isle")
	await _show_room(ISLE, &"Lighthouse", Vector2(14 * 32, 11 * 32), "57p_isle_lighthouse")
	var tamsin := _game.room.get_node(^"Actors/KeeperTamsin") as Villager
	await _show_talk(tamsin, "57q_keeper_tamsin")
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _show_room(ISLE, &"Lighthouse", Vector2(6 * 32 + 16, 9 * 32 + 16), "")
	_game.player.facing = Vector2.LEFT
	if FishingLine.try_cast(_game.player):
		await _frames(20)
		await _save("57r_reef_fishing")
		var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
		if line != null and line.get_game() != null:
			line.get_game().stop()
		await get_tree().create_timer(0.3).timeout
	GameState.give_item(Items.LANTERN, 1, false)
	await _show_room(TOWER, &"Door", Vector2(4 * 32, 18 * 32), "57s_lighthouse_climb")
	await _show_room(TOWER, &"Door", Vector2(9 * 32 + 8, 6 * 32), "57t_lighthouse_lamp_lit")
	DayNight.enabled = true
	DayNight.wait_until_hour(22.0)
	await _show_room(ISLE, &"Lighthouse", Vector2(17 * 32, 5 * 32 + 16), "57u_isle_night")
	DayNight.enabled = false
	GameState.items.erase(Items.LANTERN)
	GameState.flags.erase(Lighthouse.LIT_FLAG)


# The Gull Cliffs: the gap in the shore's west cliff, the climb and the vent,
# the hero gliding up in its wind with the feather cloak, the cliff top, and
# the heat over the old mine's lava and the crystal cave's vent lifting the
# hero too.
func _show_cliffs() -> void:
	await _show_room(BEACH, &"Cliffs", Vector2(3 * 32, 10 * 32), "55_beach_west_gap")
	await _show_room(CLIFFS, &"Shore", Vector2(28 * 32, 22 * 32), "55b_gull_cliffs")
	GameState.give_item(Items.FEATHER_CLOAK, 1, false)
	await _show_room(CLIFFS, &"Shore", Vector2(17 * 32 + 16, 13 * 32), "")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	_game.get_hud().hide_message()
	_game.player.position = Vector2(17 * 32 + 16, 13 * 32)
	_game.player.velocity = Vector2.ZERO
	await _frames(8)
	Input.action_press(&"jump")
	await _frames(24)
	await _save("55c_gliding_updraft")
	Input.action_release(&"jump")
	await _show_room(CLIFFS, &"Shore", Vector2(7 * 32, 8 * 32), "55d_cliff_top")
	# With the cloak, heat from the old mine's first lava pit lifts the hero
	# towards the nook in the rock.
	await _show_room(MINE, &"West", Vector2(15 * 32, 9 * 32), "")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	_game.player.position = Vector2(15 * 32, 9 * 32)
	_game.player.velocity = Vector2.ZERO
	await _frames(8)
	Input.action_press(&"jump")
	await _frames(30)
	await _save("55e_mine_heat")
	Input.action_release(&"jump")
	# The alien vent on the Crystal Cave's brick shelf, and its piece of heart.
	await _show_room(CAVE, &"Top", Vector2(34 * 32 + 16, 9 * 32), "")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	_game.player.position = Vector2(34 * 32 + 16, 9 * 32)
	_game.player.velocity = Vector2.ZERO
	await _frames(8)
	Input.action_press(&"jump")
	await _frames(40)
	await _save("55f_cave_vent")
	Input.action_release(&"jump")


# Opens the map (or the QUESTS page) from the pause menu, takes a picture,
# and goes back.
func _show_map(file_name: String, journal: bool = false) -> void:
	_game.toggle_pause()
	await _frames(3)
	if journal:
		_game.get_pause_menu().open_journal()
	else:
		_game.get_pause_menu().open_map()
	await _frames(5)
	await _save(file_name)
	_game.toggle_pause()
	await _frames(3)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name + ".png")
	var error := image.save_png(path)
	print("screenshot %s: %s" % [path, error_string(error)])
