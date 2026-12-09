class_name IsleTests
extends LifeTests
## Game checks of Lighthouse Isle: the rowing boat from Meadow Harbor's first
## dock and back, the reef round the isle and its fish, Keeper Tamsin, the
## dark tower of the lighthouse with its great lamp, the golden hook and the
## moonray.
## tests/run_tests.gd extends this script; this one extends
## tests/life_tests.gd.


# The rowing boat on Meadow Harbor's first dock rows the hero to Lighthouse
# Isle, and the isle's boat rows back. Round the isle the shallows are a reef;
# past them the sea is deep.
func test_rowing_to_the_isle() -> void:
	await _start_game(HARBOR, &"Boat")
	_remove_enemies()
	var boat := _find_actor("RowBoat") as RowBoat
	_check(boat != null and boat.target_room == ISLE, "a rowing boat waits on the first dock")
	if boat == null:
		return
	_check(boat.can_talk_with(game.player), "the hero can step into it from the dock")
	boat.start_talking()
	var arrived := await _wait_until(_arrived_in.bind(ISLE), 200)
	_check(arrived, "the boat rows to Lighthouse Isle")
	if not arrived:
		return
	_remove_enemies()
	var room := game.room
	_check(room.display_name == "LIGHTHOUSE ISLE", "the isle has its name")
	var dock := room.get_entry_position(&"Dock")
	_check(not room.is_solid_at(dock) and not room.is_water_at(dock), "the hero lands on a dock")
	var reef := Vector2(4.5 * T, 10.5 * T)
	var lagoon := Vector2(24.5 * T, 12.5 * T)
	var deep := Vector2(1.5 * T, 10.5 * T)
	_check(room.water_kind_at(reef) == "reef", "the shallows round the isle are a reef")
	_check(room.water_kind_at(lagoon) == "reef", "and so is the lagoon")
	_check(room.water_kind_at(deep) == "deep" and room.is_solid_at(deep), "past it the sea is deep")
	var back := _find_actor("RowBoat") as RowBoat
	_check(back != null and back.can_talk_with(game.player), "a boat waits by the isle's dock")
	if back != null:
		back.start_talking()
		var home := await _wait_until(_arrived_in.bind(HARBOR), 200)
		_check(home, "and rows back to Meadow Harbor")
		if home:
			var by_boat := game.room.get_entry_position(&"Boat")
			_check(game.player.position.distance_to(by_boat) < 24.0, "the hero lands by the boat")
	await _stop_game()


# From the beach of the isle the reef fish bite: a coral snapper, a
# pufferfish and a parrotfish. The moonray comes only at night, once the lamp
# of the lighthouse burns again and the three reef fish are caught. With the
# golden hook a fish is landed with two good pulls.
func test_reef_fish() -> void:
	await _start_game(ISLE, &"Lighthouse")
	_remove_enemies()
	var hero := game.player
	hero.position = Vector2(6.5 * T, 9.5 * T)
	hero.facing = Vector2.LEFT
	GameState.give_item(Items.FISHING_ROD, 1, false)
	await _frames(2)
	_check(FishingLine.try_cast(hero), "from the beach the hero casts onto the reef")
	var line := get_tree().get_first_node_in_group(&"fishing_lines") as FishingLine
	var fishing := line.get_game() if line != null else null
	_check(fishing != null and fishing.water_kind == "reef", "the float lands on the reef")
	if fishing == null:
		await _stop_game()
		return
	for id: String in ["coral_snapper", "pufferfish", "parrotfish", "flounder"]:
		_check(_bites(fishing, id), "the fish of the reef bite: " + id)
	_check(not _bites(fishing, "brook_trout"), "trout of the ponds do not")
	fishing.water_kind = "sea"
	_check(not _bites(fishing, "coral_snapper"), "reef fish stay on the reef")
	fishing.water_kind = "reef"
	for id: String in ["coral_snapper", "pufferfish", "parrotfish"]:
		GameState.set_flag(StringName(FishingGame.CAUGHT_PREFIX + id))
	DayNight.enabled = true
	DayNight.wait_until_hour(23.0)
	_check(not _bites(fishing, "moonray"), "the moonray stays away while the lighthouse is dark")
	GameState.set_flag(Lighthouse.LIT_FLAG)
	_check(_bites(fishing, "moonray"), "with the lamp lit it comes at night")
	DayNight.wait_until_hour(12.0)
	_check(not _bites(fishing, "moonray"), "but never by day")
	DayNight.enabled = false
	_check(FishingGame.pulls_needed() == 3, "three good pulls land a fish")
	GameState.give_item(Items.GOLDEN_HOOK, 1, false)
	_check(FishingGame.pulls_needed() == 2, "with the golden hook, two")
	await _hook_fish(fishing, FishBag.fish_data(&"parrotfish"))
	for _i: int in 2:
		fishing.marker = fishing.zone_start + fishing.zone_size / 2.0
		fishing.press()
	_check(fishing.state == FishingGame.State.CAUGHT, "two good pulls land the parrotfish")
	_check(FishBag.count(&"parrotfish") == 1, "it goes into the bag")
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.25).timeout
	await _stop_game()


# Keeper Tamsin asks for the great lamp to be lit. Its tower is dark inside;
# the lamp at the top lights only with the lantern, and then the dark lifts.
# Outside, the lighthouse shines again, Tamsin gives her golden hook and
# tells of the moonray.
func test_the_dark_lighthouse() -> void:
	await _start_game(ISLE, &"Lighthouse")
	_remove_enemies()
	var tamsin := _find_actor("KeeperTamsin") as Villager
	_check(tamsin != null, "Keeper Tamsin waits by the lighthouse")
	if tamsin == null:
		return
	tamsin.start_talking()
	await _close_dialogue()
	var asked := str(_quest_entry("lighthouse").get("text", ""))
	_check(asked.contains("LANTERN"), "she asks for the lamp to be lit: " + asked)
	var tower := _find_actor("Lighthouse") as Lighthouse
	_check(tower != null and not Lighthouse.is_lit(), "the lighthouse stands dark")
	Input.action_press(&"move_up")
	var inside := await _wait_until(_arrived_in.bind(TOWER), 200)
	Input.action_release(&"move_up")
	_check(inside, "its door leads into the tower")
	if not inside:
		return
	_remove_enemies()
	var shade := game.room.get_node_or_null(^"Darkness") as Darkness
	_check(game.room.side_view and shade != null, "the tower is a dark climb")
	var lamp := _find_actor("LighthouseLamp") as Brazier
	_check(lamp != null and lamp.brazier_id == Lighthouse.LIT_FLAG, "the great lamp is at the top")
	if lamp == null or shade == null:
		return
	game.player.global_position = lamp.global_position + Vector2(-20, 0)
	await _frames(4)
	var told := game.get_hud().current_message()
	_check(not lamp.is_lit() and told.contains("GREAT LAMP"), "it stays cold without a flame")
	game.player.global_position = Vector2(4 * T, 6 * T)
	await _frames(4)
	GameState.give_item(Items.LANTERN, 1, false)
	game.player.global_position = lamp.global_position + Vector2(-20, 0)
	await _frames(4)
	_check(Lighthouse.is_lit(), "the lantern lights the great lamp")
	var lifted := await _wait_until(shade.is_lifted, 400)
	_check(lifted, "and the dark in the tower lifts")
	game.load_room(TOWER, &"Door")
	await _frames(2)
	Input.action_press(&"move_left")
	var out := await _wait_until(_arrived_in.bind(ISLE), 200)
	Input.action_release(&"move_left")
	_check(out, "the doorway at the foot of the tower leads out")
	if not out:
		return
	tower = _find_actor("Lighthouse") as Lighthouse
	var sprite := tower.get_node(^"Sprite") as Sprite2D if tower != null else null
	_check(sprite != null and sprite.frame == 1, "outside, the lighthouse shines again")
	DayNight.enabled = true
	DayNight.wait_until_hour(23.0)
	await _frames(3)
	var beam := tower.get_node(^"Beam") as Node2D if tower != null else null
	_check(beam != null and beam.visible, "at night its beams sweep the sea")
	DayNight.enabled = false
	tamsin = _find_actor("KeeperTamsin") as Villager
	tamsin.start_talking()
	await _close_dialogue()
	_check(GameState.has_item(Items.GOLDEN_HOOK), "Tamsin gives her golden hook")
	_check(bool(_quest_entry("lighthouse").get("done", false)), "the QUESTS page ticks it off")
	tamsin.start_talking()
	await _close_dialogue()
	var tale := str(_quest_entry("moonray").get("text", ""))
	_check(tale.contains("CORAL SNAPPER"), "she tells of the moonray: " + tale)
	await _stop_game()
