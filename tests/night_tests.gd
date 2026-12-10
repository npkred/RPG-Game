class_name NightTests
extends DogTests
## Game checks of the time of day: the outdoor rooms growing dark at dusk and
## light at dawn, the sun or moon on the HUD, and Vesper the stargazer, who
## comes to the village only at night and asks for three fallen star shards
## that glow only in the dark, then makes the Moon Pendant; the cottage
## bed, which sleeps until night or until morning; and the alien prowler,
## which hunts only at night.
## tests/combat_tests.gd extends this script; this one extends
## tests/dog_tests.gd.


# Day and night (src/core/day_night.gd, src/effects/night.gd): the time of day
# follows the time played. Outdoor rooms grow dark at dusk, with light round
# the hero and by the house doors, fireflies come out, the birds roost and the
# night tune plays; morning makes it light again. Caves have no night.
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
	_check(night.crickets_heard(), "crickets chirp at night")
	_check(Sound.current_music() == Night.NIGHT_MUSIC, "a soft night tune takes over at night")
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
	_check(Sound.current_music() == Night.NIGHT_MUSIC, "the night tune plays on in the next room")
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
	_check(not night.crickets_heard(), "and the crickets are quiet")
	_check(Sound.current_music() == game.room.music, "and the village's own music is back")
	DayNight.wait_until_hour(23.0)
	game.load_room(CAVE, &"Top")
	await _frames(10)
	_check(game.room.get_node_or_null(^"Night") == null, "caves have no night")
	_check(Sound.current_music() == game.room.music, "and keep their own music")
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


# The bed in the Cozy Cottage (src/entities/objects/bed.gd): the sword button
# next to it puts the hero to sleep while the world waits. By day they wake
# after dark, at night in the morning, each time with every heart full. The
# hours slept are not time played, and the clock is saved.
func test_sleeping() -> void:
	DayNight.enabled = true
	await _start_game(COTTAGE, &"Door")
	var bed := _find_actor("Bed") as Bed
	_check(bed != null, "the cottage has a bed")
	if bed == null:
		DayNight.enabled = false
		await _stop_game()
		return
	game.player.global_position = bed.global_position + Vector2(20, 10)
	await _frames(10)
	_check(Villager.next_to(game.player) == bed, "the hero can use the bed next to it")
	GameState.health = 1
	var played := GameState.play_time
	bed.start_talking()
	await _frames(2)
	_check(bed.is_sleeping() and get_tree().paused, "the hero sleeps while the world waits")
	var woke := await _wait_until(func() -> bool: return not bed.is_sleeping(), 400)
	_check(woke and not get_tree().paused, "and wakes up again")
	_check(DayNight.is_night(), "sleeping by day wakes the hero after dark")
	_check(GameState.health == GameState.max_health, "with every heart full")
	# Only the few seconds of the dark screen count as time played.
	_check(GameState.play_time - played < 10.0, "the hours slept are not time played")
	_check(game.get_hud().current_message().contains("NIGHTFALL"), "a message says it is night")
	await get_tree().create_timer(1.1).timeout
	bed.start_talking()
	await _wait_until(func() -> bool: return not bed.is_sleeping(), 400)
	_check(DayNight.part_of_day() == "MORNING", "sleeping at night wakes the hero in the morning")
	var hour := DayNight.hour()
	GameState.save_game()
	GameState.time_slept = 0.0
	GameState.load_game()
	_check(absf(DayNight.hour() - hour) < 0.1, "the time of day is saved")
	DayNight.enabled = false
	await _stop_game()


# The alien prowler (src/entities/enemies/alien_prowler.gd) hunts only at
# night: by day the fields have none. At night its eyes glow over the dark;
# it stalks the hero, crouches with its eyes red, pounces at the hero, rests
# after the pounce, and three blows beat it. In the morning it is gone.
func test_alien_prowler() -> void:
	DayNight.enabled = true
	await _start_game(FIELDS, &"West")
	await _frames(2)
	_check(_prowlers().is_empty(), "by day no prowler hunts in the fields")
	DayNight.wait_until_hour(23.0)
	game.load_room(FIELDS, &"West")
	await _frames(4)
	_check(_prowlers().size() == 2, "at night two do (%d)" % _prowlers().size())
	var prowler := _find_actor("AlienProwler") as AlienProwler
	if prowler == null or not prowler.is_alive():
		DayNight.enabled = false
		await _stop_game()
		return
	_remove_enemies(prowler)
	_lots_of_hearts()
	var eyes := prowler.get_node_or_null(^"Eyes") as Node2D
	_check(
		eyes != null and eyes.z_index == Darkness.GLOW_Z and not eyes.z_as_relative,
		"its eyes glow over the dark"
	)
	game.player.global_position = prowler.global_position + Vector2(120, 0)
	var crouched := await _wait_until(
		func() -> bool: return prowler.state == AlienProwler.State.CROUCH, 300
	)
	_check(crouched and prowler.eyes_red(), "it stalks the hero, then crouches, its eyes red")
	# A pounce can end at once against a tree, so look for the end of the crouch.
	var pounced := await _wait_until(
		func() -> bool: return prowler.state != AlienProwler.State.CROUCH, 60
	)
	var toward := prowler.global_position.direction_to(game.player.global_position)
	_check(pounced and prowler.pounce_direction.dot(toward) > 0.7, "then pounces at the hero")
	var rested := await _wait_until(
		func() -> bool: return prowler.state == AlienProwler.State.REST, 60
	)
	_check(rested and not prowler.eyes_red(), "and rests after the pounce")
	_check(prowler.max_health == 3, "it takes three blows")
	prowler.take_hit(3, game.player.global_position, &"sword")
	await _frames(2)
	_check(GameState.defeated.get(&"alien_prowler", 0) == 1, "and the creature book counts it")
	DayNight.wait_until_hour(9.0)
	game.load_room(FIELDS, &"West")
	await _frames(4)
	_check(_prowlers().is_empty(), "in the morning the prowlers are gone")
	DayNight.enabled = false
	await _stop_game()


func _prowlers() -> Array[AlienProwler]:
	var found: Array[AlienProwler] = []
	for enemy: Enemy in game.room.enemies():
		if enemy is AlienProwler:
			found.append(enemy as AlienProwler)
	return found
