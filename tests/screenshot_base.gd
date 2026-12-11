extends Node
## What tests/take_screenshots.gd shares: the paths of the rooms, waiting,
## saving a picture, showing a room or a conversation, and the longer
## sequences of pictures (fishing, the docks, the casino, the night, the dog,
## the smith...).

const GAME_SCENE: PackedScene = preload("res://src/main/game.tscn")
const TITLE_SCENE: PackedScene = preload("res://src/main/main.tscn")
const VICTORY_SCENE: PackedScene = preload("res://src/ui/menus/victory_screen.tscn")
const STORY_SCENE: PackedScene = preload("res://src/ui/menus/story_intro.tscn")
const ENDING_SCENE: PackedScene = preload("res://src/ui/menus/story_ending.tscn")
const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
const CRAB_SCENE: PackedScene = preload("res://src/entities/enemies/sand_crab.tscn")
const GUNNER_SCENE: PackedScene = preload("res://src/entities/enemies/corsair_gunner.tscn")
const SUNHAVEN := "res://src/world/overworld/sunhaven_top.tscn"
const PALM_SHORE := "res://src/world/overworld/palm_shore_top.tscn"
const FARM := "res://src/world/overworld/farm_top.tscn"
const COTTAGE := "res://src/world/interiors/house_01_cottage_top.tscn"
const STOREHOUSE := "res://src/world/interiors/house_02_storehouse_top.tscn"
const STORE := "res://src/world/interiors/house_03_store_top.tscn"
const TAVERN := "res://src/world/interiors/house_04_tavern_top.tscn"
const INN := "res://src/world/interiors/house_05_inn_top.tscn"
const CASINO := "res://src/world/interiors/house_07_casino_top.tscn"
const FURNITURE_SHOP := "res://src/world/interiors/house_08_furniture_top.tscn"
const VERDANT := "res://src/world/overworld/verdant_isle_top.tscn"
const JUNGLE_HALL := "res://src/world/dungeons/jungle_temple_01_hall_top.tscn"
const JUNGLE_BOW := "res://src/world/dungeons/jungle_temple_02_bow_top.tscn"
const JUNGLE_LAIR := "res://src/world/dungeons/jungle_temple_03_lair_top.tscn"
const CORAL := "res://src/world/overworld/coral_isle_top.tscn"
const TIDE_HALL := "res://src/world/dungeons/tide_temple_01_hall_top.tscn"
const TIDE_DEEP := "res://src/world/dungeons/tide_temple_02_deep_top.tscn"
const TIDE_LAIR := "res://src/world/dungeons/tide_temple_03_lair_top.tscn"
const EMBER := "res://src/world/overworld/ember_isle_top.tscn"
const EMBER_HALL := "res://src/world/dungeons/ember_temple_01_hall_top.tscn"
const EMBER_FORGE := "res://src/world/dungeons/ember_temple_02_forge_top.tscn"
const EMBER_LAIR := "res://src/world/dungeons/ember_temple_03_lair_top.tscn"
const BLACKGALE := "res://src/world/overworld/blackgale_rock_top.tscn"
const FORT_YARD := "res://src/world/dungeons/blackgale_fort_01_yard_top.tscn"
const FORT_ARMORY := "res://src/world/dungeons/blackgale_fort_02_armory_top.tscn"
const FORT_DECK := "res://src/world/dungeons/blackgale_fort_03_deck_top.tscn"
const EYE := "res://src/world/overworld/eye_of_the_storm_top.tscn"
const CHAMPIONS_RING := "res://src/world/overworld/champions_ring_top.tscn"
const GROTTO_CAVE := "res://src/world/dungeons/smugglers_grotto_01_cave_top.tscn"
const GROTTO_HOARD := "res://src/world/dungeons/smugglers_grotto_02_hoard_top.tscn"
# Open grass in Sunhaven, west of the town square: room to swing a sword,
# throw a bomb and line creatures up.
const MEADOW := Vector2(560, 512)
# On Market Row, the street of shops in Sunhaven, between the inn and the
# Salty Gull.
const STREET := Vector2(912, 352)
# Near the Great Lighthouse on its point in Sunhaven, the whole tower in view.
const LIGHTHOUSE := Vector2(1960, 896)
# The end of the westmost pier in Sunhaven, with deep water just below it.
const PIER_END := Vector2(13 * 32, 30.5 * 32)
# On the clifftop of Palm Shore, near its waystone.
const CLIFFTOP := Vector2(560, 176)
# In Hedda's forge yard in Sunhaven, far enough from the things for sale that
# none of their tips shows.
const BY_FORGE := Vector2(2176, 300)

var _out_dir: String = "user://screenshots"
var _game: Game = null


# Shows a room with the hero at spot and takes a picture (none when
# file_name is empty).
func _show_room(room_path: String, entry: StringName, spot: Vector2, file_name: String) -> void:
	GameState.restore_full_health()
	_game.load_room(room_path, entry)
	_game.player.position = spot
	await _frames(40)
	if file_name != "":
		await _save(file_name)


# Shows a room with the hero at spot, takes away its creatures and any
# message on screen, and takes no picture: the picture is taken after.
func _show_calm_room(room_path: String, entry: StringName, spot: Vector2) -> void:
	await _show_room(room_path, entry, spot, "")
	_remove_foes()
	_game.get_hud().hide_message()
	await _frames(2)


# Takes every creature out of the room shown.
func _remove_foes() -> void:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()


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


# The sword's combo (src/entities/player/hero_combo.gd): the third swing, the
# finisher, with the streak in the HUD; then a long streak, FURY.
func _show_combo() -> void:
	var hero := _game.player
	var combo := hero.get_node(^"Combo") as HeroCombo
	var foe := CRAB_SCENE.instantiate() as Enemy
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
			await _save("06c_finisher")
		await _frames(int(hero.attack_time * 60.0) + 2)
	combo.streak = HeroCombo.FURY_HITS + 3
	await _frames(40)
	foe.position = hero.position + Vector2(38, 0)
	hero.facing = Vector2.RIGHT
	hero.start_attack()
	await _frames(6)
	await _save("06d_fury")
	foe.queue_free()
	combo.streak = 0
	await _frames(20)


# The creatures of the isles standing still round the hero, each in a pose
# of its own (src/entities/enemies/). The shade panther is not there: it
# hunts only at night (see _show_night()).
func _show_creatures() -> void:
	var lineup: Array[Enemy] = []
	for kind: Array in [
		["sand_crab", Vector2(-100, 10), 1],
		["ember_slime", Vector2(100, 10), 1],
		["corsair", Vector2(-200, 75), 0],
		["corsair_gunner", Vector2(200, 20), Gunner.CAST_FRAME],
		["gull", Vector2(-150, -85), 1],
		["jellyfish", Vector2(-50, -90), 1],
		["cinder_bat", Vector2(50, -95), 1],
		["snapjaw", Vector2(170, -40), 1],
		["shellback", Vector2(-90, 105), 0],
		["burrowing_vine", Vector2(40, 110), 2]
	]:
		var path := "res://src/entities/enemies/%s.tscn" % kind[0]
		var foe := (load(path) as PackedScene).instantiate() as Enemy
		foe.position = _game.player.position + (kind[1] as Vector2)
		_game.room.add_actor(foe)
		foe.set_physics_process(false)
		(foe.get_node(^"Sprite") as Sprite2D).frame = kind[2]
		lineup.append(foe)
	await _frames(3)
	await _save("07_creatures")
	for foe: Enemy in lineup:
		foe.free()


# Blood and gore: a sand crab, a gull and a corsair gunner beaten; then the
# damage numbers of two blows on a sand crab, and of a heart the hero loses.
func _show_gore() -> void:
	for kind: Array in [
		["sand_crab", Vector2(70, 10)],
		["gull", Vector2(-80, -20)],
		["corsair_gunner", Vector2(10, 70)]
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
	await _save("07c_gore")
	await _frames(120)
	await _save("07d_gore_after")
	var crab := CRAB_SCENE.instantiate() as Enemy
	crab.max_health = 9
	crab.position = _game.player.position + Vector2(80, 0)
	_game.room.add_actor(crab)
	crab.set_physics_process(false)
	await _frames(2)
	crab.take_hit(1, _game.player.global_position, &"sword")
	await _frames(14)
	crab.take_hit(2, _game.player.global_position, &"arrow")
	_game.player.take_damage(1, crab.global_position)
	await _frames(8)
	await _save("07e_damage_numbers")
	crab.free()
	GameState.restore_full_health()


# An elite sand crab on the beach of Palm Shore, glowing gold, just after its
# ELITE! It stands still, and the other creatures are gone.
func _show_elite() -> void:
	await _show_room(PALM_SHORE, &"Town", Vector2(750, 470), "")
	var crab := _game.room.get_node_or_null(^"Actors/SandCrab1") as Enemy
	if crab == null:
		return
	for foe: Enemy in _game.room.enemies():
		if foe != crab:
			foe.queue_free()
	crab.set_physics_process(false)
	crab.position = Vector2(640, 440)
	_game.player.position = crab.position + Vector2(110, 30)
	crab.make_elite()
	await _frames(25)
	await _save("10_elite")
	# The banner for a feat just earned (src/ui/hud/feat_banner.gd).
	_game.get_hud().show_feat("GOLDEN FOE")
	await _frames(30)
	await _save("10b_feat_banner")
	# Gone again, so it does not stay in the next pictures.
	var banner := _game.get_hud().get_node(^"FeatBanner") as FeatBanner
	banner.set_process(false)
	banner.visible = false


# Verdant Isle and its Jungle Temple: the boat waiting at the end of the
# first pier in Sunhaven, the island's beach and the temple steps, the hall
# with its power crystals, the push block in the bow chamber, and Thornmaw
# buried, then out of the ground with its jaws wide open.
func _show_verdant() -> void:
	GameState.set_flag(&"tamsin_sword")
	await _show_room(SUNHAVEN, &"Pier1", Vector2(13.25, 30.5) * 32.0, "09d_pier_boat")
	await _show_room(VERDANT, &"Boat", Vector2(23.5, 25) * 32.0, "09e_verdant_beach")
	await _show_room(VERDANT, &"Boat", Vector2(23.5, 8) * 32.0, "09f_temple_steps")
	await _show_calm_room(JUNGLE_HALL, &"South", Vector2(4, 7) * 32.0)
	await _save("09g_jungle_hall")
	await _show_calm_room(JUNGLE_BOW, &"West", Vector2(3.5, 7) * 32.0)
	await _save("09h_bow_chamber")
	# Thornmaw stays where it is: only the storm seal's message and the
	# room's name go.
	await _show_room(JUNGLE_LAIR, &"South", Vector2(6, 8.5) * 32.0, "")
	var boss := _game.room.get_node_or_null(^"Actors/Thornmaw") as Thornmaw
	if boss == null:
		return
	boss.set_physics_process(false)
	_game.get_hud().hide_message()
	_game.get_hud().show_room_name("")
	await _frames(2)
	await _save("09i_thornmaw_buried")
	boss.set_physics_process(true)
	boss.surface()
	await _frames(50)
	boss.set_physics_process(false)
	(boss.get_node(^"Sprite") as Sprite2D).frame = 3
	await _frames(2)
	await _save("09j_thornmaw_up")


# The boat at the second pier, Coral Isle (the north beach, the lagoon with
# the temple rising out of the reef, the cracked rock in the west), the Tide
# Temple's halls, and King Pincer standing guard, then dizzy.
func _show_coral() -> void:
	GameState.items[Items.JUNGLE_SHARD] = true
	await _show_room(SUNHAVEN, &"Pier2", Vector2(23.25, 30.5) * 32.0, "09k_pier2_boat")
	await _show_room(CORAL, &"Boat", Vector2(23.5, 8) * 32.0, "09l_coral_beach")
	await _show_room(CORAL, &"Boat", Vector2(23.5, 20) * 32.0, "09m_coral_lagoon")
	await _show_room(CORAL, &"Boat", Vector2(9, 16.5) * 32.0, "09n_coral_grotto")
	await _show_calm_room(TIDE_HALL, &"North", Vector2(12.5, 4.5) * 32.0)
	await _save("09o_tide_hall")
	await _show_calm_room(TIDE_DEEP, &"West", Vector2(5, 10) * 32.0)
	await _save("09p_tide_deep")
	await _show_room(TIDE_LAIR, &"North", Vector2(10.5, 3.5) * 32.0, "")
	var boss := _game.room.get_node_or_null(^"Actors/KingPincer") as KingPincer
	if boss == null:
		return
	boss.set_physics_process(false)
	_game.get_hud().hide_message()
	_game.get_hud().show_room_name("")
	await _frames(2)
	await _save("09q_king_pincer")
	boss.stun()
	(boss.get_node(^"Sprite") as Sprite2D).frame = KingPincer.DIZZY_FRAME
	await _frames(2)
	await _save("09r_king_pincer_dizzy")


# The boat at the third pier, Ember Isle (the camp by the pier, the river of
# lava and its bridge, the lava lake, the volcano's mouth), the Ember Temple's
# hall with a burning arrow on its way to a brazier, the forge, and
# Cinderhulk asleep, then smashing the floor.
func _show_ember() -> void:
	GameState.items[Items.TIDE_SHARD] = true
	await _show_room(SUNHAVEN, &"Pier3", Vector2(32.75, 30.5) * 32.0, "09s_pier3_boat")
	await _show_room(EMBER, &"Boat", Vector2(23.5, 7) * 32.0, "09t_ember_camp")
	await _show_room(EMBER, &"Boat", Vector2(23.5, 15) * 32.0, "09u_ember_river")
	await _show_room(EMBER, &"Boat", Vector2(15, 22) * 32.0, "09v_ember_lake")
	await _show_room(EMBER, &"Boat", Vector2(23.5, 29) * 32.0, "09w_ember_volcano")
	await _show_calm_room(EMBER_HALL, &"North", Vector2(12.5, 4.5) * 32.0)
	var arrow := (load("res://src/entities/projectiles/arrow.tscn") as PackedScene).instantiate()
	(arrow as Arrow).direction = Vector2(-0.6, 0.8)
	(arrow as Arrow).position = Vector2(416, 171) + Vector2(0.6, -0.8) * 40.0
	_game.room.add_actor(arrow as Arrow)
	await _frames(14)
	await _save("09x_ember_hall")
	await _show_calm_room(EMBER_FORGE, &"West", Vector2(4, 8) * 32.0)
	await _save("09y_ember_forge")
	await _show_room(EMBER_LAIR, &"North", Vector2(10.5, 3.5) * 32.0, "")
	var boss := _game.room.get_node_or_null(^"Actors/Cinderhulk") as Cinderhulk
	if boss == null:
		return
	_game.get_hud().hide_message()
	_game.get_hud().show_room_name("")
	await _frames(2)
	await _save("09z_cinderhulk_asleep")
	boss.wake()
	boss.start_smash()
	await _frames(int(boss.raise_time * 60.0) + 12)
	await _save("09za_cinderhulk_smash")


# Hydra's farm up the path north of Sunhaven: a few rows of crops, some
# watered, some ready to pick, with the prompt over the patch the hero faces;
# then the seed stand and the shipping bin by the gate. The field is grass
# again after.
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
	await _save("14_farm")
	await _show_room(FARM, &"South", Vector2(15 * 32, 16 * 32), "14b_farm_stand")
	Farm.reset()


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


# Fishing at the end of Maren's jetty on Palm Shore: the fishing post, then
# the fishing game while the golden carp is reeled in, and the carp landed.
func _show_fishing() -> void:
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _show_calm_room(PALM_SHORE, &"Town", Vector2(720, 760))
	await _save("15_fishing_spot")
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
	await _save("15b_fishing_reel")
	fishing.run_in = 0.0
	await _frames(3)
	for _i: int in 4:
		fishing.press()
	await _frames(3)
	await _save("15c_fishing_run")
	for _i: int in fishing.presses_needed():
		fishing.press()
	await _land_now(fishing)
	await _save("15d_golden_carp")
	fishing.stop()
	await get_tree().create_timer(0.2).timeout


# Fishing by any water: a line cast into the pond on the farm, a trout
# landed, then the FISH page of the HERO screen (Tab) with a catch in it.
func _show_pond_fishing() -> void:
	GameState.give_item(Items.FISHING_ROD, 1, false)
	# Just above the pond, in the east of the farm.
	await _show_calm_room(FARM, &"South", Vector2(28 * 32 + 16, 7 * 32 + 8))
	_game.player.facing = Vector2.DOWN
	await _frames(4)
	await _save("16_pond_hint")
	if not FishingLine.try_cast(_game.player):
		return
	await _frames(20)
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	if fishing == null:
		return
	await _save("16b_pond_fishing")
	fishing.time_left = 0.0
	await _frames(3)
	fishing.fish = FishBag.fish_data(&"brook_trout")
	fishing.press()
	await _land_now(fishing)
	await _save("16c_pond_trout")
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
	await _save("16d_fish_bag")
	screen.close()
	await get_tree().create_timer(0.3).timeout


# Inside the shops of Market Row: Tobin's store, the Salty Gull (talking to
# Greta) and the inn (next to a bed).
func _show_shops() -> void:
	await _show_room(STORE, &"Door", Vector2(6 * 32, 4 * 32 + 24), "17_store")
	await _show_room(TAVERN, &"Door", Vector2(6 * 32 + 16, 4 * 32 + 16), "17b_tavern")
	var greta := _game.room.get_node(^"Actors/GretaBarkeep") as Villager
	await _show_talk(greta, "17c_greta")
	await _show_room(INN, &"Door", Vector2(10 * 32 + 20, 5 * 32 + 14), "17d_inn")


# The docks of Sunhaven: Captain Corwin's deal (eight kinds of fish for the
# captain's sturdy line), a line cast into the deep sea off the end of a
# pier, the starfin landed, and the BAG with the deep-sea fish.
func _show_docks() -> void:
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _show_room(SUNHAVEN, &"Docks", Vector2(512, 780), "")
	var corwin := _game.room.get_node(^"Actors/CaptainCorwin") as Villager
	await _show_talk(corwin, "18_corwin")
	await _show_calm_room(SUNHAVEN, &"Docks", PIER_END)
	_game.player.facing = Vector2.DOWN
	if not FishingLine.try_cast(_game.player):
		return
	await _frames(20)
	await _save("18b_deep_sea")
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	if fishing == null:
		return
	fishing.time_left = 0.0
	await _frames(3)
	fishing.fish = FishBag.fish_data(&"starfin")
	fishing.press()
	await _land_now(fishing)
	await _save("18c_starfin")
	fishing.stop()
	await get_tree().create_timer(0.3).timeout
	for id: StringName in [&"sea_bass", &"sea_bass", &"lanternfish", &"giant_tuna", &"flounder"]:
		FishBag.add(id)
		GameState.set_flag(StringName(FishingGame.CAUGHT_PREFIX + id))
	var screen := _game.open_hero_screen()
	screen.show_tab(HeroScreen.Tab.FISH)
	screen.focus_id(&"starfin")
	await _frames(6)
	await _save("18d_deep_fish_bag")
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
	await _show_talk(marlow, "19_marlow")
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
	await _save("19b_high_or_low")
	cards.stop()
	await get_tree().create_timer(0.3).timeout


# The Lucky Star casino on Market Row: the hall, Viola, a slot machine
# spinning and then on the jackpot, and a hand of blackjack.
func _show_casino() -> void:
	await _show_room(CASINO, &"Door", Vector2(320, 290), "20_casino")
	var viola := _game.room.get_node(^"Actors/ViolaHost") as Villager
	_game.player.position = viola.position + Vector2(-28, 0)
	_game.player.facing = Vector2.RIGHT
	await _show_talk(viola, "20b_viola")
	GameState.coins = 500
	var opened := await _open_game("Slot2")
	var slots := opened as SlotGame
	if slots != null:
		slots.stacked = [5, 5, 5]
		slots.spin()
		await _frames(24)
		await _save("20c_slots_spinning")
		await _wait_until_still(slots)
		await _frames(30)
		await _save("20d_jackpot")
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
		await _save("20e_blackjack")
		table.stop()
		await get_tree().create_timer(0.3).timeout


# Hearth & Home on Market Row: the shop, Juniper, the catalogue on the sofa,
# then decorating the cottage at the planning desk and the cottage after.
# The clothes rack at Hearth & Home (src/ui/home/outfit_rack.gd): the rack
# with Hydra in TIDE TEAL bought and EMBER ORANGE chosen, then Hydra in the
# shop wearing BLOSSOM PINK. Hydra's own colours go back on after.
func _show_wardrobe() -> void:
	GameState.coins = 400
	await _show_room(FURNITURE_SHOP, &"Door", Vector2(480, 300), "")
	_game.player.facing = Vector2.UP
	var rack := await _open_game("ClothesRack") as OutfitRack
	if rack != null:
		rack.choose(&"tide")
		rack.use()
		rack.choose(&"ember")
		await _frames(10)
		await _save("21e_clothes_rack")
		rack.choose(&"blossom")
		rack.use()
		rack.stop()
		await get_tree().create_timer(0.3).timeout
	await _frames(20)
	await _save("21f_new_outfit")
	Outfits.wear(Outfits.DEFAULT)


func _show_furniture() -> void:
	await _show_room(FURNITURE_SHOP, &"Door", Vector2(288, 250), "21_furniture_shop")
	var juniper := _game.room.get_node(^"Actors/JuniperCarpenter") as Villager
	_game.player.position = juniper.position + Vector2(0, 50)
	_game.player.facing = Vector2.UP
	await _show_talk(juniper, "21b_juniper")
	GameState.coins = 260
	var opened := await _open_game("JuniperCarpenter")
	var catalog := opened as FurnitureCatalog
	if catalog != null:
		catalog.choose(&"sofa")
		await _frames(10)
		await _save("21c_catalog")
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
	await _save("21d_decorating")
	mode.press()
	mode.selected = &"floor_lamp"
	mode.move_cursor(Vector2i(3, 5))
	mode.press()
	mode.stop()
	await get_tree().create_timer(0.3).timeout
	_game.player.position = Vector2(272, 260)
	await _frames(30)
	await _save("21e_decorated")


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


# The long shadows of the late afternoon (src/effects/sun_shadows.gd) and a
# jungle tree turned see-through with the hero behind it; then Market Row at
# dusk and at night (src/effects/night.gd), the Great Lighthouse shining over
# the sea, Vesper the stargazer (out only at night), a star shard glowing on
# the lighthouse point, and on Palm Shore a shade panther crouched to pounce,
# its eyes red over the dark (src/entities/enemies/prowler.gd). The
# lighthouse is dark again after.
func _show_night() -> void:
	DayNight.enabled = true
	DayNight.wait_until_hour(17.5)
	await _show_calm_room(SUNHAVEN, &"Start", Vector2(400, 520))
	await _frames(40)
	await _save("25_behind_tree")
	for shot: Array in [[17.5, "25b_long_shadows"], [19.3, "25c_dusk"], [23.0, "25d_night"]]:
		DayNight.wait_until_hour(float(shot[0]))
		await _show_calm_room(SUNHAVEN, &"Start", STREET)
		await _frames(20)
		await _save(str(shot[1]))
	GameState.set_flag(Lighthouse.LIT_FLAG)
	await _show_calm_room(SUNHAVEN, &"Start", LIGHTHOUSE)
	await _frames(20)
	await _save("25e_lighthouse_night")
	var vesper := _game.room.get_node_or_null(^"Actors/VesperStargazer") as Villager
	if vesper != null:
		_game.player.position = vesper.position + Vector2(-30, 20)
		await _frames(5)
		await _show_talk(vesper, "25f_stargazer")
	GameState.flags.erase(Lighthouse.LIT_FLAG)
	await _show_calm_room(SUNHAVEN, &"Start", Vector2(1910, 1030))
	await _frames(20)
	await _save("25g_star_shard")
	await _show_room(PALM_SHORE, &"Town", CLIFFTOP, "")
	_game.get_hud().hide_message()
	var prowler := _game.room.get_node_or_null(^"Actors/ShadePanther") as Prowler
	if prowler != null:
		for foe: Enemy in _game.room.enemies():
			if foe != prowler:
				foe.queue_free()
		prowler.position = CLIFFTOP + Vector2(-130, -10)
		for _i: int in 400:
			if prowler.state == Prowler.State.CROUCH:
				break
			await _frames(1)
		await _frames(8)
		await _save("25h_prowler")
	GameState.restore_full_health()
	DayNight.enabled = false


# The stray dog on the clifftop of Palm Shore, petted; then the hero's dog
# sitting beside the hero, digging something up on the beach and what it
# found (src/entities/npcs/dog.gd). The dog stays out of the later pictures.
func _show_dog() -> void:
	await _show_calm_room(PALM_SHORE, &"Town", CLIFFTOP)
	var stray := _game.room.get_node(^"Actors/StrayDog") as StrayDog
	_game.player.position = stray.position + Vector2(32, 12)
	await _frames(5)
	await _show_talk(stray, "26_stray_dog")
	await _show_calm_room(PALM_SHORE, &"Town", CLIFFTOP)
	var dog := get_tree().get_first_node_in_group(&"dog") as Dog
	if dog == null:
		return
	dog.position = _game.player.position + Vector2(-38, 6)
	var sprite := dog.get_node(^"Sprite") as Sprite2D
	for _i: int in 600:
		if sprite.frame == Dog.FRAME_SIT:
			break
		await _frames(1)
	await _save("26b_dog")
	# Down on the beach, near the sand the dog digs up.
	_game.player.position = Vector2(300, 500)
	for _i: int in 300:
		if dog.state == Dog.State.DIG:
			break
		await _frames(1)
	await _frames(20)
	await _save("26c_dog_digging")
	for _i: int in 600:
		if GameState.has_flag(&"dug_shore"):
			break
		await _frames(1)
	await _frames(10)
	await _save("26d_dog_found")
	GameState.flags.erase(Dog.ADOPTED_FLAG)
	_game.get_hud().hide_message()


# Hedda the smith's forge yard in Sunhaven with a piece of scrap iron near
# the hero, then Hedda talking, then the hero in starmetal mail, a steel
# plate knocked away with a CLANG! (src/core/armor.gd). None of it stays for
# the later pictures.
func _show_smithy() -> void:
	GameState.scrap = 7
	GameState.set_flag(ScrapPickup.FOUND_FLAG)
	GameState.counters_changed.emit()
	await _show_room(SUNHAVEN, &"Start", BY_FORGE, "")
	_game.get_hud().hide_message()
	var actors := _game.room.get_node(^"Actors")
	# Far enough from the hero that it does not fly to them yet.
	Loot.drop_scrap(actors, _game.player.position + Vector2(-40, 56), 1)
	await _frames(30)
	await _save("27_smithy")
	var hedda := actors.get_node(^"HeddaSmith") as Villager
	_game.player.position = hedda.position + Vector2(32, 12)
	await _frames(5)
	await _show_talk(hedda, "27b_hedda")
	GameState.set_flag(Armor.TEMPERED_FLAG)
	GameState.give_item(Items.MAIL, 1, false)
	actors.get_node(^"IronMail").queue_free()
	_game.player.position = BY_FORGE
	await _frames(10)
	# Hit from the west, so the blow knocks the hero away from the things for
	# sale.
	_game.player.take_damage(1, _game.player.position + Vector2(-20, 0))
	await _frames(12)
	await _save("27c_mail_plates")
	# With the Golden Edge, the Starmetal Edge on Hedda's table; then its
	# violet swing.
	actors.get_node(^"StarmetalMail").queue_free()
	GameState.give_item(Items.SWORD_UPGRADE, 1, false)
	_game.player.position = Vector2(2169, 330)
	_game.get_hud().hide_message()
	await _frames(30)
	await _save("27d_star_edge")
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
	await _save("27e_star_edge_swing")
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


# The hero's sword batting a corsair's shot back: the shot, gold now, flies
# back at the corsair gunner that fired it
# (src/entities/projectiles/enemy_shot.gd).
func _show_batted_orb() -> void:
	await _show_calm_room(SUNHAVEN, &"Start", MEADOW)
	_game.player.facing = Vector2.RIGHT
	var gunner := GUNNER_SCENE.instantiate() as Enemy
	gunner.position = _game.player.position + Vector2(190, 10)
	_game.room.add_actor(gunner)
	# It stands still and holds its fire: the shot below is the picture's own.
	gunner.set_physics_process(false)
	(gunner.get_node(^"Sprite") as Sprite2D).frame = Gunner.CAST_FRAME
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
	await _save("30b_orb_batted")
	gunner.queue_free()


# Back home: the trophy cabinet in the cottage with all six trophies, each
# still twinkling (src/entities/objects/trophy_shelf.gd).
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
	await _save("33_trophies")


# The ending pages, each with its whole text.
func _show_ending() -> void:
	var ending := ENDING_SCENE.instantiate() as StoryIntro
	ending.next_scene = ""
	ending.music = null
	add_child(ending)
	for i: int in ending.page_count():
		await get_tree().create_timer(StoryIntro.FADE_TIME + 0.2).timeout
		ending.advance()
		await _frames(3)
		await _save("34_ending_%d" % (i + 1))
		ending.advance()
	ending.queue_free()


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name + ".png")
	var error := image.save_png(path)
	print("screenshot %s: %s" % [path, error_string(error)])
