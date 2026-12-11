extends "res://tests/screenshot_base.gd"
## Takes pictures of the title screen, the save slots, the Controls menu, the
## story, Sunhaven, Palm Shore, the farm and the houses, the hero fighting,
## fishing and playing cards, the creatures, the night, the pause menu, the
## map, the QUESTS page and the other pages, a conversation, the trophies,
## the ending and the victory screen, to look at the game without opening it.
## GitHub runs it after every push and offers the pictures as a download
## called "screenshots" on the run's page.
##
## Needs a real window (it does not work with --headless). Usage:
##   godot --path . res://tests/take_screenshots.tscn -- --out=/some/folder
## Without --out the pictures go to user://screenshots.
##
## This script says which pictures are taken, in order; tests/screenshot_base.gd
## holds the rooms' paths, the tools to take a picture and the longer
## picture sequences.


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	# No boss title cards over the pictures.
	BossIntro.enabled = false
	# No showers by themselves, except in the picture of one.
	Weather.enabled = false
	# Always day, except in the pictures of the night.
	DayNight.enabled = false
	# No elites by themselves either, except in the picture of one.
	Enemy.elites_appear = false
	# No scrap iron by itself, except in the picture of some.
	Enemy.scrap_drops = false
	# No feat banners in the pictures, except in the picture of one.
	Feats.enabled = false
	_take_all.call_deferred()


# The title's save slots after NEW GAME, with two saved adventures (in
# files of their own, deleted after).
func _show_save_slots() -> void:
	SaveSlots.base = "user://screenshot_save_game"
	var saves: Array[Array] = [[1, PALM_SHORE, 4, 1520, false], [2, SUNHAVEN, 12, 9045, true]]
	for save: Array in saves:
		var file := ConfigFile.new()
		file.set_value("game", "room", save[1])
		file.set_value("level", "level", save[2])
		file.set_value("stats", "play_time", save[3])
		var done := PackedStringArray([String(Game.WON_FLAG)] if save[4] else [])
		file.set_value("world", "done", done)
		file.save(SaveSlots.path_of(save[0] as int))
	var title := TITLE_SCENE.instantiate()
	add_child(title)
	await _frames(5)
	title.call(&"choose", &"new_game")
	await _frames(5)
	await _save("03_save_slots")
	# Slot 2 holds a won adventure: the empty slot 3 asks NORMAL or HERO MODE.
	title.call(&"choose", &"slot_3")
	await _frames(5)
	await _save("03b_hero_mode")
	title.queue_free()
	for slot: int in range(1, SaveSlots.COUNT + 1):
		if SaveSlots.is_used(slot):
			DirAccess.remove_absolute(SaveSlots.path_of(slot))
	SaveSlots.base = SaveSlots.DEFAULT_BASE


func _take_all() -> void:
	var title := TITLE_SCENE.instantiate()
	add_child(title)
	await _frames(20)
	await _save("01_title")
	title.call(&"open_controls_menu")
	await _frames(5)
	await _save("02_controls_menu")
	title.queue_free()
	await _show_save_slots()
	var story := STORY_SCENE.instantiate() as StoryIntro
	add_child(story)
	# Long enough for the picture to fade in.
	await get_tree().create_timer(StoryIntro.FADE_TIME + 0.2).timeout
	story.advance()
	await _frames(5)
	await _save("04_story")
	story.queue_free()

	GameState.new_game()
	GameState.max_health = 6
	GameState.restore_full_health()
	RoomManager.current_room_path = SUNHAVEN
	RoomManager.current_entry = &"Start"
	_game = GAME_SCENE.instantiate() as Game
	_game.start_new_game = false
	_game.change_scenes = false
	_game.autosave = false
	_game.arrival_grace = 0.0
	add_child(_game)
	await _frames(30)
	await _save("05_sunhaven")

	# The sword in the open grass west of the town square: a swing, the spin
	# attack and the combo.
	GameState.give_item(Items.SWORD)
	_game.get_hud().hide_message()
	_game.player.position = MEADOW
	_game.player.facing = Vector2.RIGHT
	await _frames(10)
	_game.player.start_attack()
	await _frames(4)
	await _save("06_sword")
	await _frames(20)
	_game.player.spin_attack()
	await get_tree().create_timer(0.1).timeout
	await _save("06b_spin_attack")
	await _frames(30)
	await _show_combo()
	# Cutting the tall grass west of the start.
	await _frames(20)
	_game.player.position = Vector2(7 * 32 + 16, 12 * 32)
	_game.player.facing = Vector2.DOWN
	await _frames(10)
	_game.player.start_attack()
	await _frames(4)
	await _save("06e_grass_cut")
	# Arrows aimed with the mouse fly off at any angle: a ring of 16 shots.
	GameState.give_item(Items.BOW)
	_game.get_hud().hide_message()
	_game.player.position = MEADOW
	await _frames(20)
	for i: int in 16:
		var target := _game.player.global_position + Vector2.RIGHT.rotated(TAU * i / 16.0) * 100.0
		_game.player.shoot_towards(target + Vector2(0, -42))
	await _frames(7)
	await _save("06f_free_aim_arrows")
	# Long enough for the arrows to fly out of the way.
	await _frames(60)
	await _show_creatures()
	# Reaching a new level: the burst of light round the hero and LEVEL UP!
	HeroStats.add_xp(HeroStats.xp_to_next_level() - HeroStats.xp)
	await _frames(26)
	await _save("07b_level_up")
	_game.get_hud().hide_message()
	await get_tree().create_timer(LevelUpBurst.LIFETIME).timeout
	await _show_gore()

	# Around Sunhaven: Market Row, the harbor with its piers, the Great
	# Lighthouse on its point and Hedda's forge yard.
	await _show_room(SUNHAVEN, &"Start", STREET, "08_street")
	await _show_room(SUNHAVEN, &"Docks", Vector2(736, 768), "08b_harbor")
	await _show_room(SUNHAVEN, &"Start", LIGHTHOUSE, "08c_lighthouse")
	await _show_room(SUNHAVEN, &"Start", Vector2(2170, 290), "08d_forge_yard")
	# Palm Shore: the grassy clifftop, the beach and Maren's jetty.
	await _show_room(PALM_SHORE, &"Town", CLIFFTOP, "09_shore_clifftop")
	await _show_room(PALM_SHORE, &"Town", Vector2(672, 448), "09b_shore_beach")
	await _show_room(PALM_SHORE, &"Town", Vector2(688, 700), "09c_shore_jetty")
	await _show_verdant()
	await _show_coral()
	await _show_ember()
	await _show_fort()
	await _show_storm()
	await _show_trial()
	await _show_pieces()
	await _show_grapple()
	await _show_grotto()
	await _show_elite()
	await _show_map("11_map_early")
	# Two quests heard of, and a bounty up on the board in Sunhaven: they
	# show on the QUESTS page.
	GameState.set_flag(&"maren_asked")
	GameState.set_flag(&"corwin_asked")
	Bounties.read_board()
	await _show_map("11b_quests", true)
	GameState.bounty_marks.clear()

	GameState.add_coins(37)
	GameState.give_item(Items.KEY, 1, false)
	await _show_room(COTTAGE, &"Door", Vector2(150, 150), "12_cottage")
	# The hero by the cottage bed, then asleep (src/entities/objects/bed.gd).
	await _show_room(COTTAGE, &"Door", Vector2(92, 142), "")
	_game.get_hud().hide_message()
	await _frames(5)
	await _save("12b_bed")
	var bed := _game.room.get_node(^"Actors/Bed") as Bed
	bed.start_talking()
	await get_tree().create_timer(Bed.FADE_TIME + 0.4).timeout
	await _save("12c_asleep")
	while bed.is_sleeping():
		await _frames(1)
	_game.get_hud().hide_message()
	await _show_room(STOREHOUSE, &"Door", Vector2(176, 200), "13_storehouse")
	await _show_farm()
	await _show_fishing()
	await _show_pond_fishing()
	await _show_shops()
	await _show_docks()
	await _show_cards()
	await _show_casino()
	await _show_furniture()
	await _show_wardrobe()
	# Two pieces of heart found: half a heart after the last one in the HUD.
	GameState.heart_pieces = 2
	await _show_room(SUNHAVEN, &"Start", Vector2(2142, 1006), "22_heart_piece")
	# The bounty board on the town square with its gold mark, then read: a
	# new bounty goes up.
	await _show_room(SUNHAVEN, &"Start", Vector2(958, 502), "")
	_game.get_hud().hide_message()
	await _frames(5)
	await _save("22b_bounty_board")
	_game.player.position = Vector2(1008, 464)
	await _frames(20)
	await _save("22c_bounty_read")
	GameState.bounty_marks.clear()
	_game.toggle_pause()
	await _frames(5)
	await _save("23_pause_menu")
	_game.get_pause_menu().open_options()
	await _frames(5)
	await _save("23b_options")
	_game.toggle_pause()
	# A shower of rain over Market Row (the next room is dry again).
	Weather.start_rain(999.0)
	await _show_room(SUNHAVEN, &"Start", STREET, "")
	_game.get_hud().hide_message()
	await _frames(5)
	await _save("24_rain")
	Weather.stop_rain()
	await _show_night()
	await _show_dog()
	await _show_smithy()
	# A talk with Mira the baker, the portrait beside the words.
	await _show_room(SUNHAVEN, &"Start", Vector2(762, 446), "")
	_game.get_hud().hide_message()
	await _show_talk(_game.room.get_node(^"Actors/BakerMira") as Villager, "28_dialogue")
	# The waystone awake on the town square, and the map offering travel.
	for id: StringName in [&"sunhaven", &"palm_shore"]:
		GameState.set_flag(Waystone.flag_of(id))
	await _show_room(SUNHAVEN, &"Waystone", Vector2(1208, 584), "")
	_game.get_hud().hide_message()
	await _frames(2)
	await _save("28b_waystone")
	await _show_map("28c_waystone_map")
	# Orla the seer by the square, telling a hint the hero paid for.
	GameState.set_flag(&"seer_met")
	GameState.add_coins(10)
	var seer := _game.room.get_node(^"Actors/OrlaSeer") as FortuneTeller
	_game.player.position = seer.position + Vector2(30, 6)
	await _frames(5)
	seer.start_talking()
	await _frames(20)
	# The whole first line, the next box, then the whole hint.
	for _i: int in 3:
		_game.get_dialogue_box().advance()
		await _frames(4)
	await _frames(16)
	await _save("28d_seer")
	_game.get_dialogue_box().queue_free()
	get_tree().paused = false

	# A bomb in the grass: lit, then the blast.
	GameState.give_item(Items.BOMBS, 5, false)
	await _show_calm_room(SUNHAVEN, &"Start", MEADOW)
	_game.player.facing = Vector2.UP
	var bomb := _game.player.place_bomb()
	_game.player.position += Vector2(90, 40)
	_game.player.facing = Vector2.LEFT
	# Seconds, not frames: the bomb's fuse counts real time.
	await get_tree().create_timer(bomb.fuse_time - 0.3).timeout
	await _save("29_lit_bomb")
	await get_tree().create_timer(0.38).timeout
	await _save("29b_bomb_blast")
	# The shield stopping a shot that flies at the hero's front.
	GameState.give_item(Items.SHIELD, 1, false)
	await _show_calm_room(SUNHAVEN, &"Start", MEADOW)
	_game.player.facing = Vector2.RIGHT
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = Vector2.LEFT
	shot.position = _game.player.position + Vector2(90, -20)
	_game.room.add_actor(shot)
	var shot_id := shot.get_instance_id()
	for _i: int in 120:
		if not is_instance_id_valid(shot_id):
			break
		await get_tree().physics_frame
	await _frames(2)
	await _save("30_shield_block")
	await _show_batted_orb()

	await _show_map("31_world_map")
	# The tip of the place the hero is in, as when the mouse points at it.
	_game.toggle_pause()
	await _frames(3)
	var world_map := _game.get_pause_menu().open_map()
	world_map.point(world_map.place_rect(world_map.current_place()).get_center())
	await _frames(3)
	await _save("31b_map_tip")
	_game.toggle_pause()
	await _frames(3)
	await _show_map("31c_quests_late", true)
	# The CREATURES page with a few kinds beaten, the corsair picked.
	for kind: StringName in [&"sand_crab", &"gull", &"jellyfish", &"corsair"]:
		GameState.defeated[kind] = 3
	_game.toggle_pause()
	await _frames(3)
	_game.get_pause_menu().open_bestiary().focus_id(&"corsair")
	await _frames(5)
	await _save("32_creatures")
	_game.toggle_pause()
	await _frames(3)
	# The FEATS page with a few feats done and HUNTER picked.
	GameState.foes_defeated = 37
	GameState.elites_defeated = 3
	for id: String in ["first_foe", "golden_foe", "seasoned", "stonebearer"]:
		GameState.set_flag(StringName(Feats.FLAG_PREFIX + id))
	_game.toggle_pause()
	await _frames(3)
	_game.get_pause_menu().open_feats().focus_spot(1)
	await _frames(5)
	await _save("32b_feats")
	_game.toggle_pause()
	await _frames(3)
	# The HERO page: level 6 with two points to spend, ATTACK in focus.
	HeroStats.level = 6
	HeroStats.xp = 70
	HeroStats.points = 2
	HeroStats.ranks[HeroStats.HEALTH] = 2
	HeroStats.ranks[HeroStats.ATTACK] = 1
	HeroStats.xp_changed.emit()
	_game.toggle_pause()
	await _frames(3)
	_game.get_pause_menu().open_character().focus_id(HeroStats.ATTACK)
	await _frames(5)
	await _save("32c_hero")
	_game.toggle_pause()
	await _frames(3)
	await _save("32d_hud_level")
	# The ITEMS page with the sword in focus, then the lantern (not found
	# yet: its tip tells where to look), then the UPGRADES page with the
	# bow's upgrade in focus.
	_game.toggle_pause()
	await _frames(3)
	var screen := _game.get_pause_menu().open_items()
	screen.focus_id(Items.SWORD)
	await _frames(5)
	await _save("32e_items")
	screen.focus_id(Items.LANTERN)
	await _frames(3)
	await _save("32f_items_not_found")
	screen.show_tab(HeroScreen.Tab.UPGRADES)
	screen.focus_id(Items.BOW_UPGRADE)
	await _frames(3)
	await _save("32g_upgrades")
	_game.toggle_pause()
	await _frames(3)
	await _show_trophies()

	_game.queue_free()
	await _show_ending()
	var victory := VICTORY_SCENE.instantiate()
	add_child(victory)
	await _frames(10)
	await _save("35_victory")
	print("Screenshots saved in " + ProjectSettings.globalize_path(_out_dir))
	get_tree().quit()


# Blackgale Rock and its fort: the boat at the fourth pier, the beach, the
# cannons by the road, the corsair camp and the fort gate; the yard, the
# armory with Bosun Wren in the cell, and Captain Vex on the roof of the keep,
# first on guard, then slashing. The story flags are taken back after.
func _show_fort() -> void:
	GameState.set_flag(&"lighthouse_lit")
	await _show_room(SUNHAVEN, &"Pier4", Vector2(42.75, 30.5) * 32.0, "09zb_pier4_boat")
	await _show_room(BLACKGALE, &"Boat", Vector2(23.5, 28) * 32.0, "09zc_blackgale_beach")
	await _show_room(BLACKGALE, &"Boat", Vector2(23.5, 17) * 32.0, "09zd_blackgale_cannons")
	await _show_room(BLACKGALE, &"Boat", Vector2(17, 19.5) * 32.0, "09ze_blackgale_camp")
	await _show_room(BLACKGALE, &"Fort", Vector2(23.5, 10) * 32.0, "09zf_blackgale_gate")
	await _show_room(FORT_YARD, &"South", Vector2(12.5, 9) * 32.0, "09zg_fort_yard")
	await _show_calm_room(FORT_ARMORY, &"West", Vector2(11, 8) * 32.0)
	await _save("09zh_fort_armory")
	_game.player.position = Vector2(19, 9.4) * 32.0
	_game.player.facing = Vector2.DOWN
	await _frames(10)
	await _show_talk(_game.room.get_node_or_null(^"Actors/BosunWren") as Villager, "09zi_wren")
	await _show_room(FORT_DECK, &"South", Vector2(10.5, 9) * 32.0, "")
	var boss := _game.room.get_node_or_null(^"Actors/CaptainVex") as CaptainVex
	if boss != null:
		_game.get_hud().hide_message()
		await _frames(30)
		await _save("09zj_captain_vex")
		boss.start_slash()
		await _frames(int((boss.raise_time + boss.slash_time * 0.5) * 60.0))
		await _save("09zk_vex_slash")
	GameState.flags.erase(&"lighthouse_lit")


# The boat into the Eye of the Storm, Thalassor rising, spitting, striking
# and calling lightning, and the calm Eye after the end.
func _show_storm() -> void:
	GameState.set_flag(&"captain_vex")
	await _show_room(BLACKGALE, &"Storm", Vector2(23.5, 33) * 32.0, "09zl_blackgale_storm_boat")
	await _show_room(EYE, &"Boat", Vector2(14.5, 16) * 32.0, "09zm_eye_of_the_storm")
	var boss := _game.room.get_node_or_null(^"Actors/Thalassor") as Thalassor
	if boss != null:
		_game.player.position = Vector2(11, 12) * 32.0
		_game.player.facing = Vector2.UP
		boss.wake()
		boss.guard_time = 99.0
		await _frames(int(boss.rise_time * 60.0) + 30)
		_game.get_hud().hide_message()
		await _save("09zn_thalassor")
		boss.start_attack(Thalassor.State.SPIT)
		await _frames(int((boss.spit_wind + 0.25) * 60.0))
		await _save("09zo_thalassor_spit")
		await _frames(90)
		GameState.restore_full_health()
		_game.player.position = Vector2(8, 11.5) * 32.0
		boss.start_attack(Thalassor.State.AIM)
		await _frames(int(boss.aim_time * 45.0))
		await _save("09zp_thalassor_aim")
		await _frames(50)
		await _save("09zq_thalassor_dazed")
		await _frames(int((boss.dazed_time + 1.5) * 60.0))
		GameState.restore_full_health()
		_game.player.position = Vector2(19, 12) * 32.0
		boss.start_attack(Thalassor.State.STORM)
		await _frames(int(StormBolt.WARN_TIME * 50.0))
		await _save("09zr_thalassor_storm")
		await _frames(int(StormBolt.WARN_TIME * 10.0) + 4)
		await _save("09zs_thalassor_lightning")
	GameState.set_flag(&"thalassor")
	GameState.set_flag(Game.WON_FLAG)
	await _show_room(EYE, &"Boat", Vector2(14.5, 12) * 32.0, "09zt_calm_eye")
	for flag: StringName in [&"captain_vex", &"thalassor", Game.WON_FLAG]:
		GameState.flags.erase(flag)


# The Champion's Trial after the end: the boat on Sunhaven's south beach, the
# ring and its gong, and an echo fighting.
func _show_trial() -> void:
	GameState.set_flag(Game.WON_FLAG)
	await _show_room(SUNHAVEN, &"Ring", Vector2(62, 34) * 32.0, "09zu_ring_boat")
	await _show_calm_room(CHAMPIONS_RING, &"Boat", Vector2(14.5, 4.5) * 32.0)
	_game.player.facing = Vector2.UP
	await _save("09zv_champions_ring")
	var gong := _game.room.get_node_or_null(^"Actors/Gong") as ChampionGong
	if gong != null:
		gong.round_delay = 0.1
		gong.strike()
		for i: int in 3:
			for _f: int in 60:
				if gong.echo() != null:
					break
				await _frames(1)
			if i < 2 and gong.echo() != null:
				gong.echo().die()
				await _frames(2)
		_game.player.position = Vector2(8.5, 11.5) * 32.0
		_game.player.facing = Vector2.RIGHT
		await _frames(40)
		GameState.restore_full_health()
		_game.get_hud().hide_message()
		await _save("09zw_trial_round_three")
	GameState.flags.erase(Game.WON_FLAG)


# Pieces of heart that are not just lying about: Gunners' Point on Blackgale
# Rock, with the cannon firing down the spit, and the one in Tobin's store;
# and Captain Vex's chart, which leads to the corsairs' hoard.
func _show_pieces() -> void:
	await _show_room(BLACKGALE, &"Boat", Vector2(40.5, 5.5) * 32.0, "")
	_game.player.facing = Vector2.UP
	await _frames(45)
	await _save("09zx_gunners_point")
	await _show_room(STORE, &"Door", Vector2(6.5, 8) * 32.0, "09zy_tobin_piece")
	# Captain Vex's chart, lying on the keep after the fight.
	GameState.set_flag(&"captain_vex")
	await _show_calm_room(FORT_DECK, &"South", Vector2(10.5, 8) * 32.0)
	_game.player.facing = Vector2.UP
	await _save("09zz_vex_chart")
	GameState.flags.erase(&"captain_vex")


# The corsair grapple: the rope pulls the hero over the pond on Verdant Isle
# to the post on the islet in the middle, and the hook dazes a crab.
func _show_grapple() -> void:
	GameState.give_item(Items.GRAPPLE, 1, false)
	await _show_calm_room(VERDANT, &"Boat", Vector2(13.5, 20.5) * 32.0)
	var grapple := _game.player.get_node(^"Grapple") as HeroGrapple
	var pond := _game.room.get_node_or_null(^"Actors/PondPost") as Node2D
	if grapple == null or pond == null:
		return
	_game.player.aim = _game.player.position.direction_to(pond.position)
	grapple.throw()
	for _f: int in 60:
		if grapple.is_pulling():
			break
		await _frames(1)
	await _frames(14)
	await _save("09zza_grapple_pull")
	await _show_calm_room(VERDANT, &"Boat", Vector2(24, 12) * 32.0)
	grapple = _game.player.get_node(^"Grapple") as HeroGrapple
	var crab := CRAB_SCENE.instantiate() as Enemy
	_game.room.add_actor(crab)
	crab.position = _game.player.position + Vector2(110, 0)
	await _frames(20)
	grapple.throw(_game.player.position.direction_to(crab.position))
	for _f: int in 30:
		if crab.is_dazed():
			break
		await _frames(1)
	await _frames(4)
	await _save("09zzb_grapple_daze")
	crab.queue_free()


# The Smugglers' Grotto: the sea cave with its posts, the gate to the hoard,
# the hoard with its elite guards, and the long chain's longer pull.
func _show_grotto() -> void:
	GameState.give_item(Items.GRAPPLE, 1, false)
	await _show_room(GROTTO_CAVE, &"West", Vector2(11.5, 11) * 32.0, "09zzc_grotto_cave")
	await _show_calm_room(GROTTO_CAVE, &"West", Vector2(28.5, 9) * 32.0)
	_game.player.facing = Vector2.UP
	await _frames(5)
	await _save("09zzd_grotto_gate")
	await _show_room(GROTTO_HOARD, &"South", Vector2(4, 8.5) * 32.0, "09zze_grotto_hoard")
	GameState.set_flag(Items.LONG_CHAIN_FLAG)
	await _show_calm_room(GROTTO_HOARD, &"South", Vector2(14.2, 4.6) * 32.0)
	var grapple := _game.player.get_node(^"Grapple") as HeroGrapple
	var post := _game.room.get_node_or_null(^"Actors/StrongboxPost") as Node2D
	if grapple != null and post != null:
		grapple.throw(_game.player.position.direction_to(post.position), 0.0)
		for _f: int in 60:
			if grapple.is_pulling():
				break
			await _frames(1)
		await _frames(10)
		await _save("09zzf_long_chain_pull")
	GameState.flags.erase(Items.LONG_CHAIN_FLAG)
