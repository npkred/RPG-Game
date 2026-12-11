class_name LevelTests
extends CasinoTests
## Game checks of the hero's level and stats (src/autoload/hero_stats.gd):
## XP from beaten creatures, levels and points, the CHARACTER page of the
## pause menu, stamina for dashes, critical hits, blocked blows, and saving;
## of the pixel text every page uses (src/ui/pixel_text.gd); of the save
## slots, the OPTIONS and ITEMS pages, damage numbers, Hero Mode, the title
## cards and last moments of boss fights, and the bounty board.
## tests/side_area_tests.gd extends this script; this one extends
## tests/casino_tests.gd.

## The width of a line in the message box, in HUD pixels.
const MESSAGE_WIDTH := 276.0
## Every boss, for the check of their title cards.
const BOSS_SCENES: Array[String] = [
	"res://src/entities/bosses/horned_brute.tscn",
	"res://src/entities/bosses/burrower_queen.tscn",
	"res://src/entities/bosses/great_hopper.tscn",
	"res://src/entities/bosses/crypt_warden.tscn",
	"res://src/entities/bosses/overmind.tscn",
]


func test_levels_and_character_screen() -> void:
	await _start_game(VILLAGE, &"Start")
	var start := HeroStats.level == 1 and HeroStats.xp == 0 and HeroStats.points == 0
	_check(start, "a new game starts at level 1 with no XP or points")
	_check(is_equal_approx(HeroStats.stamina, HeroStats.BASE_STAMINA), "the stamina bar is full")
	# A beaten walker gives XP.
	var foe := (load(WALKER_PATH) as PackedScene).instantiate() as Enemy
	foe.heart_drop_chance = 0.0
	foe.coin_drop_chance = 0.0
	foe.position = game.player.position + Vector2(120, 0)
	game.room.add_actor(foe)
	await _frames(2)
	var reward := foe.experience()
	foe.take_hit(9, game.player.global_position, &"sword")
	_check(reward == 10 and HeroStats.xp == 10, "a beaten walker gives 10 XP (%d)" % HeroStats.xp)
	# Enough XP: level 2, a point to spend, full hearts and a message.
	GameState.damage(1)
	HeroStats.add_xp(HeroStats.xp_to_next_level() - HeroStats.xp)
	_check(HeroStats.level == 2 and HeroStats.points == 1, "enough XP gives level 2 and a point")
	_check(GameState.health == GameState.max_health, "a new level fills every heart")
	var burst: Node = null
	for child: Node in game.player.get_children():
		if child is LevelUpBurst:
			burst = child
	_check(burst != null, "a burst of light rises round the hero")
	await _frames(1)
	_check(game.get_hud().current_message().contains("LEVEL 2"), "a message tells of the level")
	var bars := game.get_hud().get_node(^"Stats") as HudStats
	_check(bars.level_text() == "LV2+", "the HUD shows LV2+ (%s)" % bars.level_text())
	await _check_character_page()
	await _check_stamina(bars)
	_check(not is_instance_valid(burst), "the burst of light is gone a moment later")
	_check_attack_and_defense()
	_check_level_save()


# Letters are spaced by their real widths, big letters are twice as big,
# and a character the font does not have is shown as "?".
func test_pixel_text() -> void:
	var words := PixelText.new()
	add_child(words)
	words.text = "IIII"
	var narrow := words.get_text_size()
	words.text = "MMMM"
	var wide := words.get_text_size()
	_check(narrow.x < wide.x, "an I is narrower than an M (%d, %d)" % [narrow.x, wide.x])
	_check(narrow == Vector2(15, PixelText.LINE_HEIGHT), "four Is: 3 pixels each and gaps")
	words.text = "A B"
	_check(words.get_text_size().x == 12.0, "a space is 3 pixels wide")
	words.text = "AB\nCD"
	var small := words.get_text_size()
	words.big = true
	_check(words.get_text_size() == small * 2.0, "big letters are twice as wide and tall")
	words.big = false
	words.text = "?"
	var question := words.get_text_size()
	words.text = "\u00e9"
	_check(words.get_text_size() == question, "a letter the font lacks shows as ?")
	words.text = "ab"
	var lower := words.get_text_size()
	words.text = "AB"
	_check(lower == words.get_text_size(), "small letters are shown as capitals")
	words.queue_free()
	await _start_game(VILLAGE, &"Start")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	var title := game.get_pause_menu().get_node(^"Title") as PixelText
	_check(title.big, "the pause menu's title uses the big letters")
	_press_key(KEY_ESCAPE)
	await _frames(1)


# The HERO page of the HERO screen: CHARACTER, second in the pause menu,
# opens it. It shows the hero, the level and the points, with the focus on a
# stat a point can go to; Enter on HEALTH spends the point on one more heart;
# with no point left nothing changes; the tip tells what a stat does and what
# one more rank gives; E and Q change the page; Esc goes back.
func _check_character_page() -> void:
	_press_key(KEY_ESCAPE)
	await _frames(1)
	var pause_menu := game.get_pause_menu()
	if pause_menu == null:
		_check(false, "the pause menu opens")
		return
	_check(pause_menu.get_choices().ids()[1] == &"character", "CHARACTER is second in the menu")
	var about := pause_menu.get_node(^"About") as PixelText
	_check(about.text.contains("ADVENTURE"), "the line at the bottom tells what RESUME does")
	_press_key(KEY_DOWN)
	_check(about.text.contains("LEVEL AND STATS"), "and follows the line chosen: " + about.text)
	_press_key(KEY_ENTER)
	await _frames(1)
	var screen := pause_menu.open_character()
	_check(screen.get_tab() == HeroScreen.Tab.HERO, "CHARACTER opens the HERO page")
	var text := screen.shown_text()
	var shows := text.contains("LEVEL 2") and text.contains("POINTS TO SPEND: 1")
	_check(shows, "the HERO page shows the level and the points")
	var page := screen.get_page() as HeroPage
	var hero := page.get_node(^"Hero") as AnimatedSprite2D
	_check(hero.is_playing() and hero.animation == &"idle_down", "the page shows the hero")
	var start := page.spot_id(page.focused)
	_check(start == HeroStats.HEALTH, "the focus starts where a point can go: %s" % start)
	_check(screen.tip_text() == "", "the screen opens without a tip")
	screen.hover(page.spot_rect(page.focused).get_center())
	_check(screen.tip_text().contains("SPEND A POINT"), "pointing at a stat shows its tip")
	screen.hover(Vector2(114, 100))
	_check(screen.tip_text() == "", "the tip goes away when the mouse leaves the stat")
	var hearts := GameState.max_health
	_press_key(KEY_ENTER)
	var raised := HeroStats.rank(HeroStats.HEALTH) == 1 and HeroStats.points == 0
	_check(raised and GameState.max_health == hearts + 1, "Enter on HEALTH gives one more heart")
	_check(screen.shown_text().contains("HEALTH: 1/5"), "the page shows the new rank")
	_check(page.is_cheering(), "the hero swings the sword for a spent point")
	_press_key(KEY_DOWN)
	_check(page.spot_id(page.focused) == HeroStats.STAMINA, "down moves to STAMINA")
	_press_key(KEY_ENTER)
	_check(HeroStats.rank(HeroStats.STAMINA) == 0, "with no point left nothing is raised")
	var tip := screen.tip_text()
	_check(tip.contains("MORE DASHES"), "the tip tells what STAMINA does")
	_check(tip.contains("NOW: 100. NEXT RANK: 125."), "and what one more rank gives: " + tip)
	_press_key(KEY_E)
	_check(screen.get_tab() == HeroScreen.Tab.ITEMS, "E shows the next page")
	_press_key(KEY_Q)
	_check(screen.get_tab() == HeroScreen.Tab.HERO, "Q the one before")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(screen), "Esc closes the HERO screen")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not get_tree().paused, "Esc again goes back to the game")


# A dash uses stamina; with too little the hero cannot dash and the bar
# flashes; it fills up again by itself.
func _check_stamina(bars: HudStats) -> void:
	await _frames(30)
	HeroStats.stamina = HeroStats.max_stamina()
	_hold(&"dash", true)
	await _frames(2)
	_hold(&"dash", false)
	var used := HeroStats.max_stamina() - HeroStats.stamina
	_check(
		game.player.is_dashing() and is_equal_approx(used, HeroStats.DASH_COST),
		"a dash uses stamina"
	)
	await _frames(40)
	HeroStats.stamina = 10.0
	_hold(&"dash", true)
	await _frames(2)
	_hold(&"dash", false)
	_check(not game.player.is_dashing(), "with too little stamina the hero cannot dash")
	_check(bars.is_flashing(), "the stamina bar flashes")
	await _frames(90)
	_check(HeroStats.stamina > 50.0, "stamina fills up again (%d)" % HeroStats.stamina)


# ATTACK rank 5: every blow is a critical hit (one more damage); rank 0:
# none is. DEFENSE rank 5 blocks about half the blows.
func _check_attack_and_defense() -> void:
	HeroStats.ranks[HeroStats.ATTACK] = HeroStats.MAX_RANK
	var all_critical := true
	for i: int in 20:
		all_critical = all_critical and HeroStats.strike(1, null) == 2
	HeroStats.ranks[HeroStats.ATTACK] = 0
	var none := true
	for i: int in 20:
		none = none and HeroStats.strike(1, null) == 1
	_check(all_critical and none, "ATTACK 5 makes every blow critical, ATTACK 0 none")
	HeroStats.ranks[HeroStats.DEFENSE] = HeroStats.MAX_RANK
	seed(5)
	var blocked := 0
	for i: int in 60:
		if HeroStats.blocks(game.player):
			blocked += 1
	HeroStats.ranks[HeroStats.DEFENSE] = 0
	_check(
		blocked > 15 and blocked < 45, "DEFENSE 5 blocks about half the blows (%d of 60)" % blocked
	)
	_check(not HeroStats.blocks(game.player), "DEFENSE 0 blocks nothing")


# The level, the XP, the points and the ranks are saved with the game.
func _check_level_save() -> void:
	HeroStats.level = 4
	HeroStats.xp = 7
	HeroStats.points = 2
	HeroStats.ranks[HeroStats.ATTACK] = 3
	GameState.save_game()
	# Forget them without a signal (a signal would save the game again).
	HeroStats.level = 1
	HeroStats.xp = 0
	HeroStats.points = 0
	HeroStats.ranks[HeroStats.ATTACK] = 0
	_check(GameState.load_game(), "the game loads")
	var back := HeroStats.level == 4 and HeroStats.xp == 7 and HeroStats.points == 2
	_check(back and HeroStats.rank(HeroStats.ATTACK) == 3, "the level and stats are saved")
	_check(HeroStats.rank(HeroStats.HEALTH) == 1, "the HEALTH rank is saved")
	GameState.new_game()
	_check(HeroStats.level == 1 and HeroStats.rank(HeroStats.ATTACK) == 0, "a new game resets them")


# CONTINUE on the title screen: GameState.load_game(), then a Game that keeps
# what was loaded (src/main/main.gd does the same).
func test_continue_a_saved_game() -> void:
	await _start_game(VILLAGE, &"Start")
	GameState.give_item(Items.SWORD, 1, false)
	GameState.add_coins(42)
	HeroStats.add_xp(HeroStats.xp_to_next_level())
	RoomManager.go_to(FIELDS, &"West")
	await _wait_until(func() -> bool: return game.room.scene_file_path == FIELDS, 120)
	await _stop_game()
	# As if the game was closed and opened again: everything forgotten.
	GameState.new_game()
	RoomManager.new_game()
	_check(GameState.load_game(), "the saved game loads")
	await _continue_game()
	var place := game.room.get_entry_position(&"West")
	_check(game.room.scene_file_path == FIELDS, "CONTINUE goes back to the room saved last")
	_check(game.player.position.distance_to(place) < 1.0, "the hero is at its way in")
	var kept := GameState.coins == 42 and HeroStats.level == 2
	_check(kept and GameState.has_item(Items.SWORD), "coins, level and items are kept")
	_check(GameState.health == GameState.max_health, "every heart is full")
	# A foe right at the way in cannot strike before the hero can move.
	_check(game.player.is_invincible(), "the hero cannot be hurt just after arriving")
	game.player.take_damage(1, game.player.global_position + Vector2(8, 0))
	_check(GameState.health == GameState.max_health, "a blow just after arriving does nothing")
	await _wait_until(func() -> bool: return not game.player.is_invincible(), 90)
	_check(not game.player.is_invincible(), "a moment later the hero can be hurt again")
	await _stop_game()
	await _check_odd_saves()


# A save naming a way in the room no longer has, and an old save with only a
# few values, still continue.
func _check_odd_saves() -> void:
	var file := ConfigFile.new()
	file.set_value("game", "room", FIELDS)
	file.set_value("game", "entry", "NoSuchWay")
	file.set_value("hero", "max_health", 5)
	file.save(GameState.save_path)
	_check(GameState.load_game(), "an old save with only a few values loads")
	_check(GameState.max_health == 5 and GameState.coins == 0, "missing values start from zero")
	await _continue_game()
	var first := game.room.get_node(^"Entries").get_child(0) as Node2D
	var at_first := game.player.global_position.distance_to(first.global_position) < 1.0
	_check(at_first, "an unknown way in puts the hero at the room's first way in")
	await _stop_game()
	# A save without a way in at all: the first one too, not the room's corner.
	file.erase_section_key("game", "entry")
	file.save(GameState.save_path)
	_check(GameState.load_game(), "a save without a way in loads")
	await _continue_game()
	first = game.room.get_node(^"Entries").get_child(0) as Node2D
	at_first = game.player.global_position.distance_to(first.global_position) < 1.0
	_check(at_first, "a save without a way in puts the hero at the room's first way in")
	await _stop_game()
	GameState.delete_save()


func _continue_game() -> void:
	game = GAME_SCENE.instantiate() as Game
	game.start_new_game = false
	game.change_scenes = false
	add_child(game)
	await _frames(2)


# The save slots of the title screen: CONTINUE lists the slots that hold an
# adventure; NEW GAME lists all three, chooses an empty one and asks twice
# before it starts over in a used one; BACK and Esc go back. Picking a slot
# plays in it. Saves into slots 1 and 2, and deletes every slot after.
func _check_title_slots(title_path: String) -> void:
	SaveSlots.use(1)
	GameState.save_game()
	var file := ConfigFile.new()
	file.set_value("game", "room", VILLAGE)
	file.set_value("level", "level", 7)
	file.set_value("stats", "play_time", 135)
	file.set_value("world", "done", PackedStringArray([String(ShipEscape.ESCAPED_FLAG)]))
	file.save(SaveSlots.path_of(2))
	var described := SaveSlots.describe(2)
	var expected := "SLOT 2: LEVEL 7, 2:15, VILLAGE" + SaveSlots.WON_MARK
	_check(described == expected, 'a slot reads "%s"' % described)
	_check(SaveSlots.describe(3) == "SLOT 3: EMPTY", "an empty slot says so")
	var title := (load(title_path) as PackedScene).instantiate()
	add_child(title)
	await _frames(2)
	var choices := title.call(&"get_choices") as MenuList
	_check(choices.ids().front() == &"continue", "the title offers CONTINUE after a save")
	_check(choices.selected_id() == &"continue", "CONTINUE is chosen at first")
	title.call(&"choose", &"continue")
	var lines := choices.ids()
	_check(lines == [&"slot_1", &"slot_2", &"back"], "CONTINUE lists the used slots %s" % [lines])
	_check(choices.item_text(&"slot_2") == described, "a slot line describes its adventure")
	_press_key(KEY_ESCAPE)
	_check(choices.selected_id() == &"continue", "Esc goes back from the slots")
	var about := (title.get_node(^"Status") as PixelText).text
	_check(about.contains("SAVED ADVENTURE"), "the line under the title menu tells what it does")
	title.call(&"choose", &"new_game")
	lines = choices.ids()
	_check(lines.size() == SaveSlots.COUNT + 1, "NEW GAME lists every slot %s" % [lines])
	_check(choices.selected_id() == &"slot_3", "NEW GAME chooses the empty slot")
	title.call(&"choose", &"slot_2")
	var status := (title.get_node(^"Status") as PixelText).text
	var asked := status.contains("AGAIN") and title.call(&"get_intro") == null
	_check(asked, "a used slot asks to be picked again for a new game")
	title.call(&"choose", &"back")
	_check(choices.selected_id() == &"new_game", "BACK goes back to NEW GAME")
	# With a won adventure in slot 2, a slot picked for a new game asks NORMAL
	# or HERO MODE.
	title.call(&"choose", &"new_game")
	title.call(&"choose", &"slot_3")
	lines = choices.ids()
	var modes := lines == [&"normal", &"hero", &"back"]
	_check(modes, "after a win a new game offers HERO MODE %s" % [lines])
	_press_key(KEY_ESCAPE)
	_check(choices.selected_id() == &"slot_3", "Esc goes back to the slots")
	title.call(&"choose", &"slot_3")
	title.set(&"_starting", true)
	title.call(&"choose", &"hero")
	_check(HeroMode.chosen, "HERO MODE is chosen for the new game")
	HeroMode.chosen = false
	# Picking slot 2 to continue plays in it (the game itself is not started).
	title.call(&"choose", &"continue")
	title.set(&"_starting", true)
	title.call(&"choose", &"slot_2")
	_check(GameState.save_path == SaveSlots.path_of(2), "continuing slot 2 saves into slot 2")
	title.queue_free()
	await _frames(1)
	await _check_continue_by_keys(title_path)
	for slot: int in range(SaveSlots.COUNT, 0, -1):
		SaveSlots.use(slot)
		GameState.delete_save()
	_check(not SaveSlots.any_used(), "every test slot is deleted")


# CONTINUE with the keys a player presses: Enter on CONTINUE, then Enter on a
# slot. The game takes the title's place at once, without an error (the title
# once asked for its viewport after it had left the tree, which stopped the
# game in the editor), and goes on in the room saved last.
func _check_continue_by_keys(title_path: String) -> void:
	SaveSlots.use(1)
	var file := ConfigFile.new()
	file.set_value("game", "room", HARBOR)
	file.set_value("game", "entry", "Docks")
	file.save(SaveSlots.path_of(1))
	var title := (load(title_path) as PackedScene).instantiate()
	title.set(&"change_scenes", false)
	var launched: Array[Game] = []
	title.connect(&"game_launched", func(started: Game) -> void: launched.append(started))
	add_child(title)
	await _frames(2)
	_press_key(KEY_ENTER)
	var choices := title.call(&"get_choices") as MenuList
	_check(choices.ids().has(&"slot_1"), "Enter on CONTINUE lists the slots")
	choices.select(&"slot_1")
	_press_key(KEY_ENTER)
	var swapped := launched.size() == 1 and not title.is_inside_tree()
	_check(swapped, "Enter on a slot puts the saved game in the title's place")
	title.queue_free()
	if launched.is_empty():
		return
	game = launched[0]
	game.change_scenes = false
	add_child(game)
	await _frames(2)
	_check(game.room.scene_file_path == HARBOR, "the game goes on in the room saved last")
	await _stop_game()


# The OPTIONS page: right turns the music up and switches SCREEN SHAKE and
# BLOOD, Enter switches DAMAGE NUMBERS and FLASHING, right and Enter change
# the TEXT SPEED, Esc closes it. The line at the bottom tells what the chosen
# line does. The player's own settings are put back afterwards.
func _check_options_page(options: OptionsMenu) -> void:
	var choices := options.get_choices()
	_check(choices.item_text(&"music").contains("%"), "OPTIONS shows the music volume")
	var had_settings := FileAccess.file_exists(Sound.SAVE_PATH)
	var settings := PackedByteArray()
	if had_settings:
		settings = FileAccess.get_file_as_bytes(Sound.SAVE_PATH)
	var volume := Sound.music_volume
	var shaking := Settings.screen_shake
	Sound.set_music_volume(0.5)
	_check(choices.selected_id() == &"music", "MUSIC is the first line")
	var about := options.get_node(^"About") as PixelText
	_check(about.text.contains("MUSIC"), "the line at the bottom tells what MUSIC is")
	_press_key(KEY_RIGHT)
	_check(is_equal_approx(Sound.music_volume, 0.6), "right turns the music up")
	_check(choices.item_text(&"music").contains("60%"), "the page shows the new volume")
	Sound.set_music_volume(volume)
	for _i: int in 3:
		_press_key(KEY_DOWN)
	_check(choices.selected_id() == &"shake", "down reaches SCREEN SHAKE")
	_press_key(KEY_RIGHT)
	var shown := "OFF" if shaking else "ON"
	var switched := Settings.screen_shake != shaking and choices.item_text(&"shake").contains(shown)
	_check(switched, "right switches screen shake")
	Settings.set_screen_shake(shaking)
	_press_key(KEY_DOWN)
	_press_key(KEY_RIGHT)
	_check(not Settings.blood and choices.item_text(&"blood").contains("OFF"), "BLOOD: OFF")
	Settings.set_blood(true)
	_press_key(KEY_DOWN)
	_press_key(KEY_ENTER)
	var off := not Settings.damage_numbers and choices.item_text(&"numbers").contains("OFF")
	_check(off, "Enter switches DAMAGE NUMBERS off")
	Settings.set_damage_numbers(true)
	_press_key(KEY_DOWN)
	_check(about.text.contains("FLASHES"), "and what FLASHING does")
	_press_key(KEY_ENTER)
	var calm := not Settings.flashing and choices.item_text(&"flashing").contains("OFF")
	_check(calm, "Enter switches FLASHING off")
	Settings.set_flashing(true)
	_press_key(KEY_DOWN)
	_press_key(KEY_ENTER)
	_check(not Settings.shadows, "Enter switches SHADOWS off")
	Settings.set_shadows(true)
	var speed := Settings.text_speed
	Settings.set_text_speed(Settings.NORMAL_TEXT_SPEED)
	_press_key(KEY_DOWN)
	_press_key(KEY_RIGHT)
	var faster := (
		Settings.text_speed_name() == "FAST" and choices.item_text(&"text").contains("FAST")
	)
	_check(faster, "right makes the TEXT SPEED FAST")
	_check(Settings.letters_per_second(10.0) > 10.0, "and words appear faster")
	_press_key(KEY_ENTER)
	_check(Settings.text_speed_name() == "INSTANT", "Enter makes it INSTANT")
	_press_key(KEY_ENTER)
	_check(Settings.text_speed_name() == "SLOW", "and from INSTANT round to SLOW")
	Settings.set_text_speed(speed)
	_restore_file(Sound.SAVE_PATH, had_settings, settings)
	_press_key(KEY_DOWN)
	_check(choices.selected_id() == &"back", "BACK is the last line of OPTIONS")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(options), "Esc closes the OPTIONS page")


# A blow shows how much it took: a number rises from the creature, and a red
# -1 over the hero who loses a heart. With DAMAGE NUMBERS off, none shows.
func test_damage_numbers() -> void:
	await _start_game(VILLAGE, &"Start")
	_remove_enemies()
	var walker_scene := load(WALKER_PATH) as PackedScene
	var walker := walker_scene.instantiate() as Enemy
	walker.max_health = 9
	walker.position = game.player.position + Vector2(140, 0)
	game.room.add_actor(walker)
	await _frames(2)
	walker.take_hit(2, game.player.global_position, &"sword")
	_check(_float_words("2") == 1, "a blow of 2 shows a 2 over the creature")
	var health := GameState.health
	game.player.take_damage(1, walker.global_position)
	var shown := GameState.health < health and _float_words("-1") == 1
	_check(shown, "the hero who loses a heart shows a red -1")
	var faded := await _wait_until(func() -> bool: return _float_words("2") == 0, 120)
	_check(faded, "the numbers rise and fade away")
	Settings.damage_numbers = false
	walker.take_hit(3, game.player.global_position, &"sword")
	_check(_float_words("3") == 0, "with DAMAGE NUMBERS off no number shows")
	Settings.damage_numbers = true
	walker.queue_free()
	await _stop_game()


# The ITEMS page of the HERO screen lists every item the hero can keep, each
# with a picture. A found one's tip tells its name and what it does, one not
# found yet ??? and where to look, a counted one how many; the arrow keys
# move from box to box, and pointing with the mouse moves the focus too. The
# UPGRADES page shows each piece of gear step by step; the X closes.
func test_items_page() -> void:
	await _start_game(VILLAGE, &"Start")
	var listed: Array[StringName] = []
	for item: Dictionary in ItemsPage.items():
		listed.append(StringName(str(item.get("id", ""))))
	var missing: Array[StringName] = []
	var constants := (load("res://src/core/items.gd") as Script).get_script_constant_map()
	for constant_name: String in constants:
		var value: Variant = constants[constant_name]
		var keepable: bool = (
			value is StringName and value != Items.HEART_CONTAINER and value != Items.MEAL
		)
		if keepable and not constant_name.ends_with("_FLAG") and not value in listed:
			missing.append(value as StringName)
	_check(missing.is_empty(), "the ITEMS page lists every item %s" % [missing])
	var no_picture := listed.filter(func(id: StringName) -> bool: return Items.icon(id) == null)
	_check(no_picture.is_empty(), "every listed item has a picture %s" % [no_picture])
	var no_hint: Array[String] = []
	for item: Dictionary in ItemsPage.items():
		var id := StringName(str(item.get("id", "")))
		if not id in ItemsPage.COUNTED and str(item.get("where", "")) == "":
			no_hint.append(str(id))
	_check(no_hint.is_empty(), "every item says where to look for it %s" % [no_hint])
	_check_upgrade_steps(listed)
	GameState.give_item(Items.BOW, 1, false)
	GameState.potions = 2
	_check(ItemsPage.found_count().x == 1, "the page counts the one item found")
	game.toggle_pause()
	await _frames(1)
	var pause_menu := game.get_pause_menu()
	_check(pause_menu.get_choices().ids()[2] == &"items", "ITEMS is third in the pause menu")
	var screen := pause_menu.open_items()
	_check(screen.get_tab() == HeroScreen.Tab.ITEMS, "it opens the ITEMS page")
	screen.focus_id(Items.BOW)
	var shown := screen.tip_text()
	_check(
		shown.begins_with("BOW\n") and shown.contains("CRYSTALS"), "a found item says what it does"
	)
	screen.focus_id(Items.LANTERN)
	shown = screen.tip_text()
	var hint := shown.begins_with("???") and shown.contains("WHERE TO LOOK")
	_check(hint and shown.contains("TOBIN"), "one not found yet says where to look: " + shown)
	screen.focus_id(Items.POTION)
	_check(screen.tip_text().begins_with("POTIONS   2"), "potions show how many there are")
	screen.focus_id(Items.SWORD)
	_press_key(KEY_RIGHT)
	_press_key(KEY_DOWN)
	var page := screen.get_page()
	_check(page.spot_id(page.focused) == Items.FISHING_ROD, "right, then down, picks the box below")
	var box := page.spot_rect(page.find_spot(Items.KEY))
	screen.hover(box.get_center())
	_check(screen.tip_text().begins_with("KEYS"), "pointing at a box shows its tip")
	_check(screen.get_tip().get_box().intersects(box) == false, "the tip never hides its box")
	screen.click(screen.tab_rect(HeroScreen.Tab.UPGRADES).get_center())
	_check(screen.get_tab() == HeroScreen.Tab.UPGRADES, "a click on a tab shows its page")
	var cards := screen.shown_text()
	_check(cards.contains("BOW 1 OF 3"), "the BOW card counts the bow found: " + cards)
	screen.focus_id(Items.BOW_UPGRADE)
	_check(screen.tip_text().contains("WOODS"), "the next step says where to look")
	screen.click(HeroScreen.CLOSE_BOX.get_center())
	await _frames(1)
	_check(not is_instance_valid(screen), "the X closes the screen")
	game.toggle_pause()
	await _stop_game()


# Every step of the UPGRADES page names an item of the ITEMS page, and a
# later step (an id with + after it) an item that has later words.
func _check_upgrade_steps(listed: Array[StringName]) -> void:
	var wrong: Array[String] = []
	for card: Dictionary in ItemsPage.upgrades():
		for step: Variant in card.get("steps", []):
			var id := StringName(str(step).trim_suffix(UpgradesPage.LATER_MARK))
			var later := str(step).ends_with(UpgradesPage.LATER_MARK)
			if not id in listed or (later and not ItemsPage.item(id).has("later_if")):
				wrong.append(str(step))
	_check(wrong.is_empty(), "every upgrade step is an item %s" % [wrong])


# Hero Mode: foes have half as much health again, a blow costs the hero twice
# the hearts and hearts drop half as often; the slot line says (HERO).
func test_hero_mode() -> void:
	await _start_game(VILLAGE, &"Start")
	_remove_enemies()
	HeroMode.chosen = true
	HeroMode.start_game()
	_check(HeroMode.is_on() and not HeroMode.chosen, "a new game chosen as Hero Mode is one")
	var walker_scene := load(WALKER_PATH) as PackedScene
	var walker := walker_scene.instantiate() as Enemy
	walker.max_health = 2
	walker.position = game.player.position + Vector2(140, 0)
	game.room.add_actor(walker)
	await _frames(2)
	_check(walker.max_health == 3 and walker.health == 3, "in Hero Mode a foe of 2 hearts has 3")
	var health := GameState.health
	game.player.take_damage(1, walker.global_position)
	_check(GameState.health == health - 2, "in Hero Mode a blow of 1 costs 2 hearts")
	_check(is_equal_approx(Loot.heart_chance_for(0.4), 0.2), "hearts drop half as often")
	GameState.save_game()
	var line := SaveSlots.describe(1)
	_check(line.begins_with("SLOT 1 (HERO): "), "the slot line says (HERO): %s" % line)
	GameState.delete_save()
	GameState.flags.erase(HeroMode.FLAG)
	_check(is_equal_approx(Loot.heart_chance_for(0.4), 0.4), "hearts drop as usual again")
	walker.queue_free()
	await _stop_game()


# A boss fight starts with a title card (src/ui/hud/boss_intro.gd): the
# boss's name and a few words about it. It waits for a dark screen to clear,
# goes after a moment, and goes at once when the boss falls.
func test_boss_title_card() -> void:
	for path: String in BOSS_SCENES:
		var boss := (load(path) as PackedScene).instantiate() as Enemy
		var fits := boss.boss_title != "" and boss.boss_title.length() <= 40
		_check(fits, "%s has a short title: %s" % [boss.boss_name, boss.boss_title])
		boss.free()
	await _start_game(LAIR, &"West")
	_lots_of_hearts()
	var hud := game.get_hud()
	var card := hud.get_node(^"BossIntro") as BossIntro
	var shown := await _wait_until(func() -> bool: return card.shown_name() != "", 60)
	_check(shown and card.shown_name() == "HORNED BRUTE", "the brute's name comes up")
	_check(card.shown_title() == "GUARDIAN OF THE ALIEN LAIR", "with its title under it")
	await get_tree().create_timer(BossIntro.IN_TIME + BossIntro.STAY_TIME + 0.7).timeout
	_check(card.shown_name() == "", "the card goes after a moment, while the fight goes on")
	# Into the lair again on a dark screen: the card waits until it clears.
	await hud.fade(1.0, 0.05).finished
	game.load_room(LAIR, &"West")
	_lots_of_hearts()
	await _frames(10)
	_check(card.shown_name() == "", "no card while the screen is dark")
	await hud.fade(0.0, 0.05).finished
	shown = await _wait_until(func() -> bool: return card.shown_name() != "", 60)
	_check(shown, "the card comes once the screen clears")
	var brute := _find_actor("HornedBrute") as Enemy
	_check(brute != null and _health_bar(brute) == null, "a boss has no small health bar")
	if brute != null:
		brute.queue_free()
	await _frames(3)
	_check(card.shown_name() == "", "the card goes at once when the boss is gone")
	await _stop_game()


# A beaten boss does not just vanish (src/effects/boss_fall.gd): its picture
# stays a moment, shaking, flashing and bleeding, then bursts. The boss counts
# as beaten at once. A plain creature bursts at once.
func test_boss_falls_after_a_moment() -> void:
	await _start_game(LAIR, &"West")
	_lots_of_hearts()
	var brute := _find_actor("HornedBrute") as Enemy
	_check(brute != null, "the brute is in the lair")
	if brute == null:
		return
	var texture := (brute.get_node(^"Sprite") as Sprite2D).texture
	for _hit: int in brute.max_health:
		if is_instance_valid(brute):
			brute.take_hit(1, brute.position + Vector2(-10, 0), &"sword")
		await _frames(2)
	_check(GameState.has_flag(&"horned_brute"), "the brute counts as beaten at once")
	var fall := _find_actor("BossFall") as BossFall
	_check(fall != null and fall.picture().texture == texture, "its picture stays where it fell")
	if fall == null:
		return
	var flashed := false
	var moved := false
	var home := fall.picture().position
	for _i: int in 20:
		await _frames(1)
		if not is_instance_valid(fall):
			break
		flashed = flashed or fall.picture().modulate.r > 1.5
		moved = moved or fall.picture().position != home
	_check(flashed and moved, "it shakes and flashes white")
	await get_tree().create_timer(BossFall.TIME + 0.3).timeout
	_check(not is_instance_valid(fall), "then it bursts")
	var walker := (load(WALKER_PATH) as PackedScene).instantiate() as Enemy
	walker.position = game.player.position + Vector2(120, 0)
	game.room.add_actor(walker)
	await _frames(2)
	walker.take_hit(walker.health, game.player.global_position, &"sword")
	await _frames(1)
	_check(_find_actor("BossFall") == null, "a plain creature bursts at once")
	await _stop_game()


# The bounty board in the village (src/core/bounties.gd): reading it puts up
# a bounty, only creatures beaten after that count, a message says when it is
# done, and the board then pays coins and XP and puts up the next. Saved.
func test_bounty_board() -> void:
	var kinds: Array[String] = []
	for creature: Dictionary in Bestiary.creatures():
		kinds.append(str(creature.get("id", "")))
	var words := PixelText.new()
	add_child(words)
	var lines := (Bounties.ALL_PAID + "\n" + Bounties.DONE_MESSAGE).split("\n")
	lines.append_array(["BOUNTY DONE! +50 COINS, +100 XP.", "LEVEL 99! YOU HAVE A POINT TO SPEND."])
	for bounty: Dictionary in Bounties.all():
		var named: bool = str(bounty.get("creature", "")) in kinds
		_check(named, "the bounty %s names a creature of the book" % bounty.get("id", ""))
		lines.append_array(("NEXT: " + Bounties.wanted(bounty)).split("\n"))
	for line: String in lines:
		words.text = line
		_check(words.get_text_size().x <= MESSAGE_WIDTH, "the board's words fit: " + line)
	words.queue_free()
	await _start_game(VILLAGE, &"Start")
	_remove_enemies()
	var board := _find_actor("BountyBoard") as BountyBoard
	_check(board != null, "the bounty board stands in the village")
	if board == null:
		return
	var first := Bounties.current()
	var kind := StringName(str(first.get("creature", "")))
	var goal := int(first.get("count", 0))
	await _frames(2)
	_check(board.shows_news() and not Bounties.is_up(first), "a gold mark: a bounty waits")
	GameState.defeated[kind] = 5
	var hud := game.get_hud()
	game.player.global_position = board.global_position + Vector2(0, 16)
	await _frames(3)
	_check(hud.current_message().contains("A NEW BOUNTY"), "reading the board puts one up")
	_check(Bounties.is_up(first) and not board.shows_news(), "it is up, and the mark goes")
	_check(Bounties.progress(first) == 0, "creatures beaten before do not count")
	_check(_bounty_quest().contains("(0 OF %d)" % goal), "the QUESTS page shows the bounty")
	# All but one beaten; the last one is a real walker.
	GameState.defeated[kind] = 5 + goal - 1
	var walker := (load(WALKER_PATH) as PackedScene).instantiate() as Enemy
	walker.position = board.position + Vector2(-200, 120)
	game.room.add_actor(walker)
	await _frames(2)
	walker.take_hit(walker.health, walker.global_position + Vector2(-10, 0), &"sword")
	await _frames(1)
	_check(Bounties.progress(first) == goal, "creatures beaten after it went up count")
	_check(hud.current_message() == Bounties.DONE_MESSAGE, "a message says it is done")
	_check(board.shows_news(), "the gold mark is back: a reward waits")
	_check(_bounty_quest().contains("BEATEN"), "and the QUESTS page says it is done")
	var coins := GameState.coins
	var level := HeroStats.level
	var xp := HeroStats.xp
	game.player.global_position = board.global_position + Vector2(0, 120)
	await _frames(3)
	game.player.global_position = board.global_position + Vector2(0, 16)
	await _frames(3)
	var paid := GameState.coins == coins + int(first.get("coins", 0))
	_check(paid and GameState.has_flag(Bounties.paid_flag(first)), "the board pays the coins")
	_check(HeroStats.level > level or HeroStats.xp > xp, "and the XP")
	_check(hud.current_message().contains("BOUNTY DONE"), "and says so")
	var second := Bounties.current()
	_check(second != first and Bounties.is_up(second), "the next bounty goes up")
	GameState.save_game()
	GameState.bounty_marks.clear()
	GameState.load_game()
	_check(Bounties.is_up(second), "the bounties are saved with the game")
	GameState.delete_save()
	await _stop_game()


# The text of the bounty on the QUESTS page, or "" when it shows none.
func _bounty_quest() -> String:
	for entry: Dictionary in Journal.entries():
		if entry.get("id", "") == "bounty":
			return str(entry.get("text", ""))
	return ""


# How many rising words in the room read text.
func _float_words(text: String) -> int:
	var count := 0
	for node: Node in game.room.get_children():
		if node is FloatText and (node as FloatText).text == text:
			count += 1
	return count


# Talking to a villager shows their portrait beside the words: the mouth moves
# while the letters appear, then the eyes blink now and then.
func test_villagers_show_portraits() -> void:
	await _start_game(VILLAGE, &"Start")
	var elder := _find_actor("ElderWren") as Villager
	_check(elder != null, "Elder Wren stands in the village")
	if elder == null:
		return
	elder.start_talking()
	await _frames(2)
	var box := game.get_dialogue_box()
	_check(box != null and box.portrait_frame() >= 0, "the dialogue box shows the elder's portrait")
	if box == null:
		return
	var frames := {}
	while not box.is_line_complete():
		frames[box.portrait_frame()] = true
		await _frames(1)
	var talked := frames.has(DialogueBox.FRAME_TALK) and frames.has(DialogueBox.FRAME_SHUT)
	_check(talked, "the mouth opens and shuts while the words appear (%s)" % [frames.keys()])
	var blinked := false
	for i: int in 240:
		await _frames(1)
		blinked = blinked or box.portrait_frame() == DialogueBox.FRAME_BLINK
	_check(blinked, "then the eyes blink now and then")
	while is_instance_valid(game.get_dialogue_box()):
		game.get_dialogue_box().advance()
		await _frames(1)
	await get_tree().create_timer(0.2).timeout
	GameState.start_dialogue("A VOICE", PackedStringArray(["NO FACE HERE."]))
	await _frames(2)
	box = game.get_dialogue_box()
	_check(box != null and box.portrait_frame() == -1, "a speaker without a portrait shows none")
	while is_instance_valid(game.get_dialogue_box()):
		game.get_dialogue_box().advance()
		await _frames(1)
	await _stop_game()


# Showers of rain (src/core/weather.gd) over outdoor rooms (src/effects/rain.gd):
# the rain fades in and out, splashes, flashes and is heard; caves stay dry.
func test_rain_showers() -> void:
	await _start_game(VILLAGE, &"Start")
	var rain := game.room.get_node_or_null(^"Rain") as Rain
	_check(rain != null, "an outdoor room has rain ready")
	if rain == null:
		await _stop_game()
		return
	_check(rain.amount() == 0.0 and not rain.visible, "but the sky is dry at the start")
	Weather.start_rain(60.0)
	var wet := await _wait_until(func() -> bool: return rain.amount() >= 1.0, 300)
	_check(wet and rain.visible, "a shower fades in")
	_check(rain.is_sounding(), "the rain is heard")
	_check(rain.splash_count() > 0, "drops splash on the ground")
	rain.flash()
	_check(rain.flash_amount() == 1.0, "lightning flashes")
	var gone := await _wait_until(func() -> bool: return rain.flash_amount() <= 0.0, 120)
	_check(gone, "and the flash dies away")
	game.load_room(CAVE, &"Top")
	await _frames(2)
	_check(game.room.get_node_or_null(^"Rain") == null, "no rain in a cave")
	game.load_room(VILLAGE, &"Start")
	await _frames(2)
	rain = game.room.get_node(^"Rain") as Rain
	_check(rain.amount() >= 1.0, "back outside during the shower, it rains at once")
	Weather.stop_rain()
	var dry := await _wait_until(func() -> bool: return not rain.visible, 300)
	_check(dry and not rain.is_sounding(), "the shower passes")
	# Showers start and end by themselves as time goes by.
	Weather.enabled = true
	for i: int in 200:
		Weather.pass_time(Weather.CHECK_TIME.y)
		if Weather.is_raining():
			break
	_check(Weather.is_raining(), "now and then a shower starts")
	Weather.pass_time(Weather.RAIN_TIME.y)
	_check(not Weather.is_raining(), "and it ends again")
	Weather.enabled = false
	for i: int in 50:
		Weather.pass_time(Weather.CHECK_TIME.y)
	_check(not Weather.is_raining(), "none start while showers are switched off")
	await _stop_game()


# Elite creatures (Enemy.make_elite()): three times the health, four times the
# XP, a heart more damage, a gold glow, and a ring of coins when beaten. Rooms
# pick one now and then, never a boss.
func test_elite_creatures() -> void:
	await _start_game(FIELDS, &"West")
	_lots_of_hearts()
	var walker := _find_actor("AlienWalker") as Enemy
	_check(walker != null and not walker.elite, "creatures are ordinary at first")
	if walker == null:
		await _stop_game()
		return
	var health := walker.max_health
	var xp := walker.experience()
	var damage := walker.contact_damage
	walker.make_elite()
	_check(walker.elite and walker.max_health == health * Enemy.ELITE_HEALTH, "an elite is tougher")
	_check(walker.health == walker.max_health, "and starts with all of its health")
	_check(walker.experience() == xp * Enemy.ELITE_XP, "it gives four times the XP")
	_check(walker.contact_damage == damage + 1, "it hurts a heart more")
	var sprite := walker.get_node(^"Sprite") as Sprite2D
	_check(sprite.material is ShaderMaterial, "it glows gold")
	_check(walker.get_children().any(func(n: Node) -> bool: return n is EliteGlow), "and sparkles")
	var coins := _coins_in_room()
	var level_xp := HeroStats.xp
	walker.take_hit(walker.health, walker.global_position + Vector2(20, 0), &"sword")
	await _frames(3)
	_check(_coins_in_room() >= coins + Enemy.ELITE_COINS, "a beaten elite leaves a ring of coins")
	_check(HeroStats.xp != level_xp or HeroStats.level > 1, "and its XP")
	_check(GameState.elites_defeated == 1, "a beaten elite is counted (for the feats)")
	Enemy.elites_appear = true
	var picked: Enemy = null
	for _i: int in 300:
		picked = Enemy.pick_elite(game.room.enemies())
		if picked != null:
			break
	_check(picked != null and picked.elite, "now and then a room has an elite")
	var brute := (load(BOSS_SCENES[0]) as PackedScene).instantiate() as Enemy
	var bosses: Array[Enemy] = [brute]
	var boss_picked := false
	for _i: int in 100:
		boss_picked = boss_picked or Enemy.pick_elite(bosses) != null
	_check(not boss_picked and not brute.elite, "a boss is never an elite")
	brute.free()
	Enemy.elites_appear = false
	_check(Enemy.pick_elite(game.room.enemies()) == null, "none while elites are switched off")
	await _stop_game()


# Birds (src/effects/birds.gd) peck about on open ground in the village, fly
# off when the hero comes near, and leave when it rains; caves have none.
func test_birds() -> void:
	await _start_game(VILLAGE, &"Start")
	var birds := game.room.get_node_or_null(^"Birds") as Birds
	_check(birds != null, "the village has birds")
	if birds == null:
		await _stop_game()
		return
	await _wait_until(func() -> bool: return birds.bird_count() > 0, 10)
	var count := (game.room as Room).birds
	var grounded := birds.on_ground()
	_check(
		birds.bird_count() == count and grounded == count, "they peck on the ground %d" % grounded
	)
	var open := true
	for i: int in birds.bird_count():
		var spot := birds.bird_spot(i)
		open = open and not game.room.is_solid_at(spot) and not game.room.is_water_at(spot)
	_check(open, "each stands on open ground")
	game.player.global_position = birds.bird_spot(0) + Vector2(24, 0)
	await _frames(3)
	_check(birds.is_flying_off(0), "a bird flies off when the hero comes near")
	Weather.start_rain(60.0)
	var gone := await _wait_until(func() -> bool: return birds.on_ground() == 0, 300)
	_check(gone, "the birds fly off when it rains")
	Weather.stop_rain()
	game.load_room(CAVE, &"Top")
	await _frames(2)
	_check(game.room.get_node_or_null(^"Birds") == null, "no birds in a cave")
	await _stop_game()


# Feats (src/core/feats.gd): goals to earn. A new adventure has none; the Game
# earns one as soon as its goal is met and the HUD shows a banner for it; the
# FEATS page of the pause menu lists them all.
func test_feats() -> void:
	var feats := Feats.all()
	var ids: Dictionary[String, bool] = {}
	var kinds_known := true
	var fits := true
	for feat: Dictionary in feats:
		ids[str(feat.get("id", ""))] = true
		kinds_known = kinds_known and Feats.KINDS.has(str(feat.get("kind", "")))
		var text := Journal.wrap(str(feat.get("text", "")))
		fits = fits and str(feat.get("name", "")).length() <= 14 and text.count("\n") <= 1
	_check(feats.size() >= 8 and ids.size() == feats.size(), "every feat has its own id")
	_check(kinds_known, "every feat has a kind the game knows")
	_check(fits, "every feat's name and text fit on the page")
	await _start_game(FIELDS, &"West")
	_lots_of_hearts()
	_check(Feats.count() == Vector2i(0, feats.size()), "a new adventure has no feats")
	var walker := _find_actor("AlienWalker") as Enemy
	_check(walker != null, "the fields have a creature to beat")
	if walker == null:
		await _stop_game()
		return
	walker.take_hit(walker.health, walker.global_position + Vector2(20, 0), &"sword")
	var hud := game.get_hud()
	var shown := await _wait_until(func() -> bool: return hud.shown_feat() == "FIRST FOE", 90)
	_check(shown, "beating a first creature earns FIRST FOE, with a banner")
	_check(GameState.has_flag(&"feat_first_foe"), "the feat is saved as a flag")
	_check(Feats.check().is_empty(), "a feat is earned only once")
	var hunter := feats[ids.keys().find("hunter")]
	_check(
		Feats.progress(hunter) == Vector2i(GameState.foes_defeated, 100),
		"HUNTER counts the creatures beaten"
	)
	GameState.give_item(&"champion_crest", 1, false)
	var crest := Feats.check()
	_check(
		crest.size() == 1 and str(crest[0].get("id", "")) == "champion",
		"the Champion's Crest earns CHAMPION"
	)
	game.toggle_pause()
	await _frames(2)
	var page := game.get_pause_menu().open_feats()
	await _frames(2)
	_check(page.get_tab() == HeroScreen.Tab.FEATS, "FEATS opens the FEATS page")
	page.focus_spot(0)
	_check(page.tip_text().begins_with("FIRST FOE   DONE!"), "the FEATS page shows a feat done")
	page.focus_spot(1)
	_check(
		page.tip_text().begins_with("HUNTER   %d OF 100" % GameState.foes_defeated),
		"and how far along one is"
	)
	_check(page.get_page().shown_text().begins_with("FEATS EARNED: "), "and how many are earned")
	page.close()
	await _frames(1)
	game.toggle_pause()
	await _stop_game()
