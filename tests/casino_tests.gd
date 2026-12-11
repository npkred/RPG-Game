class_name CasinoTests
extends HomeTests
## Game checks of the Lucky Star casino on Market Row
## (src/world/interiors/house_07_casino_top.tscn): its door, the slot
## machines (src/ui/cards/slot_game.gd), blackjack
## (src/ui/cards/blackjack_game.gd) and High or Low for high stakes
## (src/ui/cards/card_game.gd). tests/level_tests.gd extends this script;
## this one extends tests/home_tests.gd.


## The casino's door leads in and out; the slot machines, the blackjack
## table and the purple High or Low table take the right stakes and pay.
func test_casino() -> void:
	await _start_game(VILLAGE, &"Casino")
	_hold(&"move_up", true)
	var inside := await _wait_until(_in_room.bind(CASINO), 200)
	_hold(&"move_up", false)
	_check(inside, "the casino's door on Market Row leads inside")
	if not inside:
		await _stop_game()
		return
	await _frames(4)
	for actor: String in ["ViolaHost", "SilasCroupier", "Slot1", "GoldSlot1"]:
		_check(_find_actor(actor) != null, "%s is in the casino" % actor)
	await _check_slots()
	await _check_blackjack()
	await _check_high_stakes()
	_hold(&"move_down", true)
	var out := await _wait_until(_in_room.bind(VILLAGE), 200)
	_hold(&"move_down", false)
	_check(out, "the casino's door leads back out to Market Row")
	if out:
		var by_door := game.room.get_entry_position(&"Casino")
		_check(game.player.position.distance_to(by_door) < 24.0, "the hero comes out by the casino")
	await _stop_game()


func _in_room(path: String) -> bool:
	return game.room.scene_file_path == path and not game.is_busy()


# Opens the game of a machine or table; null if it did not open.
func _open(actor: String) -> TableGame:
	var dealer := _find_actor(actor) as CardDealer
	if dealer == null:
		return null
	dealer.start_talking()
	await _frames(3)
	return dealer.get_game()


# Leaves a game; true once it is closed and the world goes on.
func _leave(table: TableGame) -> bool:
	table.stop()
	return await _wait_until(func() -> bool: return not get_tree().paused, 60)


func _check_slots() -> void:
	_check(SlotGame.payout([5, 5, 5]) == 150, "three crystals are the jackpot")
	_check(SlotGame.payout([0, 1, 0]) == 2, "two cherries pay twice the bet")
	_check(SlotGame.payout([0, 1, 2]) == 0, "three different symbols pay nothing")
	GameState.coins = 3
	var opened := await _open("Slot1")
	var slots := opened as SlotGame
	_check(slots != null and get_tree().paused, "the slot machine opens and the world waits")
	if slots == null:
		return
	_check(not slots.spin() and slots.state == SlotGame.State.IDLE, "no pull without 5 coins")
	GameState.coins = 100
	slots.stacked = [5, 5, 5]
	_check(slots.spin() and GameState.coins == 95, "a pull costs 5 coins")
	slots.stop_all()
	_check(slots.last_win == 750 and GameState.coins == 845, "three crystals pay 150 times the bet")
	# Stopping the reels by hand, one press each.
	slots.stacked = [1, 1, 2]
	slots.spin()
	await _frames(20)
	for _i: int in 3:
		slots.press()
		await _frames(2)
	await _wait_until(func() -> bool: return slots.state == SlotGame.State.IDLE, 120)
	var wanted: Array[int] = [1, 1, 2]
	var lost := slots.line() == wanted and slots.last_win == 0 and GameState.coins == 840
	_check(lost, "the reels stop one by one on a press, and two bells pay nothing")
	_check(await _leave(slots), "Esc leaves the slot machine")
	GameState.coins = 100
	opened = await _open("GoldSlot1")
	var gold := opened as SlotGame
	if gold == null:
		_check(false, "the gold slot machine opens")
		return
	gold.stacked = [0, 0, 0]
	gold.spin()
	gold.stop_all()
	_check(gold.bet() == 25 and GameState.coins == 200, "the gold machine plays for 25 a pull")
	await _leave(gold)


# Cards are numbered suit * 13 + rank (rank 0 the ace, 9 the ten, 12 the king).
func _check_blackjack() -> void:
	_check(BlackjackGame.value([0, 0, 8]) == 21, "two aces and a nine make 21")
	_check(BlackjackGame.is_blackjack([0, 12]), "an ace and a king are blackjack")
	GameState.coins = 100
	var opened := await _open("BlackjackTable")
	var table := opened as BlackjackGame
	_check(table != null and get_tree().paused, "the blackjack table opens and the world waits")
	if table == null:
		return
	# Hero: ace and king. Dealer: 6 and 10.
	table.stacked = [0, 5, 12, 22]
	table.deal()
	table.settle()
	_check(GameState.coins == 115, "blackjack pays two and a half times the bet")
	# Hero: 10 and 8, then a 5: bust.
	table.stacked = [9, 5, 7, 22, 4]
	table.deal()
	table.settle()
	_check(table.state == BlackjackGame.State.PLAY, "after the deal the hero plays")
	table.hit()
	table.settle()
	_check(GameState.coins == 105, "over 21 is bust and the bet is lost")
	# Hero: 10 and 9 stands; dealer 6 and 10 takes a 10 and busts.
	table.stacked = [9, 5, 8, 22, 35]
	table.deal()
	table.settle()
	table.stand()
	table.settle()
	var busts := table.dealer_cards.size() == 3 and GameState.coins == 115
	_check(busts, "the dealer takes cards below 17 and busting pays the hero twice the bet")
	# Both 17: the bet comes back.
	table.stacked = [9, 22, 6, 19]
	table.deal()
	table.settle()
	table.stand()
	table.settle()
	_check(GameState.coins == 115, "a push gives the bet back")
	# Hero: 5 and 6 doubles and draws a 10; dealer stands on 17.
	table.stacked = [4, 22, 5, 19, 35]
	table.deal()
	table.settle()
	table.double()
	table.settle()
	var doubled := table.staked == 20 and table.hero_cards.size() == 3 and GameState.coins == 135
	_check(doubled, "a double pays the bet again, takes one card and wins twice as much")
	_check(await _leave(table), "Esc leaves the blackjack table")


func _check_high_stakes() -> void:
	GameState.coins = 100
	var opened := await _open("HighLowTable")
	var cards := opened as CardGame
	_check(cards != null, "the purple table plays High or Low")
	if cards == null:
		return
	cards.stacked = [4, 8]
	cards.deal()
	cards.guess(true)
	cards.take()
	_check(cards.stake() == 25 and GameState.coins == 115, "the casino plays High or Low for 25")
	await _leave(cards)
