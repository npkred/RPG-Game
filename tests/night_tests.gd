class_name NightTests
extends StoryTests
## Game checks of the time of day: the outdoor rooms growing dark at dusk and
## light at dawn, the sun or moon on the HUD, and Vesper the stargazer, who
## comes to the village only at night and asks for three fallen star shards
## that glow only in the dark, then makes the Moon Pendant.
## tests/level_tests.gd extends this script; this one extends
## tests/story_tests.gd.


# Day and night (src/core/day_night.gd, src/effects/night.gd): the time of day
# follows the time played. Outdoor rooms grow dark at dusk, with light round
# the hero and by the house doors, fireflies come out and the birds roost;
# morning makes it light again. Caves have no night.
func test_day_and_night() -> void:
	DayNight.enabled = true
	await _start_game(VILLAGE, &"Start")
	_check(absf(DayNight.hour() - DayNight.START_HOUR) < 0.1, "an adventure starts at 8 o'clock")
	_check(DayNight.part_of_day() == "MORNING", "in the morning")
	var night := game.room.get_node_or_null(^"Night") as Night
	_check(night != null, "the village has dusk, night and dawn")
	if night == null:
		DayNight.enabled = false
		await _stop_game()
		return
	await _frames(10)
	_check(night.strength == 0.0, "but by day it is light")
	DayNight.wait_until_hour(19.5)
	await _frames(10)
	_check(
		(
			DayNight.part_of_day() == "DUSK"
			and night.strength > 0.0
			and night.strength < Night.DEEPEST
		),
		"it grows dark at dusk"
	)
	DayNight.wait_until_hour(23.0)
	await _frames(10)
	_check(
		DayNight.is_night() and is_equal_approx(night.strength, Night.DEEPEST),
		"and it is dark at night"
	)
	var flies := night.fireflies()
	_check(
		flies != null and flies.visible and flies.speck_count() > 0, "fireflies come out at night"
	)
	var houses := get_tree().get_nodes_in_group(&"lights").filter(
		func(n: Node) -> bool: return n is House
	)
	var spots := night.light_spots()
	_check(
		houses.size() > 0 and spots.size() >= houses.size() + 1,
		"light shines round the hero and by every house door"
	)
	_check(
		not spots.is_empty() and spots[0].z > Darkness.HERO_RADIUS * 1.5,
		"the hero sees further than in a dark cave"
	)
	game.load_room(VILLAGE, &"Start")
	await _frames(4)
	var birds := game.room.get_node_or_null(^"Birds") as Birds
	_check(
		birds != null and birds.bird_count() > 0 and birds.on_ground() == 0,
		"the birds roost at night"
	)
	DayNight.wait_until_hour(5.0)
	night = game.room.get_node(^"Night") as Night
	await _frames(10)
	_check(
		(
			DayNight.part_of_day() == "DAWN"
			and night.strength > 0.0
			and night.strength < Night.DEEPEST
		),
		"it grows light at dawn"
	)
	DayNight.wait_until_hour(9.0)
	await _frames(10)
	_check(night.strength == 0.0, "and the morning is light again")
	game.load_room(CAVE, &"Top")
	await _frames(10)
	_check(game.room.get_node_or_null(^"Night") == null, "caves have no night")
	DayNight.enabled = false
	await _stop_game()


# Vesper the stargazer (data/dialogue/vesper.json) is in the village only at
# night and asks for the three star shards (src/entities/pickups/star_shard.gd),
# which show and can be picked up only at night. The third brings the Moon
# Pendant: one more for every blow of the sword, but only at night and only
# out under the sky. The HUD's clock shows a sun by day and a moon at night.
func test_stargazer() -> void:
	DayNight.enabled = true
	await _start_game(VILLAGE, &"Start")
	var vesper := _find_actor("VesperStargazer") as Villager
	var clock := game.get_hud().get_node_or_null(^"Counters/DayClock") as DayClock
	_check(clock != null and clock.visible and clock.shown() == "sun", "the HUD shows a sun by day")
	_check(vesper != null and not vesper.is_here(), "by day Vesper the stargazer is away")
	DayNight.wait_until_hour(23.0)
	await _frames(10)
	_check(clock != null and clock.shown() == "moon", "and the moon at night")
	_check(vesper != null and vesper.is_here(), "Vesper comes out at night")
	if vesper == null:
		DayNight.enabled = false
		await _stop_game()
		return
	vesper.start_talking()
	await _close_dialogue()
	_check(GameState.has_flag(&"stargazer_asked"), "Vesper asks for the fallen stars")
	var rooms := {FIELDS: &"West", WOODS: &"South", BEACH: &"North"}
	for path: String in rooms:
		game.load_room(path, rooms[path])
		await _frames(4)
		var shard := _find_actor("StarShard") as StarShard
		_check(shard != null and shard.visible, "a star shard glows at night in " + path)
		if shard == null:
			continue
		game.player.global_position = shard.global_position
		await _frames(10)
		_check(not is_instance_valid(shard), "the hero picks it up")
	_check(StarShard.found() == 3, "all three shards are found (%d)" % StarShard.found())
	_check(GameState.has_flag(StarShard.ALL_FOUND), "which is remembered")
	DayNight.wait_until_hour(12.0)
	game.load_room(VILLAGE, &"Start")
	await _frames(10)
	vesper = _find_actor("VesperStargazer") as Villager
	_check(vesper != null and not vesper.is_here(), "Vesper is away again by day")
	DayNight.wait_until_hour(23.0)
	await _frames(10)
	if vesper != null and vesper.is_here():
		vesper.start_talking()
		await _close_dialogue()
	_check(GameState.has_item(Items.MOON_PENDANT), "Vesper makes the Moon Pendant")
	_check(DayNight.moon_bonus(game.player) == 1, "it strikes harder at night outdoors")
	DayNight.wait_until_hour(12.0)
	_check(DayNight.moon_bonus(game.player) == 0, "but not by day")
	DayNight.wait_until_hour(23.0)
	game.load_room(CAVE, &"Top")
	await _frames(4)
	_check(DayNight.moon_bonus(game.player) == 0, "nor under a roof of rock")
	DayNight.enabled = false
	await _stop_game()
