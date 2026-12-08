class_name TrophyTests
extends SmithyTests
## Game checks of the trophy cabinet in the hero's cottage
## (src/entities/objects/trophy_shelf.gd): empty in a new game, a trophy for
## each boss beaten and one for the Champion's Crest, each new one named
## once, and all of it kept in a saved game.
## tests/dog_tests.gd extends this script; this one extends
## tests/smithy_tests.gd.

# Where the hero stands to look at the cabinet, just in front of it.
const BY_CABINET := Vector2(256, 124)
# Somewhere away from it, to walk off.
const AWAY_FROM_CABINET := Vector2(256, 200)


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


# Walks off the cabinet and up to it again; returns what it says.
func _look_at_cabinet() -> String:
	game.get_hud().hide_message()
	game.player.global_position = AWAY_FROM_CABINET
	await _frames(3)
	game.player.global_position = BY_CABINET
	await _frames(3)
	return game.get_hud().current_message()
