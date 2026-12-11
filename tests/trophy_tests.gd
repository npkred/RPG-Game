class_name TrophyTests
extends SmithyTests
## Game checks of the trophy cabinet in the hero's cottage
## (src/entities/objects/trophy_shelf.gd): empty in a new game, a trophy for
## each boss beaten and one for the Champion's Crest, each new one named
## once, and all of it kept in a saved game. Also holds the check of the
## map's tips, which tests/run_tests.gd calls, and of the shop tips and the
## HUD's tips (src/ui/hud/world_tip.gd, src/ui/hud/hud_tips.gd), and of the
## edges and shadows laid over overworld tiles (src/world/tile_shading.gd).
## tests/dog_tests.gd extends this script; this one extends
## tests/smithy_tests.gd.

# Where the hero stands to look at the cabinet, just in front of it.
const BY_CABINET := Vector2(224, 124)
# Somewhere away from it, to walk off.
const AWAY_FROM_CABINET := Vector2(256, 200)
# Where the hero stands to read a shop item's tip, from the item: just in
# front of it, not touching it.
const BY_SHOP_ITEM := Vector2(0, 26)
# A spot in Tobin's store far from every shop item.
const AWAY_FROM_SHOP := Vector2(352, 120)


func test_trophy_shelf() -> void:
	await _start_game(COTTAGE, &"Door")
	await _frames(2)
	var shelf := _find_actor("TrophyShelf") as TrophyShelf
	_check(shelf != null, "a trophy cabinet stands in the cottage")
	if shelf == null:
		await _stop_game()
		return
	_check(TrophyShelf.count() == 0, "it is empty in a new game")
	var message := await _look_at_cabinet()
	_check(message.contains("EMPTY"), "walking up to it says so: " + message)
	GameState.set_flag(&"burrower_queen")
	_check(TrophyShelf.count() == 1 and TrophyShelf.is_earned(1), "the queen's fang is in it")
	var new := TrophyShelf.new_trophies()
	_check(new.size() == 1 and new[0] == 1, "and twinkles, as it is new")
	message = await _look_at_cabinet()
	_check(message.contains("NEW TROPHY") and message.contains("FANG"), "it is named: " + message)
	_check(TrophyShelf.new_trophies().is_empty(), "then it stops twinkling")
	message = await _look_at_cabinet()
	_check(message.contains("1 OF 6"), "after that the cabinet counts its trophies: " + message)
	for boss: StringName in [&"horned_brute", &"great_hopper", &"crypt_warden", &"overmind"]:
		GameState.set_flag(boss)
	GameState.give_item(Items.CHAMPION_CREST, 1, false)
	_check(TrophyShelf.count() == 6, "every boss and the Champion's Crest add a trophy")
	message = await _look_at_cabinet()
	_check(message.contains("5 NEW TROPHIES"), "several new ones are counted: " + message)
	message = await _look_at_cabinet()
	_check(message.contains("ALL 6"), "a full cabinet says so: " + message)
	GameState.save_game()
	GameState.load_game()
	_check(TrophyShelf.count() == 6, "the trophies are kept in a saved game")
	_check(TrophyShelf.new_trophies().is_empty(), "and so is which ones the hero has seen")
	await _stop_game()


func test_shop_tips() -> void:
	await _start_game(STORE, &"Door")
	var potion := _shop_item(Items.POTION)
	var lantern := _shop_item(Items.LANTERN)
	_check(potion != null and lantern != null, "Tobin's store sells potions and a lantern")
	if potion == null or lantern == null:
		await _stop_game()
		return
	var tips := game.get_hud().get_world_tip()
	GameState.coins = 0
	var tip := await _shop_tip(potion)
	_check(tips.get_spot() == potion, "standing by the potions shows their tip")
	_check(
		tip.contains("POTIONS X1") and tip.contains("PRICE: 20 COINS"), "it says the price: " + tip
	)
	_check(tip.contains("YOU NEED 20 MORE COINS"), "and how many more coins it needs")
	GameState.add_coins(30)
	tip = await _shop_tip(lantern)
	_check(tip.contains("LANTERN") and tip.contains("SEE MUCH FURTHER"), "it says what it does")
	_check(tip.contains("WALK INTO IT TO BUY IT"), "and with enough coins how to buy it: " + tip)
	game.player.global_position = AWAY_FROM_SHOP
	await _frames(2)
	_check(tips.shown_text() == "", "walking away hides the tip")
	var middle := potion.tip_area().get_center()
	_check(tips.spot_under(middle) == potion, "the mouse over the potions points at them")
	_check(tips.spot_under(AWAY_FROM_SHOP) == null, "and away from them at nothing")
	game.player.global_position = lantern.global_position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.has_item(Items.LANTERN), "walking into the lantern buys it")
	_check(tips.shown_text() == "", "the tip hides while the message about it shows")
	await _check_hud_tips()
	await _stop_game()


# The HUD's tips (src/ui/hud/hud_tips.gd): the mouse on the hearts, a counter,
# the level or an item slot finds a tip that says what it is.
func _check_hud_tips() -> void:
	var hud := game.get_hud()
	GameState.potions = 2
	var hearts := _hud_tip_title(hud, HudBar.heart_spot(0) + Vector2(3, 3))
	_check(hearts.begins_with("HEARTS"), "the mouse on a heart finds its tip: " + hearts)
	var counters := hud.get_node(^"Counters") as Node2D
	var spot := counters.position + (counters.get_node(^"PotionIcon") as Node2D).position
	var potions := _hud_tip_title(hud, spot + Vector2(4, 3))
	_check(potions == "POTIONS 2", "on the potions, how many: " + potions)
	var level := _hud_tip_title(hud, (hud.get_node(^"Stats") as Node2D).position + Vector2(4, 3))
	_check(level == "LEVEL %d" % HeroStats.level, "on the level: " + level)
	var lantern := _hud_tip_title(hud, HudBar.SWORD_SLOT + Vector2(-18 + 7, 7))
	_check(lantern == "LANTERN", "on the slot of the lantern just bought: " + lantern)
	_check(HudTips.spot_at(hud, Vector2(160, 90)).is_empty(), "the middle of the screen has none")


# The title of the HUD's tip at this point (HUD pixels), or "".
func _hud_tip_title(hud: Hud, point: Vector2) -> String:
	var spot := HudTips.spot_at(hud, point)
	return "" if spot.is_empty() else str((spot["tip"] as Dictionary).get("title", ""))


# The shop item in the room that sells this item, or null.
func _shop_item(item_id: StringName) -> ShopItem:
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is ShopItem and (node as ShopItem).item_id == item_id:
			return node as ShopItem
	return null


# Walks away, then stands in front of a shop item; returns its tip's words.
func _shop_tip(item: ShopItem) -> String:
	game.player.global_position = AWAY_FROM_SHOP
	await _frames(2)
	game.player.global_position = item.global_position + BY_SHOP_ITEM
	await _frames(2)
	return game.get_hud().get_world_tip().shown_text()


# Walks off the cabinet and up to it again; returns what it says.
func _look_at_cabinet() -> String:
	game.get_hud().hide_message()
	game.player.global_position = AWAY_FROM_CABINET
	await _frames(3)
	game.player.global_position = BY_CABINET
	await _frames(3)
	return game.get_hud().current_message()


# Changes buttons in the Controls menu, the way a player would, then puts
# everything back. The lines under the rows tell what the chosen action does
# and which gamepad button does it.
func _check_controls_menu(menu: ControlsMenu) -> void:
	var saved := ConfigFile.new()
	var had_saved_file := saved.load(Controls.SAVE_PATH) == OK
	await _frames(1)
	_check(menu.row_text(&"attack").contains("LEFT CLICK"), "the menu lists the sword buttons")
	for action: StringName in Controls.ACTIONS:
		var words := ControlsMenu.describe_action(action)
		var fits := words[0].length() <= 52 and words[1].length() <= 52
		_check(words[0] != "" and fits, "the Controls menu tells what %s does" % action)
	_check(menu.about_text() == "WALK UP.\nGAMEPAD: D-PAD OR LEFT STICK", "it tells about MOVE UP")
	# Down to the SWORD row, Enter, then the new key.
	for _i: int in Controls.ACTIONS.find(&"attack"):
		_press_key(KEY_DOWN)
	_check(menu.about_text().contains("GAMEPAD: X"), "the line under the rows follows the choice")
	_press_key(KEY_ENTER)
	_check(menu.about_text().contains("ESC: KEEP IT"), "while waiting it says how to keep it")
	_press_key(KEY_Q)
	_check(menu.row_text(&"attack").contains("Q"), "Enter, then Q, makes Q a sword button")
	_check(Controls.describe(&"attack", 3).contains("Q"), "the new button works for the sword")
	var taken := Controls.rebind(&"jump", 1, _key(KEY_Q))
	_check(taken == &"attack", "a button given to another action is taken away")
	_check(not Controls.describe(&"attack", 3).contains("Q"), "the sword lost that button")
	_check(FileAccess.file_exists(Controls.SAVE_PATH), "changed buttons are saved")
	_press_key(KEY_R)
	_check(Controls.describe(&"jump") == "SPACE OR Z", "R puts every button back")
	_check(not FileAccess.file_exists(Controls.SAVE_PATH), "R removes the saved buttons")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(menu), "Esc closes the Controls menu")
	if had_saved_file:
		saved.save(Controls.SAVE_PATH)


# With more quests than fit on the QUESTS page, moving the focus past the
# last row shown scrolls the list, a click on the little arrow scrolls it
# back, and down from the last row goes to the counts below.
func _check_long_quest_list(pause_menu: PauseMenu) -> void:
	var flags := GameState.flags.duplicate()
	for quest: Dictionary in Journal.load_data().get("quests", []):
		if str(quest.get("known_if", "")) != "":
			GameState.set_flag(StringName(str(quest["known_if"])))
	var screen := pause_menu.open_journal()
	await _frames(1)
	var page := screen.get_page() as QuestsPage
	var rows := page.get_entries().size()
	_check(rows > QuestsPage.ROWS_SHOWN, "the QUESTS page lists every quest heard of")
	_check(page.shown_titles().size() == QuestsPage.ROWS_SHOWN, "nine quests fit on the page")
	for _i: int in QuestsPage.ROWS_SHOWN:
		_press_key(KEY_DOWN)
	var shown := page.shown_titles()
	var tip_title := screen.tip_text().get_slice("\n", 0)
	_check(
		page.focused == QuestsPage.ROWS_SHOWN and shown[shown.size() - 1] == tip_title,
		"moving past the last row scrolls the list"
	)
	screen.click(QuestsPage.UP_ARROW.get_center())
	_check(page.shown_titles()[0] == "SAVE THE KINGDOM", "a click on the arrow scrolls back up")
	screen.focus_spot(rows - 1)
	_press_key(KEY_DOWN)
	_check(page.spot_id(page.focused) == &"secrets", "down from the last quest goes to the counts")
	_check(screen.tip_text().begins_with("SECRETS"), "the count of secrets has a tip")
	_press_key(KEY_UP)
	_check(page.focused == rows - 1, "up from the counts goes back to the last quest")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	GameState.flags = flags


# Pointing at a place on the map shows its tip: the village, where the hero
# is and the main quest goes on, and the fields, a way not taken yet.
func _check_map_tips(world_map: WorldMap) -> void:
	world_map.point(world_map.place_rect("village").get_center())
	var about := world_map.tip_text()
	_check(
		about.begins_with("VILLAGE") and about.contains("YOU ARE HERE"),
		"pointing at the village tells that the hero is there"
	)
	_check(about.contains("QUESTS GO ON HERE"), "and that a quest goes on there")
	world_map.point(world_map.place_rect("fields").get_center())
	_check(world_map.tip_text().begins_with("???"), "a way not taken yet tells only ???")


func test_tile_shading() -> void:
	await _start_game(VILLAGE, &"Start")
	var shading := game.room.get_node_or_null(^"TileShading") as TileShading
	_check(shading != null, "an overworld room lays its edges and shadows over the tiles")
	if shading == null:
		await _stop_game()
		return
	var tiles := game.room.tiles
	_check(shading.get_index() == tiles.get_index() + 1, "just above the tiles, under the rest")
	_check(shading.piece_count() > 100, "with many pieces: %d" % shading.piece_count())
	var plain := PackedStringArray(["grass", "grass", "grass", "grass"])
	var found_plain := false
	var found_edge := false
	for cell: Vector2i in tiles.get_used_cells():
		var sides := shading.sides_at(cell)
		found_plain = found_plain or sides == plain
		found_edge = found_edge or (sides[0] != "" and sides[0] != sides[2])
	_check(found_plain, "a grass tile is grass on all four sides")
	_check(found_edge, "an edge tile has a different ground on two sides")
	await _stop_game()
	await _check_island_shading()
	await _start_game(CAVE, &"Top")
	_check(game.room.get_node_or_null(^"TileShading") == null, "a cave room has no such layer")
	await _stop_game()


## The islands' tile set brings its own edge sheet (its metadata): sand
## runs onto the sea there, and a bush cut on the sand leaves sand.
func _check_island_shading() -> void:
	await _start_game(PALM_SHORE, &"Town")
	var shading := game.room.get_node_or_null(^"TileShading") as TileShading
	_check(shading != null and shading.piece_count() > 100, "an island room is shaded too")
	var tiles := game.room.tiles
	var grounds: Dictionary = tiles.tile_set.get_meta("ground_tiles", {})
	_check(grounds.has("sand"), "the island tile set names its plain sand tile")
	var shore := false
	var bush := Vector2i(-1, -1)
	for cell: Vector2i in tiles.get_used_cells():
		var sides := shading.sides_at(cell) if shading != null else PackedStringArray()
		shore = (
			shore
			or (
				sides.size() == 4
				and sides[0] == "sand"
				and shading.sides_at(cell + Vector2i.DOWN)[0] == "water"
			)
		)
		var data := tiles.get_cell_tile_data(cell)
		if data.get_custom_data("cuttable") and data.get_custom_data("terrain") == "sand":
			bush = cell
	_check(shore, "the beach meets the sea")
	_check(bush != Vector2i(-1, -1), "a plant grows on the sand")
	if bush != Vector2i(-1, -1):
		game.room.cut_plants(tiles.to_global(tiles.map_to_local(bush)), 4.0)
		_check(
			tiles.get_cell_atlas_coords(bush) == grounds.get("sand"),
			"cut, it leaves plain sand behind"
		)
	await _stop_game()
