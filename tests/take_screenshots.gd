extends Node
## Takes pictures of the title screen, the save slots, the Controls menu, every room, the
## pause menu, the map, the QUESTS page, a conversation, a bomb, the portal, the final boss and
## the victory screen, to look at the game without opening it. GitHub runs it
## after every push and offers the pictures as a download called
## "screenshots" on the run's page.
##
## Needs a real window (it does not work with --headless). Usage:
##   godot --path . res://tests/take_screenshots.tscn -- --out=/some/folder
## Without --out the pictures go to user://screenshots.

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

var _out_dir: String = "user://screenshots"
var _game: Game = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	# No boss title cards over the fights, except in the picture of one.
	BossIntro.enabled = false
	# No showers by themselves, except in the picture of one.
	Weather.enabled = false
	# Always day, except in the pictures of the night.
	DayNight.enabled = false
	# No elites by themselves either, except in the picture of one.
	Enemy.elites_appear = false
	# No feat banners in the pictures, except in the picture of one.
	Feats.enabled = false
	_take_all.call_deferred()


# The title's save slots after NEW GAME, with two saved adventures (in
# files of their own, deleted after).
func _show_save_slots() -> void:
	SaveSlots.base = "user://screenshot_save_game"
	var saves: Array[Array] = [[1, FIELDS, 4, 1520, false], [2, VILLAGE, 12, 9045, true]]
	for save: Array in saves:
		var file := ConfigFile.new()
		file.set_value("game", "room", save[1])
		file.set_value("level", "level", save[2])
		file.set_value("stats", "play_time", save[3])
		var done := PackedStringArray([String(ShipEscape.ESCAPED_FLAG)] if save[4] else [])
		file.set_value("world", "done", done)
		file.save(SaveSlots.path_of(save[0] as int))
	var title := TITLE_SCENE.instantiate()
	add_child(title)
	await _frames(5)
	title.call(&"choose", &"new_game")
	await _frames(5)
	await _save("01b_save_slots")
	# Slot 2 holds a won adventure: the empty slot 3 asks NORMAL or HERO MODE.
	title.call(&"choose", &"slot_3")
	await _frames(5)
	await _save("01c_hero_mode")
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
	await _save("02b_story")
	story.queue_free()

	GameState.new_game()
	GameState.max_health = 6
	GameState.restore_full_health()
	RoomManager.current_room_path = VILLAGE
	RoomManager.current_entry = &"Start"
	_game = GAME_SCENE.instantiate() as Game
	_game.start_new_game = false
	_game.change_scenes = false
	_game.autosave = false
	_game.arrival_grace = 0.0
	add_child(_game)
	await _frames(30)
	await _save("03_village_start")

	GameState.give_item(Items.SWORD)
	_game.player.position = Vector2(600, 400)
	_game.player.facing = Vector2.RIGHT
	await _frames(10)
	_game.player.start_attack()
	await _frames(4)
	await _save("04_village_sword")
	await _frames(20)
	_game.player.spin_attack()
	await get_tree().create_timer(0.1).timeout
	await _save("04b_spin_attack")
	# Cutting the patch of tall grass south-west of the start.
	await _frames(20)
	_game.player.position = Vector2(290, 496)
	_game.player.facing = Vector2.DOWN
	await _frames(10)
	_game.player.start_attack()
	await _frames(4)
	await _save("04c_grass_cut")
	# Arrows aimed with the mouse fly off at any angle: a ring of 16 shots.
	GameState.give_item(Items.BOW)
	_game.player.position = Vector2(600, 400)
	await _frames(20)
	for i: int in 16:
		var target := _game.player.global_position + Vector2.RIGHT.rotated(TAU * i / 16.0) * 100.0
		_game.player.shoot_towards(target + Vector2(0, -42))
	await _frames(7)
	await _save("04d_free_aim_arrows")
	# The five first creatures, drawn in detail, standing round the hero.
	var lineup: Array[Enemy] = []
	for kind: Array in [
		["enemies/alien_walker", Vector2(-80, 10), 1],
		["enemies/wisp", Vector2(0, -80), 2],
		["enemies/ghost_mage", Vector2(80, 10), GhostMage.CAST_FRAME],
		["enemies/blood_bat", Vector2(170, -30), 0],
		["bosses/horned_brute", Vector2(-180, 20), HornedBrute.HEAD_DOWN_FRAME]
	]:
		var foe := (load("res://src/entities/%s.tscn" % kind[0]) as PackedScene).instantiate()
		foe.position = _game.player.position + (kind[1] as Vector2)
		_game.room.add_actor(foe)
		foe.set_physics_process(false)
		(foe.get_node(^"Sprite") as Sprite2D).frame = kind[2]
		lineup.append(foe as Enemy)
	await _frames(3)
	await _save("04g_first_creatures")
	for foe: Enemy in lineup:
		foe.free()
	# Reaching a new level: the burst of light round the hero and LEVEL UP!
	HeroStats.add_xp(HeroStats.xp_to_next_level() - HeroStats.xp)
	await _frames(26)
	await _save("04h_level_up")
	_game.get_hud().hide_message()
	await get_tree().create_timer(LevelUpBurst.LIFETIME).timeout
	# Blood and gore: an alien walker, a blood bat and a ghost mage beaten.
	for kind: Array in [
		["alien_walker", Vector2(70, 10)],
		["blood_bat", Vector2(-80, -20)],
		["ghost_mage", Vector2(10, 70)]
	]:
		var path := "res://src/entities/enemies/%s.tscn" % kind[0]
		var foe := (load(path) as PackedScene).instantiate() as Enemy
		foe.heart_drop_chance = 0.0
		foe.coin_drop_chance = 0.0
		foe.position = _game.player.position + (kind[1] as Vector2)
		_game.room.add_actor(foe)
		foe.set_physics_process(false)
	await _frames(2)
	for foe: Node in get_tree().get_nodes_in_group(&"enemies"):
		(foe as Enemy).take_hit(9, _game.player.global_position, &"sword")
	await _frames(5)
	await _save("04e_gore_burst")
	await _frames(120)
	await _save("04f_gore_after")
	# Damage numbers: two blows on an alien walker, and a heart the hero loses.
	var walker_scene := load("res://src/entities/enemies/alien_walker.tscn") as PackedScene
	var walker := walker_scene.instantiate() as Enemy
	walker.max_health = 9
	walker.position = _game.player.position + Vector2(80, 0)
	_game.room.add_actor(walker)
	walker.set_physics_process(false)
	await _frames(2)
	walker.take_hit(1, _game.player.global_position, &"sword")
	await _frames(14)
	walker.take_hit(2, _game.player.global_position, &"arrow")
	_game.player.take_damage(1, walker.global_position)
	await _frames(8)
	await _save("04i_damage_numbers")
	walker.free()
	GameState.restore_full_health()

	await _show_room(FIELDS, &"West", Vector2(520, 380), "05_fields")
	await _show_elite()
	GameState.give_item(Items.BOW)
	await _show_room(FIELDS, &"West", Vector2(1000, 380), "06_fields_crystals")
	await _show_room(FIELDS, &"West", Vector2(190, 590), "36_lost_goat")
	await _show_room(WOODS, &"South", Vector2(576, 560), "41_woods")
	await _show_room(WOODS, &"South", Vector2(260, 300), "41b_woods_camp")
	await _show_room(WOODS, &"South", Vector2(960, 330), "41c_woods_grove")
	# Rowan's archery range: two targets hit, and the clock running.
	await _show_room(WOODS, &"South", Vector2(200, 330), "")
	var archery := _game.room.get_node(^"Actors/ArcheryRange") as ArcheryRange
	for target: ArcheryTarget in archery.targets().slice(0, 2):
		target.take_hit(1, target.position, &"arrow")
	await get_tree().create_timer(4.5).timeout
	await _save("51_archery")
	archery.time_left = 0.0
	# A burrower bursting out of the ground next to the hero.
	await _show_room(WOODS, &"South", Vector2(560, 330), "")
	var worm := _game.room.get_node(^"Actors/AlienBurrower") as AlienBurrower
	worm.position = _game.player.position + Vector2(70, 10)
	worm.surface()
	await get_tree().create_timer(1.0).timeout
	await _save("41d_burrower")
	# The hollow, and the Burrower Queen out of the ground, spitting a fan.
	await _show_room(HOLLOW, &"South", Vector2(384, 400), "42_hollow")
	await _show_room(HOLLOW, &"South", Vector2(18 * 32, 7 * 32), "42c_hollow_seal")
	await _show_room(HOLLOW, &"South", Vector2(384, 400), "")
	var queen := _game.room.get_node(^"Actors/BurrowerQueen") as BurrowerQueen
	queen.position = _game.player.position + Vector2(130, -10)
	queen.surface()
	for _i: int in 300:
		if queen.fans_fired > 0:
			break
		await get_tree().physics_frame
	for _i: int in 8:
		await get_tree().physics_frame
	await _save("42b_burrower_queen")
	# The old mine: the lift over the lava, the ledge up the shaft, and rotten
	# planks breaking behind the hero.
	await _show_room(MINE, &"West", Vector2(9 * 32, 16 * 32), "44_mine")
	await _show_room(MINE, &"West", Vector2(29 * 32 + 8, 6 * 32), "44b_mine_ledge")
	await _show_room(MINE, &"West", Vector2(27 * 32 + 16, 14 * 32), "")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	# Off the first plank just as it breaks, before falling into the lava.
	await get_tree().create_timer(0.5).timeout
	_game.player.position = Vector2(30 * 32 + 16, 14 * 32)
	await get_tree().create_timer(0.32).timeout
	await _save("44c_mine_planks")
	# Doran's lucky pickaxe on the floor at the far end of the mine.
	await _show_room(MINE, &"West", Vector2(37 * 32 + 16, 16 * 32), "45_mine_pickaxe")
	await _show_room(CAVE, &"Top", Vector2(112, 192), "07_cave_top")
	await _show_room(CAVE, &"Top", Vector2(1200, 640), "08_cave_bottom")
	# Under the brick shelf: the spider over the bow chest drops on the hero.
	await _show_room(CAVE, &"Top", Vector2(1110, 640), "39_cave_spider")
	await _show_map("08b_map_early")
	GameState.set_flag(&"goat_asked")
	GameState.set_flag(&"shell_asked")
	# A bounty up on the board in the village shows on the QUESTS page too.
	Bounties.read_board()
	await _show_map("40_journal", true)
	GameState.bounty_marks.clear()
	await _show_room(SHRINE, &"North", Vector2(352, 190), "38_shrine")
	# The puzzle solved: every stone in its socket and the seal gone.
	for id: StringName in [&"west", &"east", &"gate"]:
		GameState.set_flag(StringName("shrine_socket_" + id))
	for id: StringName in [&"west", &"east", &"middle"]:
		GameState.set_flag(StringName("shrine_block_" + id))
	GameState.set_flag(&"shrine_seal")
	await _show_room(SHRINE, &"North", Vector2(352, 360), "38b_shrine_solved")
	# The Sunken Crypt under the shrine: pitch dark without the lantern; with
	# it the hero sees much further, and a lit brazier and wisps light the dark.
	await _show_room(CRYPT, &"Shrine", Vector2(12 * 32 + 16, 4 * 32), "48_crypt_dark")
	GameState.give_item(Items.LANTERN, 1, false)
	GameState.set_flag(&"crypt_brazier_nw")
	await _show_room(CRYPT, &"Shrine", Vector2(6 * 32, 4 * 32 + 8), "48b_crypt_lantern")
	# The knight kneeling asleep in the middle of the crypt.
	await _show_room(CRYPT, &"Shrine", Vector2(13 * 32, 6 * 32), "48e_crypt_knight")
	# The cracked stone at the east end of the sanctum, in the lantern light.
	GameState.set_flag(&"crypt_seal")
	await _show_room(CRYPT, &"Shrine", Vector2(16 * 32, 15 * 32 + 24), "48c_crypt_tomb")
	# All four braziers burning: the dark is gone and the whole crypt is lit.
	for corner: String in ["ne", "sw", "se"]:
		GameState.set_flag(StringName("crypt_brazier_" + corner))
	# The knight has risen: the Crypt Warden, its sword raised to strike.
	await _show_room(CRYPT, &"Shrine", Vector2(12 * 32 + 16, 3 * 32 + 16), "48d_crypt_lit")
	await _show_warden()
	# Beaten, it frees Captain Aldric.
	GameState.set_flag(&"crypt_warden")
	await _show_room(CRYPT, &"Shrine", Vector2(14 * 32, 8 * 32 + 8), "")
	await _show_talk(_game.room.get_node(^"Actors/CaptainAldric") as Villager, "48g_aldric")
	# Home in the village, by the bakery (only for this picture).
	GameState.set_flag(&"aldric_freed")
	await _show_room(VILLAGE, &"Start", Vector2(560, 380), "")
	_game.get_hud().hide_message()
	await _frames(2)
	await _save("48h_aldric_village")
	GameState.flags.erase(&"aldric_freed")
	# The Proving Ring east of the shrine: the gong in a ring of sand. Once it
	# is struck the doorway shuts, and here the second wave of foes is out.
	await _show_room(RING, &"West", Vector2(14 * 32, 8 * 32), "50_ring")
	var gong := _game.room.get_node(^"Actors/TrialGong") as TrialGong
	gong.take_hit(1, gong.position, &"sword")
	while gong.foes_left() == 0:
		await _frames(1)
	for enemy: Enemy in _game.room.enemies():
		if _game.room.get_node(^"Actors/Wave1").is_ancestor_of(enemy):
			enemy.die()
	while gong.wave_index < 1 or gong.foes_left() == 0:
		await _frames(1)
	_game.player.position = Vector2(14 * 32, 10 * 32)
	await _frames(30)
	await _save("50b_ring_trial")
	await _show_room(WELL, &"Top", Vector2(10 * 32 + 16, 8 * 32), "52_well")
	# A springboard at the bottom of the well throwing the hero up.
	await _show_room(WELL, &"Top", Vector2(2 * 32 + 16, 28 * 32), "")
	_game.player.position = Vector2(4 * 32 + 16, 28 * 32 - 40)
	_game.player.velocity = Vector2.ZERO
	await _frames(12)
	await _save("52b_well_spring")
	# The cracked wall at the foot of the well, and the Great Hopper behind it.
	await _show_room(WELL, &"Top", Vector2(3 * 32 + 16, 28 * 32), "52c_well_cracked_wall")
	await _show_den()
	await _show_room(LAIR, &"West", Vector2(160, 260), "09_lair_boss")
	# The brute's title card as the fight starts.
	BossIntro.enabled = true
	await _show_room(LAIR, &"West", Vector2(160, 260), "")
	await get_tree().create_timer(0.5).timeout
	await _save("09b_boss_card")
	BossIntro.enabled = false
	# The brute's last moments, shaking, flashing and bleeding before it bursts
	# (only its picture: the brute is not counted as beaten).
	var brute := _game.room.get_node_or_null(^"Actors/HornedBrute") as Enemy
	if brute != null:
		BossFall.leave(brute, brute.get_node(^"Sprite") as Sprite2D, Rect2())
		brute.queue_free()
		await get_tree().create_timer(0.6).timeout
		await _save("09c_boss_fall")
	GameState.add_coins(37)
	GameState.give_item(Items.KEY, 1, false)
	await _show_room(COTTAGE, &"Door", Vector2(150, 150), "10_cottage")
	# The hero by the cottage bed, then asleep (src/entities/objects/bed.gd).
	await _show_room(COTTAGE, &"Door", Vector2(92, 142), "")
	_game.get_hud().hide_message()
	await _frames(5)
	await _save("10b_bed")
	var bed := _game.room.get_node(^"Actors/Bed") as Bed
	bed.start_talking()
	await get_tree().create_timer(Bed.FADE_TIME + 0.4).timeout
	await _save("10c_asleep")
	while bed.is_sleeping():
		await _frames(1)
	_game.get_hud().hide_message()
	await _show_room(STOREHOUSE, &"Door", Vector2(176, 200), "11_storehouse")
	await _show_room(BEACH, &"North", Vector2(460, 170), "12_beach_meadow")
	await _show_room(BEACH, &"North", Vector2(860, 420), "13_beach_crash_site")
	await _show_fishing()
	await _show_cliffs()
	# Two pieces of heart found: half a heart after the last one in the HUD.
	GameState.heart_pieces = 2
	await _show_room(VILLAGE, &"East", Vector2(1150, 470), "35_heart_piece")
	# The bounty board with its gold mark, then read: a new bounty goes up.
	await _show_room(VILLAGE, &"Start", Vector2(1150, 400), "")
	_game.get_hud().hide_message()
	await _frames(5)
	await _save("35b_bounty_board")
	_game.player.position = Vector2(1200, 362)
	await _frames(20)
	await _save("35c_bounty_read")
	GameState.bounty_marks.clear()
	_game.toggle_pause()
	await _frames(5)
	await _save("15_pause_menu")
	_game.get_pause_menu().open_options()
	await _frames(5)
	await _save("15b_options")
	_game.toggle_pause()
	# A shower of rain over the village (the next room is dry again).
	Weather.start_rain(999.0)
	await _show_room(VILLAGE, &"Start", Vector2(900, 400), "")
	_game.get_hud().hide_message()
	await _frames(5)
	await _save("35d_rain")
	Weather.stop_rain()
	# The village at dusk and at night (src/effects/night.gd).
	DayNight.enabled = true
	for shot: Array in [[19.3, "35e_dusk"], [23.0, "35f_night"]]:
		DayNight.wait_until_hour(float(shot[0]))
		await _show_room(VILLAGE, &"Start", Vector2(700, 420), "")
		_game.get_hud().hide_message()
		await _frames(20)
		await _save(str(shot[1]))
	# Vesper the stargazer, who comes out only at night, and a star shard
	# glowing in the woods (src/entities/pickups/star_shard.gd).
	var vesper := _game.room.get_node(^"Actors/VesperStargazer") as Villager
	_game.player.position = vesper.position + Vector2(30, 20)
	await _frames(5)
	vesper.start_talking()
	await _frames(20)
	_game.get_dialogue_box().advance()
	await _frames(20)
	await _save("35g_stargazer")
	_game.get_dialogue_box().queue_free()
	get_tree().paused = false
	await _show_room(WOODS, &"South", Vector2(930, 340), "")
	_game.get_hud().hide_message()
	await _frames(20)
	await _save("35h_star_shard")
	# An alien prowler in the fields at night, crouched to pounce: its eyes
	# glow red over the dark (src/entities/enemies/alien_prowler.gd).
	await _show_room(FIELDS, &"West", Vector2(560, 200), "")
	_game.get_hud().hide_message()
	var prowler := _game.room.get_node(^"Actors/AlienProwler") as AlienProwler
	for foe: Enemy in _game.room.enemies():
		if foe != prowler:
			foe.queue_free()
	prowler.position = Vector2(690, 180)
	for _i: int in 400:
		if prowler.state == AlienProwler.State.CROUCH:
			break
		await _frames(1)
	await _frames(8)
	await _save("35i_prowler")
	GameState.restore_full_health()
	DayNight.enabled = false
	await _show_dog()
	await _show_room(VILLAGE, &"Start", Vector2(560, 400), "16_village_people")
	var elder := _game.room.get_node(^"Actors/ElderWren") as Villager
	_game.player.position = elder.position + Vector2(26, 22)
	await _frames(5)
	elder.start_talking()
	await _frames(20)
	# Show the whole first line at once.
	_game.get_dialogue_box().advance()
	await _frames(20)
	await _save("17_dialogue")
	_game.get_dialogue_box().queue_free()
	get_tree().paused = false
	# Doran the miner by the well, and the shield and his lucky charm in the HUD.
	GameState.give_item(Items.SHIELD, 1, false)
	GameState.give_item(Items.LUCKY_CHARM, 1, false)
	await _show_room(VILLAGE, &"Start", Vector2(27 * 32 + 8, 9 * 32 + 8), "")
	_game.get_hud().hide_message()
	await _frames(2)
	await _save("45b_doran")
	# A waystone awake by the village road, and the map offering travel.
	for id: StringName in [&"village", &"fields", &"woods"]:
		GameState.set_flag(Waystone.flag_of(id))
	await _show_room(VILLAGE, &"Start", Vector2(13 * 32, 15 * 32 + 20), "")
	_game.get_hud().hide_message()
	await _frames(2)
	await _save("46_waystone")
	await _show_map("46b_waystone_map")
	# Orla the seer by the pond, telling a hint the hero paid for.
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
	await _save("46c_seer")
	_game.get_dialogue_box().queue_free()
	get_tree().paused = false

	# The cracked cliff on the beach: lit bomb, the blast, the cave mouth.
	GameState.give_item(Items.BOMBS, 5, false)
	await _show_room(BEACH, &"North", Vector2(16 * 32 + 70, 7 * 32 + 40), "18_cracked_cliff")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	_game.player.position = Vector2(16 * 32, 7 * 32 + 30)
	_game.player.facing = Vector2.UP
	await _frames(2)
	var bomb := _game.player.place_bomb()
	_game.player.position += Vector2(90, 40)
	_game.player.facing = Vector2.LEFT
	# Seconds, not frames: the bomb's fuse counts real time.
	await get_tree().create_timer(bomb.fuse_time - 0.3).timeout
	await _save("19_lit_bomb")
	await get_tree().create_timer(0.38).timeout
	await _save("20_bomb_blast")
	await get_tree().create_timer(1.0).timeout
	await _save("21_cave_mouth")
	await _show_room(GROTTO, &"Beach", Vector2(160, 384), "22_sea_grotto")
	await _show_room(GROTTO, &"Beach", Vector2(600, 384), "23_grotto_wall")
	# The shield stopping a shot that flies at the hero's front.
	GameState.give_item(Items.SHIELD, 1, false)
	await _show_room(VILLAGE, &"Start", Vector2(520, 420), "")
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
	await _save("43_shield_block")

	# Act 2: the portal in the lair, the alien mothership and the Overmind.
	GameState.set_flag(&"horned_brute")
	GameState.set_flag(&"grotto_wall")
	await _show_room(LAIR, &"Portal", Vector2(640, 330), "24_lair_portal")
	# With the three Kingstones (in the HUD) its light turns gold.
	for stone: StringName in Items.KINGSTONES:
		GameState.give_item(stone, 1, false)
	await _show_room(LAIR, &"Portal", Vector2(640, 330), "24b_lair_portal_gold")
	# The alien hatchery east of the lair: eggs and a fresh hatchling, then the
	# back chamber with the chest of the wind boots (and the boots in the HUD).
	await _show_room(HATCHERY, &"West", Vector2(330, 250), "")
	(_game.room.get_node(^"Actors/AlienEgg2") as AlienEgg).hatch()
	await _frames(30)
	await _save("47_hatchery")
	GameState.set_flag(&"hatchery_cleared")
	GameState.give_item(Items.WIND_BOOTS, 1, false)
	await _show_room(HATCHERY, &"West", Vector2(23 * 32, 11 * 32), "")
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	_game.get_hud().hide_message()
	await _frames(5)
	await _save("47b_hatchery_chamber")
	await _show_room(SHIP, &"Portal", Vector2(640, 680), "25_mothership_hall")
	await _show_room(SHIP, &"Portal", Vector2(640, 440), "26_energy_gate")
	await _show_room(SHIP, &"Portal", Vector2(1056, 330), "27_lava_crystal")
	await _show_room(SHIP, &"Portal", Vector2(250, 640), "28_closet_wall")
	await _show_pods()
	# A sword swing breaking the alien canister in the south-east corner.
	await _show_room(SHIP, &"Portal", Vector2(1160, 792), "37_canister")
	_game.player.facing = Vector2.RIGHT
	_game.player.start_attack()
	await _frames(4)
	await _save("37b_canister_break")
	GameState.set_flag(&"ship_gate")
	await _show_room(SHIP, &"Core", Vector2(640, 200), "29_antechamber")
	await _show_room(CORE, &"South", Vector2(320, 330), "30_overmind_shield")
	# The hero's Kingstones fly into the shield and shatter it; then wisps
	# guard the shut eye, until it opens (counted in physics frames).
	var overmind := _game.room.get_node(^"Actors/Overmind") as Overmind
	_game.get_hud().hide_message()
	for _i: int in 110:
		await get_tree().physics_frame
	await _save("31_kingstones_fly")
	for _i: int in 400:
		if overmind.is_shield_broken():
			break
		await get_tree().physics_frame
	await _frames(6)
	await _save("31b_shield_shatters")
	GameState.restore_full_health()
	_game.get_hud().hide_message()
	for _i: int in 70:
		await get_tree().physics_frame
	await _save("31c_overmind_wisps")
	overmind.open_eye()
	await get_tree().create_timer(0.4).timeout
	await _save("32_overmind_eye")
	await _show_map("34_world_map")
	await _show_map("40b_journal_late", true)
	# The CREATURES page with a few kinds beaten, the alien guard picked.
	for kind: StringName in [&"alien_walker", &"wisp", &"ghost_mage", &"alien_guard"]:
		GameState.defeated[kind] = 3
	GameState.defeated[&"horned_brute"] = 1
	_game.toggle_pause()
	await _frames(3)
	_game.get_pause_menu().open_bestiary().pick(6)
	await _frames(5)
	await _save("49_creatures")
	_game.toggle_pause()
	await _frames(3)
	# The FEATS page with a few feats done and HUNTER picked.
	GameState.foes_defeated = 37
	GameState.elites_defeated = 3
	for id: String in ["first_foe", "golden_foe", "seasoned", "stonebearer"]:
		GameState.set_flag(StringName(Feats.FLAG_PREFIX + id))
	_game.toggle_pause()
	await _frames(3)
	_game.get_pause_menu().open_feats().pick(1)
	await _frames(5)
	await _save("49b_feats")
	_game.toggle_pause()
	await _frames(3)
	# The CHARACTER page: level 6 with two points to spend, ATTACK chosen.
	HeroStats.level = 6
	HeroStats.xp = 70
	HeroStats.points = 2
	HeroStats.ranks[HeroStats.HEALTH] = 2
	HeroStats.ranks[HeroStats.ATTACK] = 1
	HeroStats.xp_changed.emit()
	_game.toggle_pause()
	await _frames(3)
	_game.get_pause_menu().open_character().pick(HeroStats.ATTACK)
	await _frames(5)
	await _save("49b_character")
	_game.toggle_pause()
	await _frames(3)
	await _save("49c_hud_level")
	# The ITEMS page, the sword picked.
	_game.toggle_pause()
	await _frames(3)
	_game.get_pause_menu().open_items().pick_item(Items.SWORD)
	await _frames(5)
	await _save("49d_items")
	_game.toggle_pause()
	await _frames(3)
	await _show_escape()
	await _show_champion()

	_game.queue_free()
	await _show_ending()
	var victory := VICTORY_SCENE.instantiate()
	add_child(victory)
	await _frames(10)
	await _save("14_victory")
	print("Screenshots saved in " + ProjectSettings.globalize_path(_out_dir))
	get_tree().quit()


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
	fishing.pulls = 2
	fishing.marker = maxf(fishing.zone_start - 0.2, 0.0)
	await _frames(6)
	await _save("54b_fishing_reel")
	fishing.marker = fishing.zone_start + fishing.zone_size / 2.0
	fishing.press()
	await _frames(10)
	await _save("54c_golden_carp")
	fishing.stop()
	await get_tree().create_timer(0.2).timeout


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
