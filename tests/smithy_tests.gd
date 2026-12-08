class_name SmithyTests
extends StoryTests
## Game checks of Hedda the smith: her forge in Meadow Village, the alien
## scrap beaten aliens leave, the iron mail she forges from it and tempers
## into starmetal mail, the Starmetal Edge she makes of the Golden Edge, and
## the steel plates of the mail, which take blows for the hero and mend by
## themselves (src/core/armor.gd).
## tests/trophy_tests.gd extends this script; this one extends
## tests/story_tests.gd.

# Where the hero stands to talk to Hedda, near enough to hear the anvil.
const BY_HEDDA := Vector2(1160, 212)
# Somewhere away from the two shop items, to walk off them.
const AWAY := Vector2(1160, 330)


func test_smithy() -> void:
	await _start_game(VILLAGE, &"Start")
	await _frames(2)
	_remove_enemies()
	var forge := _find_actor("Forge") as Forge
	var hedda := _find_actor("HeddaSmith") as Villager
	var iron := _find_actor("IronMail") as ShopItem
	var star := _find_actor("StarmetalMail") as ShopItem
	_check(forge != null and hedda != null, "Hedda the smith works at a forge in the village")
	_check(iron != null and star != null, "and sells mail there")
	if forge == null or hedda == null or iron == null or star == null:
		await _stop_game()
		return
	_check(forge.is_in_group(&"lights"), "the forge glows at night")
	_check(not star.is_for_sale() and not star.visible, "the starmetal mail is not there yet")
	_check(Armor.max_plates() == 0, "without mail the hero has no steel plates")
	var scrap_icon := game.get_hud().get_node(^"Counters/ScrapIcon") as Sprite2D
	_check(not scrap_icon.visible, "the HUD shows no scrap before any is found")
	_check(_smith_quest().is_empty(), "the QUESTS page does not know about Hedda yet")
	game.player.global_position = BY_HEDDA
	var rings := forge.rings()
	var rang := func() -> bool: return forge.rings() > rings
	_check(await _wait_until(rang, 420), "Hedda's anvil rings when the hero is near")
	_check(Villager.next_to(game.player) == hedda, "the hero can talk to Hedda")
	hedda.start_talking()
	await _close_dialogue()
	_check(GameState.has_flag(&"smith_met"), "talking to Hedda, the hero meets her")
	_check(str(_smith_quest().get("text", "")).contains("5 SCRAP"), "the QUESTS page says why")
	await _test_scrap_drops()
	await _test_buying_mail(iron, star)
	await _test_star_edge()
	await _test_plates()
	await _stop_game()


# A beaten alien with a Scrap Chance leaves alien scrap; the first piece says
# what it is for, and the HUD starts counting it.
func _test_scrap_drops() -> void:
	Enemy.scrap_drops = true
	var guard := GUARD_SCENE.instantiate() as Enemy
	guard.heart_drop_chance = 0.0
	guard.coin_drop_chance = 0.0
	guard.scrap_chance = 1.0
	guard.position = AWAY + Vector2(0, 60)
	game.room.add_actor(guard)
	await _frames(1)
	guard.die()
	await _frames(2)
	Enemy.scrap_drops = false
	var shards: Array[ScrapPickup] = []
	for node: Node in game.room.find_children("*", "", true, false):
		if node is ScrapPickup:
			shards.append(node as ScrapPickup)
	_check(shards.size() == 1, "a beaten alien guard leaves alien scrap (%d)" % shards.size())
	if shards.is_empty():
		return
	game.player.global_position = shards[0].global_position
	var picked := func() -> bool: return GameState.scrap == 1
	_check(await _wait_until(picked, 60), "touching it, the hero picks it up")
	var message := game.get_hud().current_message()
	_check(message.contains("ALIEN SCRAP"), "the first piece says what it is for: " + message)
	_check(GameState.has_flag(ScrapPickup.FOUND_FLAG), "and is remembered")
	await _frames(2)
	_check(game.get_hud().get_node(^"Counters/ScrapIcon").visible, "the HUD counts the scrap")


# Too little scrap buys nothing; enough buys the iron mail, and then the
# starmetal mail appears and tempers it; after that Hedda buys spare scrap.
func _test_buying_mail(iron: ShopItem, star: ShopItem) -> void:
	GameState.coins = 200
	game.player.global_position = iron.global_position
	await _frames(3)
	_check(not GameState.has_item(Items.MAIL), "with 1 scrap the hero cannot buy the mail")
	var message := game.get_hud().current_message()
	_check(message.contains("SCRAP"), "and is told how much scrap it costs: " + message)
	game.player.global_position = AWAY
	await _frames(3)
	GameState.scrap = 30
	game.player.global_position = iron.global_position
	await _frames(3)
	_check(GameState.has_item(Items.MAIL), "with enough scrap the hero buys the iron mail")
	_check(GameState.coins == 150 and GameState.scrap == 25, "paying 50 coins and 5 scrap")
	_check(Armor.max_plates() == Armor.IRON_PLATES, "iron mail has one steel plate")
	_check(GameState.armor_plates == Armor.IRON_PLATES, "and it is in place")
	_check(not is_instance_valid(iron), "it is sold only once")
	var quest := str(_smith_quest().get("text", ""))
	_check(quest.contains("STARMETAL"), "the QUESTS page tells of tempering it: " + quest)
	_check(await _wait_until(star.is_for_sale, 10), "then Hedda offers starmetal mail")
	_check(star.visible, "and it shows")
	game.player.global_position = AWAY
	await _frames(3)
	game.player.global_position = star.global_position
	await _frames(3)
	_check(GameState.has_flag(Armor.TEMPERED_FLAG), "the hero has the mail tempered")
	_check(GameState.coins == 30 and GameState.scrap == 10, "paying 120 coins and 15 scrap")
	_check(Armor.max_plates() == Armor.STARMETAL_PLATES, "starmetal mail has two plates")
	_check(GameState.armor_plates == Armor.STARMETAL_PLATES, "both in place")
	var icon := Items.icon(Items.MAIL)
	_check(icon.resource_path == Items.STAR_MAIL_ICON_PATH, "the ITEMS page shows the new mail")
	_check(_smith_quest().get("done", false) == true, "and the QUESTS page calls it done")
	game.player.global_position = AWAY
	await _frames(3)
	var trade := _find_actor("ScrapTrade") as ShopItem
	_check(trade != null and await _wait_until(trade.is_for_sale, 10), "then Hedda buys scrap")
	if trade == null:
		return
	game.player.global_position = trade.global_position
	await _frames(3)
	_check(GameState.scrap == 5 and GameState.coins == 60, "5 scrap for 30 coins")
	message = game.get_hud().current_message()
	_check(message.contains("A DEAL"), "and says so: " + message)
	_check(is_instance_valid(trade), "again and again")
	game.player.global_position = AWAY
	await _frames(3)


# Once the mail is tempered and the hero has the Golden Edge, Hedda tempers
# the sword with starmetal too: then it hits three times as hard.
func _test_star_edge() -> void:
	var edge := _find_actor("StarmetalEdge") as ShopItem
	_check(edge != null and not edge.is_for_sale(), "without the Golden Edge she offers no blade")
	if edge == null:
		return
	GameState.give_item(Items.SWORD, 1, false)
	GameState.give_item(Items.SWORD_UPGRADE, 1, false)
	_check(await _wait_until(edge.is_for_sale, 10), "with it, she offers the Starmetal Edge")
	GameState.coins = 150
	GameState.scrap = 25
	game.player.global_position = edge.global_position
	await _frames(3)
	_check(GameState.has_flag(Items.SWORD_TEMPERED_FLAG), "the hero has the sword tempered")
	_check(GameState.coins == 0 and GameState.scrap == 5, "for 150 coins and 20 scrap")
	var message := game.get_hud().current_message()
	_check(message.contains("STARMETAL EDGE"), "a message names the new blade: " + message)
	var icon := Items.icon(Items.SWORD_UPGRADE)
	_check(icon.resource_path == Items.STAR_EDGE_ICON_PATH, "the new blade has its own picture")
	await _frames(1)
	var bar := game.get_hud().get_node(^"Bar") as HudBar
	var slot := bar.shown_icon(Items.SWORD_UPGRADE)
	_check(slot != null and slot.resource_path == Items.STAR_EDGE_ICON_PATH, "the HUD shows it")
	game.toggle_pause()
	await _frames(1)
	var page := game.get_pause_menu().open_items()
	page.pick_item(Items.SWORD_UPGRADE)
	_check(page.shown_text().begins_with("STARMETAL EDGE"), "and so does the ITEMS page")
	page.close()
	game.toggle_pause()
	game.player.global_position = AWAY
	await _frames(20)
	var foe := (load(WALKER_PATH) as PackedScene).instantiate() as Enemy
	foe.max_health = 10
	foe.heart_drop_chance = 0.0
	foe.coin_drop_chance = 0.0
	foe.position = game.player.position + Vector2(18, 0)
	game.room.add_actor(foe)
	foe.set_physics_process(false)
	game.player.facing = Vector2.RIGHT
	await _frames(1)
	game.player.start_attack()
	await _frames(20)
	_check(foe.health == 7, "one swing takes three hearts (%d of 10 left)" % foe.health)
	foe.queue_free()


# The plates take blows before the hearts, mend by themselves, and are all in
# place again when a saved game is loaded.
func _test_plates() -> void:
	var health := GameState.health
	game.player.take_damage(1, game.player.global_position + Vector2(20, 0))
	_check(GameState.health == health, "a plate takes the blow, not a heart")
	_check(GameState.armor_plates == 1, "and is knocked away")
	await _frames(int(game.player.invincible_time * 60.0) + 10)
	game.player.take_damage(2, game.player.global_position + Vector2(20, 0))
	_check(GameState.armor_plates == 0, "the last plate takes part of a bigger blow")
	_check(GameState.health == health - 1, "and a heart the rest")
	Armor.mend(Armor.MEND_TIME + 0.1, game.player)
	_check(GameState.armor_plates == 1, "after a while without blows a plate mends")
	Armor.mend(Armor.MEND_TIME + 0.1, game.player)
	Armor.mend(Armor.MEND_TIME + 0.1, game.player)
	_check(GameState.armor_plates == 2, "one at a time, never more than the mail has")
	game.player.take_damage(1, game.player.global_position + Vector2(20, 0))
	await _frames(int(game.player.invincible_time * 60.0) + 10)
	GameState.save_game()
	GameState.scrap = 0
	GameState.load_game()
	_check(GameState.scrap == 5, "the scrap is saved")
	_check(GameState.armor_plates == 2, "and every plate is back in place in a loaded game")


func _smith_quest() -> Dictionary:
	for quest: Dictionary in Journal.load_data().get("quests", []):
		if str(quest.get("id", "")) == "smith":
			return Journal.entry_for(quest)
	return {}
