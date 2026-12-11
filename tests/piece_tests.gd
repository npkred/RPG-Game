class_name PieceTests
extends TrialTests
## Game tests for the four pieces of heart that are not just lying about: Old
## Nerys's gift for the moonray, the one the dog digs up on Verdant Isle, the
## one at the tip of Gunners' Point on Blackgale Rock and the one for sale in
## Tobin's store; and for the corsairs' hoard, which Captain Vex's chart
## leads to. run_tests.gd extends this and lists the tests.

const MOONRAY_FLAG := &"caught_moonray"


# Once the Great Light shines, Old Nerys tells of the moonray. Caught, it
# earns a piece of heart at the next talk, and only once.
func test_nerys_moonray_gift() -> void:
	await _start_game(CORAL, &"Boat")
	_remove_enemies()
	var nerys := _find_actor("OldNerys") as Villager
	_check(nerys != null, "Old Nerys lives on Coral Isle")
	if nerys == null:
		await _stop_game()
		return
	GameState.set_flag(&"nerys_met")
	GameState.set_flag(&"lighthouse_lit")
	var told := " ".join(nerys.current_lines()).contains("MOONRAY")
	_check(told, "once the Great Light shines, Nerys tells of the moonray")
	nerys.start_talking()
	await _close_dialogue()
	_check(not GameState.has_flag(&"nerys_piece"), "no gift before the moonray is caught")
	_check(_moonray_needs_the_light(), "the moonray waits for the Great Light")
	GameState.set_flag(MOONRAY_FLAG)
	await _talk_again(nerys)
	_check(GameState.has_flag(&"nerys_piece"), "for the moonray, Nerys gives a piece of heart")
	_check(GameState.heart_pieces == 1, "the piece is Hydra's (%d)" % GameState.heart_pieces)
	await _talk_again(nerys)
	_check(GameState.heart_pieces == 1, "Nerys gives it only once")
	_check(Journal.count("heart_pieces").x == 1, "the journal counts it as found")
	await _stop_game()


# The dog's best find: on Verdant Isle a piece of heart lies buried. Digging up
# all five buried things finishes the dog's quest.
func test_dog_digs_a_piece() -> void:
	await _start_game(VERDANT, &"Boat")
	_remove_enemies()
	var spot := _find_actor("DigSpot") as DigSpot
	var buried := spot != null and spot.item_id == Items.HEART_PIECE and spot.amount == 1
	_check(buried, "a piece of heart lies buried on Verdant Isle")
	if spot == null:
		await _stop_game()
		return
	spot.dig_up()
	await _frames(2)
	_check(GameState.heart_pieces == 1, "the dog digs it up for Hydra")
	_check(GameState.has_flag(&"dug_verdant"), "the spot is remembered")
	_check(Journal.count("heart_pieces").x == 1, "the journal counts the piece")
	GameState.set_flag(Dog.ADOPTED_FLAG)
	var quest := _dog_quest_data()
	_check(not Journal.entry_for(quest).get("done", true), "one dug up does not finish the quest")
	for id: StringName in DigSpot.SPOTS:
		GameState.set_flag(id)
	_check(Journal.entry_for(quest).get("done", false), "all five dug up finish it")
	await _stop_game()


# Gunners' Point: a sandspit with deep water on both sides and a cannon at its
# tip that fires straight down it. A swing of the sword bats a ball back into
# the cannon, which wrecks it, and the piece at the tip can be taken.
func test_gunners_point() -> void:
	await _start_game(BLACKGALE, &"Boat")
	_remove_enemies()
	_lots_of_hearts()
	GameState.give_item(Items.SWORD)
	var cannon := _find_actor("CannonPoint") as Cannon
	var piece := _find_actor("HeartPiece") as HeartPiece
	_check(cannon != null and piece != null, "a cannon and a piece of heart on Gunners' Point")
	if cannon == null or piece == null:
		await _stop_game()
		return
	_check(cannon.aim == Vector2.DOWN, "the cannon fires down the spit")
	var tiles := game.room.get_node(^"Tiles") as TileMapLayer
	var x := cannon.position.x
	var open := true
	var walled := true
	for row: int in range(2, 8):
		open = open and not RoomChecks.is_solid(tiles, Vector2(x, row * 32 + 16))
	for row: int in range(3, 6):
		for side: float in [-32.0, 32.0]:
			walled = walled and RoomChecks.is_solid(tiles, Vector2(x + side, row * 32 + 16))
	_check(open, "the spit is open ground from the beach to the tip")
	_check(walled, "with deep water on both sides, so the only way is up the spit")
	var hero := game.player
	hero.position = Vector2(x, 5.5 * 32.0)
	hero.facing = Vector2.UP
	var fired := func() -> bool: return cannon.shots > 0
	_check(await _wait_until(fired, 240), "the cannon fires at the hero on the spit")
	var ball := _find_actor_of(EnemyShot) as EnemyShot
	_check(ball != null and ball.direction.y > 0.0, "its ball flies down the spit")
	if ball != null:
		var near := func() -> bool:
			return not is_instance_valid(ball) or ball.position.distance_to(hero.position) < 96.0
		await _wait_until(near, 120)
		hero.facing = Vector2.UP
		hero.start_attack()
		var cannon_ref: WeakRef = weakref(cannon)
		var wrecked := func() -> bool: return cannon_ref.get_ref() == null
		_check(await _wait_until(wrecked, 120), "a ball batted back up the spit wrecks the cannon")
	hero.position = piece.position
	await _frames(3)
	_check(GameState.has_flag(&"blackgale_piece"), "the piece at the tip is Hydra's")
	_check(GameState.heart_pieces == 1, "one more piece of heart")
	await _stop_game()


# Tobin sells one piece of heart, for 250 coins, and only once.
func test_tobin_sells_a_piece() -> void:
	await _start_game(STORE, &"Door")
	var ware := _find_actor("HeartPiece") as ShopItem
	var offered := ware != null and ware.item_id == Items.HEART_PIECE and ware.price == 250
	_check(offered, "Tobin sells a piece of heart for 250 coins")
	if ware == null:
		await _stop_game()
		return
	var door := game.player.position
	GameState.add_coins(249)
	game.player.position = ware.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.heart_pieces == 0 and GameState.coins == 249, "249 coins are not enough")
	game.player.position = door
	await _frames(3)
	GameState.add_coins(1)
	game.player.position = ware.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.heart_pieces == 1 and GameState.coins == 0, "250 coins buy it")
	_check(GameState.has_flag(&"tobin_piece"), "it is sold only once")
	await _stop_game()
	await _start_game(STORE, &"Door", false)
	_check(_find_actor("HeartPiece") == null, "and it is gone from the floor for good")
	await _stop_game()


# Beating Captain Vex leaves the chart beside the heart container, and
# picking it up starts the hunt for the hoard. A game saved after Vex fell
# but without the chart finds it lying on the keep.
func test_vex_chart() -> void:
	await _start_game(FORT_DECK, &"South")
	_lots_of_hearts()
	var vex := _find_actor("CaptainVex") as Enemy
	_check(vex != null, "Captain Vex waits on the keep")
	if vex == null:
		await _stop_game()
		return
	vex.die()
	var dropped := func() -> bool: return _find_actor_of(QuestItem) != null
	_check(await _wait_until(dropped, 300), "beaten, Vex leaves a chart behind")
	var chart := _find_actor_of(QuestItem) as QuestItem
	_check(chart != null and chart.item_flag == &"vex_chart", "the chart is Vex's")
	_check(_hoard_entry().is_empty(), "the hoard is not in the journal yet")
	if chart != null:
		game.player.position = chart.position
		await _frames(3)
	_check(GameState.has_flag(&"vex_chart"), "the hero picks up the chart")
	var hunt := _hoard_entry()
	var known: bool = not hunt.is_empty() and hunt.get("done", true) == false
	_check(known, "and the hunt for the corsairs' hoard begins in the journal")
	_check(str(hunt.get("where", "")) == "coral", "it leads to Coral Isle")
	await _stop_game()
	GameState.new_game()
	GameState.set_flag(&"captain_vex")
	await _start_game(FORT_DECK, &"South", false)
	await _frames(3)
	var left := _find_actor_of(QuestItem) as QuestItem
	_check(left != null, "after an older game beat Vex, the chart still lies on the keep")
	_check(_find_actor("CaptainVex") == null, "and Vex stays beaten")
	await _stop_game()


# The hoard on the islet east of Coral Isle stays hidden, even from the dog,
# until Hydra has the chart. Then it holds coins and the scout's spyglass.
func test_corsairs_hoard() -> void:
	await _start_game(CORAL, &"Boat")
	var spot := _find_actor("HoardSpot") as DigSpot
	var hidden := spot != null and not spot.is_buried()
	_check(hidden and not spot.is_in_group(Dog.BURIED_GROUP), "without the chart, no hoard")
	if spot == null:
		await _stop_game()
		return
	spot.dig_up()
	_check(not GameState.has_item(Items.SCOUT_EYE), "and nothing to dig up")
	await _stop_game()
	GameState.set_flag(&"vex_chart")
	await _start_game(CORAL, &"Boat", false)
	spot = _find_actor("HoardSpot") as DigSpot
	_check(spot != null and spot.is_in_group(Dog.BURIED_GROUP), "with the chart, the dog smells it")
	if spot == null:
		await _stop_game()
		return
	var coins := GameState.coins
	spot.dig_up()
	await _frames(2)
	_check(GameState.has_item(Items.SCOUT_EYE), "the hoard holds the scout's spyglass")
	_check(GameState.coins == coins + spot.coins, "and %d coins" % spot.coins)
	_check(GameState.has_flag(&"dug_hoard"), "the spot is remembered")
	_check(_hoard_entry().get("done", false) == true, "the journal's hunt for the hoard is done")
	await _stop_game()


# The hunt for the corsairs' hoard as the journal shows it (empty while it is
# not known).
func _hoard_entry() -> Dictionary:
	for quest: Dictionary in Journal.load_data().get("quests", []):
		if str(quest.get("id", "")) == "hoard":
			return Journal.entry_for(quest)
	return {}


# True when the moonray (data/items/fish.json) bites only once the Great
# Lighthouse shines, as Nerys says.
func _moonray_needs_the_light() -> bool:
	for fish: Dictionary in FishingGame.load_fish():
		if str(fish.get("id", "")) == "moonray":
			return str(fish.get("if", "")) == "lighthouse_lit"
	return false


# Talks to a villager once more, after its talk has cooled down.
func _talk_again(villager: Villager) -> void:
	await get_tree().create_timer(0.7).timeout
	villager.start_talking()
	await _close_dialogue()


# The dog's quest in data/world/journal.json.
func _dog_quest_data() -> Dictionary:
	for quest: Dictionary in Journal.load_data().get("quests", []):
		if str(quest.get("id", "")) == "dog":
			return quest
	return {}
