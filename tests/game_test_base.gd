class_name GameTestBase
extends Node
## What the game tests in tests/run_tests.gd share: starting and stopping the
## game, waiting, made-up key presses, recording what went wrong, and a few
## longer checks. The chain of test scripts: run_tests.gd extends
## life_tests.gd, which extends side_area_tests.gd, which extends
## level_tests.gd, which extends night_tests.gd, which extends
## dog_tests.gd, which extends trophy_tests.gd, which extends
## smithy_tests.gd, which extends story_tests.gd, which extends
## creature_tests.gd, which extends this script.

const GAME_SCENE: PackedScene = preload("res://src/main/game.tscn")
const GUARD_SCENE: PackedScene = preload("res://src/entities/enemies/alien_guard.tscn")
const DRONE_SCENE: PackedScene = preload("res://src/entities/enemies/alien_drone.tscn")
const POT_SCENE: PackedScene = preload("res://src/entities/objects/pot.tscn")
const SPIDER_SCENE: PackedScene = preload("res://src/entities/enemies/cave_spider.tscn")
const HOPPER_SCENE: PackedScene = preload("res://src/entities/enemies/alien_hopper.tscn")
const SKIMMER_SCENE: PackedScene = preload("res://src/entities/enemies/alien_skimmer.tscn")
const SHOT_SCENE: PackedScene = preload("res://src/entities/projectiles/enemy_shot.tscn")
## Frames to wait at most for something to happen (60 frames = 1 second).
const TIMEOUT_FRAMES := 600
## Device number of the keyboard, for made-up key presses.
const KEYBOARD := 16
const VILLAGE := "res://src/world/overworld/village_top.tscn"
const FIELDS := "res://src/world/overworld/fields_top.tscn"
const CAVE := "res://src/world/caves/cave_01_shaft_side.tscn"
const LAIR := "res://src/world/dungeons/dungeon_01_lair_top.tscn"
const COTTAGE := "res://src/world/interiors/house_01_cottage_top.tscn"
const STOREHOUSE := "res://src/world/interiors/house_02_storehouse_top.tscn"
const BEACH := "res://src/world/overworld/beach_top.tscn"
const GROTTO := "res://src/world/caves/cave_02_grotto_side.tscn"
const SHIP := "res://src/world/dungeons/dungeon_02_mothership_top.tscn"
const CORE := "res://src/world/dungeons/dungeon_03_core_top.tscn"
const SHRINE := "res://src/world/overworld/shrine_top.tscn"
const WOODS := "res://src/world/overworld/woods_top.tscn"
const HOLLOW := "res://src/world/overworld/hollow_top.tscn"
const MINE := "res://src/world/caves/cave_03_mine_side.tscn"
const HATCHERY := "res://src/world/dungeons/dungeon_04_hatchery_top.tscn"
const CRYPT := "res://src/world/dungeons/dungeon_05_crypt_top.tscn"
const RING := "res://src/world/overworld/ring_top.tscn"
const WELL := "res://src/world/caves/cave_04_well_side.tscn"
const DEN := "res://src/world/caves/cave_05_den_side.tscn"
const CLIFFS := "res://src/world/overworld/gull_cliffs_side.tscn"
const FALLEN_SHIP := "res://src/world/overworld/fallen_ship_top.tscn"
## Every room of the game. Add new rooms here so they get checked too.
const ROOMS := [
	VILLAGE,
	FIELDS,
	CAVE,
	LAIR,
	COTTAGE,
	STOREHOUSE,
	BEACH,
	GROTTO,
	SHIP,
	CORE,
	SHRINE,
	WOODS,
	HOLLOW,
	MINE,
	HATCHERY,
	CRYPT,
	RING,
	WELL,
	DEN,
	CLIFFS,
	FALLEN_SHIP,
]

var game: Game = null
var _failures: Array[String] = []
var _victory_seen: bool = false

# --- Helpers -------------------------------------------------------------


## Starts the game in a given room. new_game: forget items and hearts first.
func _start_game(room_path: String, entry: StringName, new_game: bool = true) -> void:
	if new_game:
		GameState.new_game()
	RoomManager.current_room_path = room_path
	RoomManager.current_entry = entry
	game = GAME_SCENE.instantiate() as Game
	game.start_new_game = false
	game.change_scenes = false
	game.arrival_grace = 0.0
	add_child(game)
	await _frames(2)


func _stop_game() -> void:
	await _wait_until(func() -> bool: return not game.is_busy(), 300)
	game.queue_free()
	game = null
	await _frames(2)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().physics_frame


## Waits until condition returns true, for at most max_frames frames.
## Returns whether it became true.
func _wait_until(condition: Callable, max_frames: int = TIMEOUT_FRAMES) -> bool:
	for _i: int in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return bool(condition.call())


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


# Diagonals in the village (a running game; free ground up and right of
# (400, 300)), then in the cave: the hero faces sideways and aims diagonally,
# keeps the diagonal when the two keys are let go one after the other, shoots
# that way with an arrow picture turned that way, and steps evenly across and
# down.
func _check_diagonals() -> void:
	GameState.give_item(Items.BOW)
	game.player.position = Vector2(400.3, 300.8)
	game.player.facing = Vector2.DOWN
	await _frames(10)
	_hold(&"move_up", true)
	await _frames(1)
	_hold(&"move_right", true)
	var even := true
	var last := game.player.global_position.round()
	for i: int in 30:
		await _frames(1)
		var step := game.player.global_position.round() - last
		last = game.player.global_position.round()
		if i > 6 and absf(step.x) != absf(step.y):
			even = false
	var up_right := Vector2(1, -1).normalized()
	_check(even, "walking diagonally steps as far across as up every frame")
	_check(game.player.facing == Vector2.RIGHT, "walking up and right faces right")
	_check(game.player.aim.is_equal_approx(up_right), "and aims up and right")
	_hold(&"move_up", false)
	await _frames(2)
	_hold(&"move_right", false)
	await _frames(5)
	_check(game.player.aim.is_equal_approx(up_right), "letting go keeps the diagonal aim")
	var arrow := await _arrow_from(&"shoot")
	_check(arrow != null, "the bow button shoots after walking diagonally")
	if arrow != null:
		_check(arrow.direction.is_equal_approx(up_right), "the arrow flies up and right")
		_check(_arrow_picture_matches(arrow), "the arrow's picture points up and right")
	await _stop_game()
	await _start_game(CAVE, &"Top")
	GameState.give_item(Items.BOW)
	await _frames(30)
	_hold(&"move_up", true)
	arrow = await _arrow_from(&"")
	_hold(&"move_up", false)
	var forward := Vector2(game.player.facing.x, -1.0).normalized()
	_check(arrow != null and arrow.direction.is_equal_approx(forward), "side view: up aims up")


# True when an arrow shows the picture turned nearest to the way it flies
# (arrow_turns.png holds it turned 32 ways), not turned again on the screen.
func _arrow_picture_matches(arrow: Arrow) -> bool:
	var sprite := arrow.get_node(^"Sprite") as Sprite2D
	var shown := TAU * sprite.frame / sprite.hframes
	var off := absf(angle_difference(shown, arrow.direction.angle()))
	return off <= TAU / sprite.hframes / 2.0 + 0.001 and absf(sprite.global_rotation) < 0.001


# Blood and gore (a running game in a top-down room): a hit makes drops fly
# that land as stains, a beaten alien bursts into bits of flesh and leaves a
# spreading pool of green blood; with BLOOD off a hit leaves nothing; a
# machine does not bleed.
func _check_gore() -> void:
	# Earlier checks may have left stains in this room: count from none.
	var old_stains := game.room.get_node_or_null(BloodStains.NODE_NAME)
	if old_stains != null:
		old_stains.free()
	var walker_scene := load("res://src/entities/enemies/alien_walker.tscn") as PackedScene
	var walker := walker_scene.instantiate() as Enemy
	walker.max_health = 3
	walker.heart_drop_chance = 0.0
	walker.coin_drop_chance = 0.0
	walker.position = game.player.position + Vector2(90, 0)
	game.room.add_actor(walker)
	await _frames(2)
	var earlier := _sprays()
	walker.take_hit(1, game.player.global_position, &"sword")
	var spurt := _new_sprays(earlier)
	var flying := spurt.size() == 1 and (spurt[0] as BloodSpray).drops_flying() > 0
	_check(flying, "a hit spurts blood")
	var stains := func() -> int:
		var layer := game.room.get_node_or_null(BloodStains.NODE_NAME) as BloodStains
		return 0 if layer == null else layer.count()
	_check(await _wait_until(func() -> bool: return stains.call() > 0, 120), "blood stains land")
	var before: int = stains.call()
	var spot := walker.position
	earlier = _sprays()
	walker.take_hit(5, game.player.global_position, &"arrow")
	await _frames(2)
	var burst := _new_sprays(earlier)
	var bits := 0
	for node: Node in burst:
		bits += (node as BloodSpray).drops_flying()
	_check(bits > 20, "a beaten alien bursts in blood and bits (%d)" % bits)
	await _frames(150)
	_check(stains.call() > before + 10, "the burst leaves a pool and stains")
	var landed := true
	for i: int in burst.size():
		landed = landed and not is_instance_valid(burst[i])
	_check(landed, "all has landed")
	Settings.blood = false
	var other := walker_scene.instantiate() as Enemy
	other.position = spot
	game.room.add_actor(other)
	await _frames(2)
	earlier = _sprays()
	other.take_hit(1, game.player.global_position, &"sword")
	_check(_new_sprays(earlier).is_empty(), "with BLOOD off a hit leaves no blood")
	Settings.blood = true
	other.queue_free()
	_check(not Gore.shows(Color(0, 0, 0, 0)), "a machine does not bleed")


# The blood sprays flying in the room now.
func _sprays() -> Array[Node]:
	return game.room.find_children("*", "BloodSpray", false, false)


# The blood sprays in the room that are not in earlier.
func _new_sprays(earlier: Array[Node]) -> Array[Node]:
	var found: Array[Node] = []
	found.assign(_sprays().filter(func(node: Node) -> bool: return not earlier.has(node)))
	return found


# Shoots (pressing the action, or calling shoot_arrow() when it is empty) and
# returns the hero's new arrow, or null.
func _arrow_from(action: StringName) -> Arrow:
	var arrows: Array[Arrow] = []
	var catch := func(node: Node) -> void:
		if node is Arrow:
			arrows.append(node as Arrow)
	game.player.get_parent().child_entered_tree.connect(catch)
	if action.is_empty():
		game.player.shoot_arrow()
	else:
		_hold(action, true)
		await _wait_until(func() -> bool: return not arrows.is_empty(), 10)
		_hold(action, false)
	game.player.get_parent().child_entered_tree.disconnect(catch)
	if arrows.is_empty() or not is_instance_valid(arrows[0]):
		return null
	return arrows[0]


# The arrow added to the room last, or null.
func _newest_arrow() -> Arrow:
	var newest: Arrow = null
	for node: Node in game.player.get_parent().get_children():
		if node is Arrow:
			newest = node as Arrow
	return newest


# The alien guard: its shield stops hits from the front but not from behind
# or from a bomb, and it turns to face the hero, slowly. Needs a running game.
func _check_alien_guard() -> void:
	var guard := GUARD_SCENE.instantiate() as AlienGuard
	guard.heart_drop_chance = 0.0
	guard.coin_drop_chance = 0.0
	guard.max_health = 5
	guard.position = game.player.position + Vector2(90, 0)
	game.room.add_actor(guard)
	guard.set_physics_process(false)
	guard.facing = Vector2.LEFT
	await _frames(1)
	var hero := game.player.global_position
	guard.take_hit(1, hero, &"sword")
	_check(guard.health == 5 and guard.blocked_hits == 1, "the guard's shield stops a hit")
	guard.take_hit(1, guard.global_position + Vector2(60, 0), &"sword")
	_check(guard.health == 4, "a hit from behind gets past the guard's shield")
	guard.take_hit(1, hero, &"bomb")
	_check(guard.health == 3, "a bomb blast goes round the guard's shield")
	guard.facing = Vector2.RIGHT
	guard.set_physics_process(true)
	# 30 frames: the knockback from the last hit first, then turning.
	await _frames(30)
	var turned := guard.facing.angle_to(Vector2.LEFT)
	_check(absf(turned) < PI - 0.1, "the guard turns towards the hero")
	_check(absf(turned) > PI / 2.0, "the guard turns slowly (%.2f)" % turned)
	guard.queue_free()
	await _frames(1)


# The opening story: NEW GAME in an empty slot on the title opens it; every
# page has a picture and text that fits under it; Enter shows a whole page,
# then turns it; Escape skips to the end, and then the story says finished.
# Needs the title screen, without a saved game.
func _check_story_intro(title: Node) -> void:
	title.call(&"choose", &"new_game")
	title.call(&"choose", &"slot_1")
	var intro := title.call(&"get_intro") as StoryIntro
	_check(intro != null, "NEW GAME opens the opening story")
	if intro == null:
		return
	var pages := StoryIntro.pages()
	_check(pages.size() >= 3 and intro.page_count() == pages.size(), "the story has its pages")
	_check_story_pages(pages)
	await get_tree().create_timer(StoryIntro.START_DELAY + 0.05).timeout
	var typing := intro.page_index() == 0 and not intro.is_page_complete()
	_check(typing, "the first page of the story types out its text")
	_press_key(KEY_ENTER)
	_check(intro.is_page_complete(), "Enter shows the whole page of the story")
	_press_key(KEY_ENTER)
	_check(intro.page_index() == 1, "Enter again turns the page")
	# Not on to the game from here: the test only listens for the end.
	for connection: Dictionary in intro.finished.get_connections():
		intro.finished.disconnect(connection["callable"] as Callable)
	var ended: Array[bool] = [false]
	intro.finished.connect(func() -> void: ended[0] = true)
	_press_key(KEY_ESCAPE)
	await get_tree().create_timer(StoryIntro.FADE_TIME + 0.2).timeout
	_check(ended[0], "Escape skips the rest of the story")


# Each page of a story (the opening or the ending) has a picture of 300 x 130
# pixels and a text that fits under it.
func _check_story_pages(pages: Array[Dictionary]) -> void:
	for page: Dictionary in pages:
		var path := str(page.get("picture", ""))
		var picture := load(path) as Texture2D
		var right_size := picture != null and picture.get_size() == Vector2(300, 130)
		_check(right_size, "a story picture is 300 x 130 pixels (%s)" % path)
		var lines := Journal.wrap(str(page.get("text", "")), StoryIntro.MAX_LETTERS).split("\n")
		var fits := lines.size() <= StoryIntro.MAX_LINES
		for line: String in lines:
			fits = fits and line.length() <= StoryIntro.MAX_LETTERS
		_check(fits, "a story text fits in %d lines (%s)" % [StoryIntro.MAX_LINES, path])


# An alien drone circles the hero once they come close, stops and turns red,
# then dives fast through where the hero stood. A hit stops a dive, and two
# hits beat it. Needs a running game.
func _check_alien_drone() -> void:
	var drone := DRONE_SCENE.instantiate() as AlienDrone
	drone.heart_drop_chance = 0.0
	drone.coin_drop_chance = 0.0
	drone.contact_damage = 0
	drone.position = game.player.position + Vector2(-150, 0)
	game.room.add_actor(drone)
	var circling := await _wait_until(
		func() -> bool: return drone.state == AlienDrone.State.CIRCLE, 30
	)
	_check(circling, "a drone starts circling the hero")
	var locked := await _wait_until(
		func() -> bool: return drone.state == AlienDrone.State.LOCK, 240
	)
	_check(locked, "a drone stops and locks on")
	var diving := await _wait_until(func() -> bool: return drone.state == AlienDrone.State.DIVE, 60)
	await _frames(2)
	var speed := drone.velocity.length()
	_check(diving and speed > 200.0, "then it dives fast (%.0f)" % speed)
	drone.take_hit(1, game.player.global_position, &"sword")
	_check(drone.state == AlienDrone.State.RECOVER, "a hit stops the dive")
	await _frames(10)
	drone.take_hit(1, game.player.global_position, &"sword")
	await _frames(2)
	_check(not is_instance_valid(drone), "two hits beat a drone")


# Orla the seer sells hints: the first talk is free, then each hint costs
# coins, paid once; a found thing needs no hint, and once everything is found
# her crystal shows nothing more.
func _check_seer(village_path: String) -> void:
	await _start_game(village_path, &"Start")
	var seer := _find_actor("OrlaSeer") as FortuneTeller
	_check(seer != null, "Orla the seer lives in the village")
	if seer == null:
		return
	seer.start_talking()
	await _close_dialogue()
	_check(GameState.has_flag(seer.met_flag) and GameState.coins == 0, "the first talk is free")
	var hint := FortuneTeller.next_hint()
	_check(str(hint.get("id", "")) == "village_piece", "the seer's first hint is the easiest")
	seer.start_talking()
	await _close_dialogue()
	_check(not GameState.has_flag(FortuneTeller.paid_flag(hint)), "without coins, no hint")
	_check(seer.current_lines()[0].contains(str(seer.price)), "the seer names her price")
	GameState.add_coins(25)
	seer.start_talking()
	await _close_dialogue()
	var lines := seer.current_lines()
	var told := lines[lines.size() - 1] == str(hint.get("text", ""))
	_check(told and GameState.coins == 25 - seer.price, "for coins the seer tells the hint")
	seer.start_talking()
	await _close_dialogue()
	_check(GameState.coins == 25 - seer.price, "asking again repeats the hint for free")
	GameState.set_flag(&"village_piece")
	var next := str(FortuneTeller.next_hint().get("id", ""))
	_check(next != "village_piece" and next != "", "a thing found needs no hint")
	for found: Variant in Journal.load_data().get("hints", []):
		GameState.set_flag(StringName(str((found as Dictionary).get("id", ""))))
	var empty := FortuneTeller.next_hint().is_empty()
	_check(empty and seer.current_lines() == seer.done_talk, "all found: the crystal shows no more")


# Four pieces of heart only a gliding hero reaches (feather cloak): a jump and
# a glide from the Sea Grotto's high ledge, a step off the Old Well's top
# plank and a glide, and a ride up a wind, then a glide, at the Gull Cliffs
# and in the Crystal Cave.
func _check_glide_pieces() -> void:
	var tries: Array[Array] = [
		[GROTTO, &"Beach", Vector2(18 * 32 + 8, 6 * 32 - 2), "", &"grotto_glide_piece"],
		[WELL, &"Top", Vector2(8 * 32 + 12, 8 * 32 - 2), "", &"well_corner_piece"],
		[CLIFFS, &"Shore", Vector2.ZERO, "Updraft", &"cliffs_sky_piece"],
		[CAVE, &"Top", Vector2.ZERO, "CaveVent", &"cave_vent_piece"],
	]
	for i: int in tries.size():
		var room := str(tries[i][0])
		var piece := tries[i][4] as StringName
		if i > 0:
			await _stop_game()
		await _start_game(room, tries[i][1] as StringName)
		_lots_of_hearts()
		_remove_enemies()
		GameState.give_item(Items.FEATHER_CLOAK, 1, false)
		var way := &"move_left"
		var draft_name := str(tries[i][3])
		var draft := _find_actor(draft_name) as Updraft if draft_name != "" else null
		if draft != null:
			await _drop_from(draft.global_position + Vector2(0, -6 * 32), 1, true)
			await _ride_up(draft)
			way = &"move_right" if room == CLIFFS else &"move_left"
		else:
			game.player.global_position = tries[i][2] as Vector2
			game.player.velocity = Vector2.ZERO
			await _frames(20)
			Input.action_press(way)
			if room == WELL:
				# The shaft back up to the village is over the plank: walk off it.
				await _wait_until(func() -> bool: return not game.player.is_on_floor(), 60)
			Input.action_press(&"jump")
		Input.action_press(way)
		var got := await _wait_until(func() -> bool: return GameState.has_flag(piece), 300)
		Input.action_release(way)
		Input.action_release(&"jump")
		_check(got, "%s: a glide reaches the piece of heart %s" % [room.get_file(), piece])


# An alien skimmer flies to and fro, and never dives at a hero above it. Once
# the hero is below it, it stops and aims (eye red), dives at the hero, climbs
# back up and flies on. A hit while it aims sends it climbing, and two hits
# beat it. Needs a running game, with the hero standing on a floor.
func _check_alien_skimmer() -> void:
	var skimmer := SKIMMER_SCENE.instantiate() as AlienSkimmer
	skimmer.heart_drop_chance = 0.0
	skimmer.coin_drop_chance = 0.0
	skimmer.contact_damage = 0
	skimmer.position = game.player.position + Vector2(-60, -200)
	game.room.add_actor(skimmer)
	await _frames(2)
	var above := skimmer.global_position + Vector2(0, -60)
	_check(not skimmer.can_see(above), "a skimmer does not dive at a hero above it")
	var is_in := func(state: AlienSkimmer.State) -> bool: return skimmer.state == state
	var aiming := await _wait_until(is_in.bind(AlienSkimmer.State.AIM), 60)
	_check(aiming, "a skimmer stops and aims at a hero below it")
	var diving := await _wait_until(is_in.bind(AlienSkimmer.State.DIVE), 60)
	await _frames(2)
	var down := skimmer.velocity.y
	_check(diving and down > 100.0, "then it dives at the hero (%.0f)" % down)
	var climbing := await _wait_until(is_in.bind(AlienSkimmer.State.CLIMB), 90)
	_check(climbing, "after the dive it climbs back up")
	var back := await _wait_until(is_in.bind(AlienSkimmer.State.PATROL), 240)
	_check(back, "and flies on at its own height")
	var again := await _wait_until(is_in.bind(AlienSkimmer.State.AIM), 240)
	skimmer.take_hit(1, game.player.global_position, &"sword")
	var sent_up := again and skimmer.state == AlienSkimmer.State.CLIMB
	_check(sent_up, "a hit while it aims sends it climbing")
	await _frames(10)
	skimmer.take_hit(1, game.player.global_position, &"sword")
	await _frames(2)
	_check(not is_instance_valid(skimmer), "two hits beat a skimmer")


# A pot breaks at one sword hit and, with a sure chance, leaves a coin. Needs
# a running game.
func _check_pot() -> void:
	var pot := POT_SCENE.instantiate() as Pot
	pot.heart_chance = 0.0
	pot.coin_chance = 1.0
	pot.position = game.player.position + Vector2(-90, 0)
	game.room.add_actor(pot)
	await _frames(1)
	var coins_before := _coins_in_room()
	pot.take_hit(1, game.player.global_position, &"sword")
	await _frames(2)
	_check(not is_instance_valid(pot), "one hit breaks a pot")
	_check(_coins_in_room() == coins_before + 1, "a broken pot can leave a coin")


func _coins_in_room() -> int:
	var actors := game.room.get_node(^"Actors")
	return actors.get_children().filter(func(n: Node) -> bool: return n is CoinPickup).size()


# A cave spider hung from the ceiling above the hero drops down, then climbs
# back up its thread. Needs a running side-view room with ceiling over the hero.
func _check_cave_spider(anchor: Vector2) -> void:
	_lots_of_hearts()
	var spider := SPIDER_SCENE.instantiate() as CaveSpider
	spider.position = anchor
	game.room.add_actor(spider)
	var dropped := await _wait_until(func() -> bool: return spider.position.y > anchor.y + 60.0, 90)
	_check(dropped, "a cave spider drops when the hero walks under it")
	var back := await _wait_until(
		func() -> bool: return spider.state == CaveSpider.State.HANGING, 400
	)
	_check(back, "the spider climbs back up its thread")
	spider.queue_free()
	await _frames(1)


# An alien hopper crouches once the hero is near, then leaps at them (high
# into the air in a side-view room) and sits after landing. A hit while it
# crouches spoils the leap, and two hits beat it. Needs a running game;
# offset: where it starts, from the hero.
func _check_alien_hopper(offset: Vector2) -> void:
	var hopper := HOPPER_SCENE.instantiate() as AlienHopper
	hopper.heart_drop_chance = 0.0
	hopper.coin_drop_chance = 0.0
	hopper.contact_damage = 0
	hopper.position = game.player.position + offset
	game.room.add_actor(hopper)
	var crouched := await _wait_until(
		func() -> bool: return hopper.state == AlienHopper.State.CROUCH, 120
	)
	_check(crouched, "a hopper crouches when the hero is near")
	var start := hopper.global_position
	var highest: Array[float] = [start.y]
	var leapt := await _wait_until(
		func() -> bool: return hopper.state == AlienHopper.State.LEAP, 60
	)
	var landed := await _wait_until(
		func() -> bool:
			highest[0] = minf(highest[0], hopper.global_position.y)
			return hopper.state == AlienHopper.State.REST,
		120
	)
	var hero := game.player.global_position
	var closer := absf(hopper.global_position.x - hero.x) < absf(start.x - hero.x)
	_check(leapt and landed and closer, "then it leaps at the hero and lands")
	if hopper.side_view:
		var rise := start.y - highest[0]
		_check(rise > 40.0, "in a side-view room it leaps high (%.0f px)" % rise)
	var again := await _wait_until(
		func() -> bool: return hopper.state == AlienHopper.State.CROUCH, 200
	)
	hopper.take_hit(1, hero, &"sword")
	_check(again and hopper.state == AlienHopper.State.REST, "a hit spoils its leap")
	await _frames(10)
	hopper.take_hit(1, hero, &"sword")
	await _frames(2)
	_check(not is_instance_valid(hopper), "two hits beat a hopper")


# Walks right for a number of frames and returns how far the hero got.
func _walk_right(count: int) -> float:
	var from := game.player.global_position.x
	Input.action_press(&"move_right")
	await _frames(count)
	Input.action_release(&"move_right")
	return game.player.global_position.x - from


# The victory screen counts the quests, secrets and pieces of heart, and how
# much of the adventure is done: 0 for a new game, 100 once everything in
# data/world/journal.json has happened.
func _check_completion(victory: Node, stats: String) -> void:
	_check(stats.contains("TIME") and stats.contains("FOES"), "the victory screen shows stats")
	_check(stats.contains("QUESTS") and stats.contains("PIECES"), "and counts what was found")
	var complete := (victory.get_node(^"Complete") as PixelText).text
	_check(complete.contains("COMPLETE"), "the victory screen says how much is complete")
	GameState.new_game()
	_check(Journal.completion() == 0, "a new adventure is 0 percent complete")
	var data := Journal.load_data()
	for key: String in ["secrets", "heart_pieces"]:
		for id: Variant in data.get(key, []):
			GameState.set_flag(StringName(str(id)))
	var some := Journal.completion()
	_check(some > 0 and some < 100, "secrets and pieces count towards it (%d)" % some)
	for quest: Dictionary in data.get("quests", []):
		for step: Dictionary in quest.get("steps", []):
			var until: Variant = step.get("until", "")
			for id: Variant in until if until is Array else [until]:
				GameState.set_flag(StringName(str(id)))
	_check(Journal.completion() == 100, "everything done is 100 percent")
	GameState.new_game()


# Waystones: walking up to one wakes it; the map then offers every awake
# waystone, the arrow keys pick one and Enter travels there, to the entry in
# front of it. No travel while a boss fights.
func _check_waystones(village_path: String, woods_path: String, hollow_path: String) -> void:
	await _start_game(village_path, &"Start")
	var stone := _find_actor("Waystone") as Waystone
	_check(stone != null, "a waystone stands in the village")
	if stone == null:
		return
	_check(not stone.is_awake(), "a waystone sleeps at first")
	game.player.position = game.room.get_entry_position(Waystone.ENTRY)
	_check(await _wait_until(stone.is_awake, 30), "walking up to a waystone wakes it")
	await _frames(2)
	_check(game.get_hud().current_message().contains("WAYSTONE"), "a message tells how to travel")
	# As if the woods stone was woken on an earlier visit.
	GameState.set_flag(WorldMap.visited_flag(woods_path))
	GameState.set_flag(Waystone.flag_of(&"woods"))
	game.toggle_pause()
	var world_map := game.get_pause_menu().open_map()
	var targets := world_map.travel_targets()
	var both := targets.size() == 2 and targets.has("village") and targets.has("woods")
	_check(both, "the map offers the awake waystones (%s)" % [targets])
	_check(world_map.selected_place() == "village", "the map picks the waystone nearest the hero")
	_press_key(KEY_UP)
	_check(world_map.selected_place() == "woods", "up picks the woods, north of the village")
	_press_key(KEY_ENTER)
	var arrived := await _wait_until(
		func() -> bool: return game.room.scene_file_path == woods_path and not game.is_busy(), 120
	)
	_check(arrived, "Enter on the map travels to the woods")
	_check(not get_tree().paused, "travelling goes back to the game")
	var woods_stone := _find_actor("Waystone") as Waystone
	if arrived and woods_stone != null:
		var gap := game.player.position.distance_to(woods_stone.position)
		_check(gap < 64.0, "the hero arrives in front of the waystone (%.0f px)" % gap)
	await _stop_game()
	# In the hollow with the queen still alive, the map offers no travel.
	GameState.set_flag(Waystone.flag_of(&"hollow"))
	await _start_game(hollow_path, Waystone.ENTRY, false)
	game.toggle_pause()
	world_map = game.get_pause_menu().open_map()
	_check(world_map.travel_targets().is_empty(), "no travel while a boss fights")
	_press_key(KEY_ENTER)
	await _frames(2)
	_check(game.room.scene_file_path == hollow_path, "Enter only closes the map then")


# The shield: sold once in the cottage for 40 coins. It stops a shot flying at
# the hero's front, but not one from behind, and not while the sword swings.
func _check_shield(cottage_path: String) -> void:
	await _start_game(cottage_path, &"Door")
	_lots_of_hearts()
	GameState.add_coins(40)
	var shop: ShopItem = null
	for node: Node in game.room.get_node(^"Actors").get_children():
		if node is ShopItem and (node as ShopItem).item_id == Items.SHIELD:
			shop = node as ShopItem
	_check(shop != null, "the cottage sells a shield")
	if shop == null:
		return
	game.player.position = shop.position + Vector2(0, 4)
	await _frames(3)
	_check(GameState.has_item(Items.SHIELD) and GameState.coins == 0, "40 coins buy the shield")
	_check(GameState.has_flag(&"cottage_shield"), "the shield is sold only once")
	# Clear of the trophy cabinet, so the shots fly freely.
	game.player.position = Vector2(8 * 32, 4 * 32 + 8)
	game.player.facing = Vector2.RIGHT
	await _frames(2)
	_check(not await _shot_hurts(Vector2.RIGHT), "the shield stops a shot from the front")
	_check(await _shot_hurts(Vector2.LEFT), "a shot from behind still hurts")
	GameState.give_item(Items.SWORD)
	game.player.facing = Vector2.RIGHT
	game.player.start_attack()
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = Vector2.LEFT
	_check(not HeroShield.would_block(game.player, shot), "the shield is down while swinging")
	shot.free()


# Fires an enemy shot at the hero from one side, once the hero can be hurt
# again. Returns whether it hurt.
func _shot_hurts(side: Vector2) -> bool:
	await _wait_until(func() -> bool: return not game.player.is_invincible(), 120)
	var health := GameState.health
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = -side
	shot.speed = 240.0
	shot.position = game.player.position + side * 70.0 + Vector2(0, -20)
	game.room.add_actor(shot)
	var shot_id := shot.get_instance_id()
	var gone := await _wait_until(func() -> bool: return not is_instance_id_valid(shot_id), 60)
	_check(gone, "the shot from the %s reaches the hero" % ("right" if side.x > 0 else "left"))
	return GameState.health < health


# The QUESTS page follows the flags: quests appear once heard of, show their
# next step, and go to the end ticked off once done. Puts the flags back.
func _check_journal(pause_menu: PauseMenu) -> void:
	var flags := GameState.flags.duplicate()
	var items := GameState.items.duplicate()
	var titles := _journal_texts("title")
	_check(titles == ["SAVE THE KINGDOM"], "a new journal holds only the main quest")
	_check(_journal_texts("text")[0].contains("WEAPON"), "the journal first asks for a weapon")
	_check(Journal.goals() == {"main": "village"}, "the main quest goes on in the village")
	GameState.set_flag(&"goat_asked")
	_check(_journal_texts("title").has("BRAM'S LOST GOAT"), "Bram's goat is in the journal")
	_check(Journal.goals().get("goat", "") == "fields", "Bram's goat is in the fields")
	GameState.set_flag(&"goat_found")
	_check(_journal_texts("text")[1].contains("HOME"), "the goat quest moves on")
	GameState.set_flag(&"farmer_goat_reward")
	GameState.items[Items.SWORD] = true
	GameState.items[Items.BOW] = true
	GameState.set_flag(&"fields_crystal_top")
	_check(_journal_texts("text")[0].contains("BOTH"), "one crystal is not enough")
	_check(Journal.goals().get("main", "") == "fields", "the crystals are in the fields")
	GameState.set_flag(&"shrine_seal")
	var last: Dictionary = Journal.entries().back()
	_check(last["done"] == true, "a finished quest goes to the end of the journal")
	_check(_journal_texts("title")[1] == "THE FORGOTTEN SHRINE", "a quest begun shows up")
	_check(Journal.count("secrets") == Vector2i(1, 7), "the journal counts the secrets")
	var lines := Journal.wrap("AAA BBB CCC", 7).split("\n")
	_check(lines == PackedStringArray(["AAA BBB", "CCC"]), "journal text wraps at spaces")
	var journal := pause_menu.open_journal()
	await _frames(1)
	_check(journal.shown_titles().size() == 3, "the QUESTS page shows the three quests")
	var summary := (journal.get_node(^"Summary") as PixelText).text
	_check(summary.contains("SECRETS 1 OF 7"), "the QUESTS page counts the secrets")
	_press_key(KEY_DOWN)
	_check(journal.shown_titles()[0] == "SAVE THE KINGDOM", "nothing to scroll on a short list")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(journal), "Esc closes the QUESTS page")
	GameState.flags = flags
	GameState.items = items


# The creature book: every enemy scene is listed with a picture; beating an
# enemy counts its kind, the count is saved, and the CREATURES page shows a
# beaten kind with its name and count but an unbeaten one only as ???.
func _check_bestiary(pause_menu: PauseMenu) -> void:
	var listed: Array[String] = []
	for creature: Dictionary in Bestiary.creatures():
		listed.append(str(creature["scene"]))
		var named := str(creature["scene"]).get_file().get_basename() == str(creature["id"])
		_check(
			named and Bestiary.picture(creature) != null, "creature %s is set up" % creature["id"]
		)
		_check(Journal.wrap(str(creature["text"])).count("\n") < 2, "its text fits in two lines")
	for folder: String in ["res://src/entities/enemies/", "res://src/entities/bosses/"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn") and file != "enemy.tscn":
				_check(listed.has(folder + file), "the creature book lists " + file)
	var before := GameState.defeated.duplicate()
	GameState.defeated.clear()
	_check(Bestiary.count().x == 0, "no creature is known at first")
	var guard := GUARD_SCENE.instantiate() as Enemy
	game.room.add_actor(guard)
	guard.die()
	_check(Bestiary.defeated(&"alien_guard") == 1, "beating an alien guard counts its kind")
	GameState.save_game()
	GameState.defeated.clear()
	GameState.load_game()
	_check(Bestiary.defeated(&"alien_guard") == 1, "the kinds beaten are saved")
	var book := pause_menu.open_bestiary()
	await _frames(1)
	var ids: Array[String] = []
	for creature: Dictionary in Bestiary.creatures():
		ids.append(str(creature["id"]))
	var rows := ceili(float(ids.size()) / BestiaryMenu.COLUMNS)
	var bottom := BestiaryMenu.ORIGIN.y + rows * BestiaryMenu.CELL.y
	var name_top := (book.get_node(^"Name") as PixelText).position.y - PixelText.LINE_HEIGHT / 2.0
	_check(bottom <= name_top, "every creature box fits above the name and the words")
	book.pick(ids.find("alien_guard"))
	_check(book.shown_text().contains("ALIEN GUARD   BEATEN 1"), "the page shows a beaten kind")
	book.pick(ids.find("overmind"))
	_check(book.shown_text().begins_with("???"), "an unbeaten kind shows only as ???")
	_press_key(KEY_ESCAPE)
	await _frames(1)
	_check(not is_instance_valid(book), "Esc closes the CREATURES page")
	GameState.defeated = before


func _journal_texts(key: String) -> Array[String]:
	var texts: Array[String] = []
	for entry: Dictionary in Journal.entries():
		texts.append(str(entry[key]))
	return texts


# Old Nell's lucky shell lies in the grotto: walking over it picks it up.
# Needs the grotto running.
func _check_lucky_shell() -> void:
	var shell := _find_actor("QuestItem") as QuestItem
	_check(shell != null, "the lucky shell lies in the grotto")
	if shell == null:
		return
	game.player.position = shell.position
	var found := await _wait_until(
		func() -> bool: return GameState.has_flag(&"lucky_shell_found"), 30
	)
	_check(found, "walking over the lucky shell picks it up")


# The push-block puzzle in the old shrine: walking into a stone pushes it a
# tile, a pillar stops it, a stone pushed onto a socket drops in for good,
# and filling every socket breaks the seal. Starts the shrine room.
func _check_shrine_puzzle(shrine_path: String) -> void:
	await _stop_game()
	await _start_game(shrine_path, &"North")
	_remove_enemies()
	var west := _find_actor("PushBlock") as PushBlock
	var east := _find_actor("PushBlock2") as PushBlock
	var start := west.position
	game.player.position = start + Vector2(0, -24)
	Input.action_press(&"move_down")
	var moved := await _wait_until(func() -> bool: return west.position.y > start.y + 31.0, 120)
	Input.action_release(&"move_down")
	_check(moved, "walking into a stone pushes it one tile")
	await _frames(20)
	_check(east.push(Vector2.RIGHT), "a stone slides along the floor")
	await _wait_until(func() -> bool: return not east.is_busy(), 60)
	_check(not east.push(Vector2.RIGHT), "a pillar stops a stone")
	for _i: int in 4:
		await _wait_until(func() -> bool: return not west.is_busy(), 60)
		west.push(Vector2.LEFT)
	await _frames(40)
	_check(GameState.has_flag(&"shrine_socket_west"), "a stone pushed onto a socket drops in")
	_check(not is_instance_valid(west), "the stone sinks into the socket")
	for node: Node in get_tree().get_nodes_in_group(&"block_sockets"):
		(node as BlockSocket).fill()
	await _frames(5)
	_check(GameState.has_flag(&"shrine_seal"), "filling every socket breaks the old seal")
	await _stop_game()
	await _start_game(shrine_path, &"North", false)
	_check(_find_actor("PushBlock") == null, "a stone in a socket stays there")


# Changes buttons in the Controls menu, the way a player would, then puts
# everything back.
func _check_controls_menu(menu: ControlsMenu) -> void:
	var saved := ConfigFile.new()
	var had_saved_file := saved.load(Controls.SAVE_PATH) == OK
	await _frames(1)
	_check(menu.row_text(&"attack").contains("LEFT CLICK"), "the menu lists the sword buttons")
	# Down to the SWORD row, Enter, then the new key.
	for _i: int in Controls.ACTIONS.find(&"attack"):
		_press_key(KEY_DOWN)
	_press_key(KEY_ENTER)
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


# Every sound loads, and the volumes work and are saved. The player's own
# settings file is put back afterwards.
func _check_sounds() -> void:
	for sound: StringName in Sound.SOUNDS:
		_check(Sound.get_sound(sound) != null, "the sound %s loads" % sound)
	Sound.play(&"coin")
	var had_file := FileAccess.file_exists(Sound.SAVE_PATH)
	var saved := FileAccess.get_file_as_bytes(Sound.SAVE_PATH) if had_file else PackedByteArray()
	var music_before := Sound.music_volume
	var sound_before := Sound.sound_volume
	Sound.set_music_volume(0.3)
	Sound.set_sound_volume(0.0)
	var music_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Sound.MUSIC_BUS))
	_check(is_equal_approx(music_db, linear_to_db(0.3)), "the music volume sets the Music bus")
	var sounds_bus := AudioServer.get_bus_index(Sound.SOUNDS_BUS)
	_check(AudioServer.is_bus_mute(sounds_bus), "sound volume 0 mutes the sound effects")
	var file := ConfigFile.new()
	file.load(Sound.SAVE_PATH)
	var stored: Variant = file.get_value(Sound.SECTION, "music", 0.0)
	_check(stored is float and is_equal_approx(stored as float, 0.3), "the music volume is saved")
	Sound.set_music_volume(music_before)
	Sound.set_sound_volume(sound_before)
	_restore_file(Sound.SAVE_PATH, had_file, saved)


# Puts a file back as it was: its old bytes, or no file when there was none.
func _restore_file(path: String, existed: bool, contents: PackedByteArray) -> void:
	if existed:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(contents)
		file.close()
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.device = KEYBOARD
	key.pressed = true
	return key


# A key press and release, sent to the game as if typed.
func _press_key(code: Key) -> void:
	var key := _key(code)
	get_viewport().push_input(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)


func _find_actor(node_name: String) -> Node:
	return game.room.get_node(^"Actors").find_child(node_name, false, false)


# The hero drops from this spot (a few frames, so a jump press cannot start a
# jump), then jump is held or not, and the hero falls (or rises) for some
# frames; returns how far down they went then, in pixels.
func _drop_from(spot: Vector2, frames: int, hold_jump: bool) -> float:
	game.player.global_position = spot
	game.player.velocity = Vector2.ZERO
	await _frames(8)
	_hold(&"jump", hold_jump)
	var start := game.player.global_position.y
	await _frames(frames)
	return game.player.global_position.y - start


# Keeps a gliding hero in the middle of the wind until they are near its top
# (or a ceiling stops them); true if they got there. Lets go of left and right.
func _ride_up(draft: Updraft) -> bool:
	var top_y := draft.global_position.y - draft.size.y + 32.0
	var last_y := INF
	var still := 0
	for _i: int in 400:
		var y := game.player.global_position.y
		if y < top_y or still >= 20:
			break
		still = still + 1 if absf(y - last_y) < 0.5 else 0
		last_y = y
		var x := game.player.global_position.x - draft.global_position.x
		_hold(&"move_left", x > 8.0)
		_hold(&"move_right", x < -8.0)
		await _frames(1)
	_hold(&"move_left", false)
	_hold(&"move_right", false)
	return game.player.global_position.y < top_y + 32.0


# Where the hero is, a little above the feet (the middle of the body).
func _hero_spot() -> Vector2:
	return game.player.global_position + Vector2(0, -16)


# Presses or lets go of an action.
func _hold(action: StringName, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


# Presses Enter until the dialogue box has shown every line and closed.
func _close_dialogue() -> void:
	await get_tree().create_timer(DialogueBox.START_DELAY + 0.05).timeout
	for _i: int in 40:
		if not is_instance_valid(game.get_dialogue_box()):
			break
		_press_key(KEY_ENTER)
		await _frames(1)
	# The Game lets the world go on a moment after the box closes.
	await get_tree().create_timer(0.2).timeout
	await _frames(2)


func _remove_enemies(but: Node = null) -> void:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if enemy != but:
			enemy.queue_free()


func _lots_of_hearts() -> void:
	GameState.max_health = 50
	GameState.restore_full_health()


func _on_victory_reached() -> void:
	_victory_seen = true
