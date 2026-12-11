class_name GrappleTests
extends PieceTests
## Game tests for the corsair grapple (src/entities/player/hero_grapple.gd):
## the hook pulls the hero over water to a mooring post, clinks on walls and
## dazes creatures; the four islets whose pieces of heart only the grapple
## reaches; and the Smugglers' Grotto on Blackgale Rock, with the long chain.
## run_tests.gd extends this and lists the tests.

## Each islet: the room, the post on the shore, the post on the islet and the
## piece of heart there.
const COIN_SCENE: PackedScene = preload("res://src/entities/pickups/coin_pickup.tscn")
const HEART_SCENE: PackedScene = preload("res://src/entities/pickups/heart_pickup.tscn")
const ISLETS := [
	[VERDANT, &"Boat", "BankPost", "PondPost", "PondPiece"],
	[CORAL, &"Boat", "BeachPost", "SandbarPost", "SandbarPiece"],
	[BLACKGALE, &"Boat", "ShorePost", "WreckPost", "WreckPiece"],
	[SUNHAVEN, &"Docks", "HarborPost", "GullRockPost", "GullRockPiece"],
]


# Without the grapple its button does nothing. With it, the button throws the
# hook; on the pond's post the rope pulls the hero over the water, safe from
# harm, to stand on the island in the middle; and back again.
func test_grapple_pulls_to_posts() -> void:
	await _start_game(VERDANT, &"Boat")
	_remove_enemies()
	var bank := _find_actor("BankPost") as GrapplePost
	var pond := _find_actor("PondPost") as GrapplePost
	var grapple := game.player.get_node(^"Grapple") as HeroGrapple
	_check(bank != null and pond != null, "two mooring posts stand by the pond on Verdant Isle")
	if bank == null or pond == null or grapple == null:
		await _stop_game()
		return
	game.player.position = _spot_near(bank, pond)
	await _frames(3)
	Input.action_press(&"grapple")
	await _frames(2)
	Input.action_release(&"grapple")
	_check(not grapple.is_busy(), "without the grapple its button does nothing")
	GameState.give_item(Items.GRAPPLE, 1, false)
	game.player.aim = game.player.position.direction_to(pond.position)
	Input.action_press(&"grapple")
	await _frames(2)
	Input.action_release(&"grapple")
	_check(grapple.is_busy(), "with it, the button throws the hook")
	var pulling := func() -> bool: return grapple.is_pulling()
	_check(await _wait_until(pulling, 60), "the hook catches on the far post")
	_check(game.player.is_invincible(), "nothing can hurt the hero on the rope")
	var health := GameState.health
	game.player.take_damage(1, game.player.position + Vector2(10, 0))
	_check(GameState.health == health, "not even a blow")
	var landed := func() -> bool: return not grapple.is_busy()
	_check(await _wait_until(landed, 120), "the rope pulls the hero all the way")
	var where := game.player.position
	_check(where.distance_to(pond.position) < 40.0, "the hero stands beside the far post")
	_check(not game.room.is_water_at(where), "on the island, not in the water")
	await _frames(20)
	game.player.aim = where.direction_to(bank.position)
	grapple.throw()
	_check(await _wait_until(pulling, 60), "the hook catches on the first post too")
	_check(await _wait_until(landed, 120), "and pulls the hero back")
	_check(game.player.position.distance_to(bank.position) < 40.0, "back to the bank")
	await _stop_game()


# The hook clinks off walls and trees and comes back; the hero stays put. A
# creature it strikes is dazed and dragged closer, and a dazed creature does
# not hurt to touch. A boss shrugs it off.
func test_grapple_clinks_and_dazes() -> void:
	await _start_game(VERDANT, &"Boat")
	_remove_enemies()
	GameState.give_item(Items.GRAPPLE, 1, false)
	var grapple := game.player.get_node(^"Grapple") as HeroGrapple
	var wall := _solid_way(game.player.position)
	_check(wall != Vector2.ZERO, "a tree or a rock stands close by")
	if grapple == null or wall == Vector2.ZERO:
		await _stop_game()
		return
	var start := game.player.position
	grapple.throw(wall)
	var back := func() -> bool: return not grapple.is_busy()
	var caught := false
	for _i: int in 60:
		await _frames(1)
		caught = caught or grapple.is_pulling()
	_check(await _wait_until(back, 60) and not caught, "the hook clinks off it and comes back")
	_check(game.player.position.distance_to(start) < 2.0, "the hero stays put")
	var open := _open_way(game.player.position, 96.0)
	_check(open != Vector2.ZERO, "an open way leads from the shore")
	if open == Vector2.ZERO:
		await _stop_game()
		return
	var crab := CRAB_SCENE.instantiate() as Enemy
	game.room.add_actor(crab)
	crab.position = game.player.position + open * 96.0
	await _frames(20)
	var gap := crab.position.distance_to(game.player.position)
	grapple.throw(game.player.position.direction_to(crab.position))
	var struck := func() -> bool: return crab.is_dazed()
	_check(await _wait_until(struck, 30), "the hook dazes a creature")
	await _frames(15)
	var nearer := crab.position.distance_to(game.player.position)
	_check(nearer < gap - 8.0, "and drags it closer (%d to %d px)" % [gap, nearer])
	var health := GameState.health
	crab.position = game.player.position
	await _frames(10)
	_check(GameState.health == health, "a dazed creature does not hurt to touch")
	var wake := func() -> bool: return not crab.is_dazed()
	_check(await _wait_until(wake, 150), "the daze wears off")
	crab.queue_free()
	await _frames(2)
	_check(await _wait_until(back, 60), "the hook is back in hand")
	await _stop_game()


# The hook snags a coin and a heart lying out on deep water and brings them
# back to the hero, who picks them up.
func test_grapple_fetches_loot() -> void:
	await _start_game(VERDANT, &"Boat")
	_remove_enemies()
	GameState.give_item(Items.GRAPPLE, 1, false)
	var grapple := game.player.get_node(^"Grapple") as HeroGrapple
	var bank := _find_actor("BankPost") as GrapplePost
	var pond := _find_actor("PondPost") as GrapplePost
	if grapple == null or bank == null or pond == null:
		_check(false, "the pond on Verdant Isle has its posts")
		await _stop_game()
		return
	game.player.position = _spot_near(bank, pond)
	await _frames(3)
	var out_there := Vector2(7.5, 22.5) * 32.0
	_check(game.room.is_solid_at(out_there), "the loot lies out on deep water")
	var coin := COIN_SCENE.instantiate() as CoinPickup
	coin.value = 5
	game.room.add_actor(coin)
	coin.position = out_there
	var heart := HEART_SCENE.instantiate() as HeartPickup
	game.room.add_actor(heart)
	heart.position = out_there + Vector2(6, 0)
	GameState.health = 2
	var coins := GameState.coins
	await _frames(30)
	grapple.throw(game.player.position.direction_to(out_there), 0.0)
	var back := func() -> bool: return not grapple.is_busy()
	_check(await _wait_until(back, 120), "the hook comes back")
	await _frames(30)
	_check(GameState.coins == coins + 5, "with the coin, which the hero picks up")
	_check(GameState.health == 3, "and the heart")
	_check(game.player.position.distance_to(_spot_near(bank, pond)) < 2.0, "the hero stays put")
	await _stop_game()


# Each of the four islets has a post on the shore and one on the islet,
# within the grapple's reach; the rope lands the hero on the islet with its
# piece of heart a few open steps away, and takes the hero back.
func test_grapple_islets() -> void:
	for islet: Array in ISLETS:
		await _check_islet(islet)


func _check_islet(islet: Array) -> void:
	await _start_game(str(islet[0]), islet[1] as StringName)
	_remove_enemies()
	_lots_of_hearts()
	GameState.give_item(Items.GRAPPLE, 1, false)
	var shore := _find_actor(str(islet[2])) as GrapplePost
	var post := _find_actor(str(islet[3])) as GrapplePost
	var piece := _find_actor(str(islet[4])) as HeartPiece
	var grapple := game.player.get_node(^"Grapple") as HeroGrapple
	var what := str(islet[4])
	_check(shore != null and post != null and piece != null, what + ": posts and piece are there")
	if shore == null or post == null or piece == null or grapple == null:
		await _stop_game()
		return
	game.player.position = _spot_near(shore, post)
	await _frames(5)
	var pieces := GameState.heart_pieces
	game.player.aim = game.player.position.direction_to(post.position)
	grapple.throw()
	var landed := func() -> bool: return not grapple.is_busy()
	await _wait_until(landed, 180)
	var where := game.player.position
	_check(where.distance_to(post.position) < 40.0, what + ": the rope lands the hero on the islet")
	_check(_open_line(where, piece.position), what + ": the piece lies a few open steps away")
	game.player.position = piece.position
	await _frames(5)
	_check(GameState.heart_pieces == pieces + 1, what + ": the hero picks up the piece")
	game.player.position = where
	await _frames(20)
	game.player.aim = where.direction_to(shore.position)
	grapple.throw()
	await _wait_until(landed, 180)
	var home := game.player.position.distance_to(shore.position) < 40.0
	_check(home, what + ": and the rope takes the hero back to the shore")
	await _stop_game()


# The sea gate behind the wreck islet leads into the Smugglers' Grotto. In the
# cave the grapple pulls the hero from post to post: to the north rock with
# the key, then over to the landing, where the key opens the gate to the
# hoard. Coming back from the hoard, the hero stands north of the gate.
func test_smugglers_grotto() -> void:
	await _start_game(BLACKGALE, &"Boat")
	var wreck := _find_actor("WreckPost") as GrapplePost
	var exit_node := game.room.get_node_or_null(^"Exits/ToGrotto") as Node2D
	var open := wreck != null and exit_node != null
	_check(
		open and _open_line(wreck.position + Vector2(24, 0), exit_node.position),
		"on the wreck islet an open way leads to the sea gate"
	)
	await _stop_game()
	await _start_game(GROTTO_CAVE, &"West")
	_remove_enemies()
	_lots_of_hearts()
	GameState.give_item(Items.GRAPPLE, 1, false)
	GameState.keys = 0
	var jetty := _find_actor("JettyPost") as GrapplePost
	var hops := ["MiddlePost", "NorthPost"]
	game.player.position = _ground_towards(jetty.position, _find_actor("MiddlePost") as Node2D)
	await _frames(5)
	for hop: String in hops:
		_check(await _hook_to(hop), "the cave: the rope pulls the hero to " + hop)
	var chest := _find_actor("KeyChest") as Chest
	if chest != null:
		chest.open()
	_check(GameState.keys == 1, "the chest on the north rock holds a key")
	for hop: String in ["MiddlePost", "EastPost", "LandingPost"]:
		_check(await _hook_to(hop), "the cave: the rope pulls the hero to " + hop)
	var gate := _find_actor("HoardGate") as LockedGate
	_check(gate != null and gate.is_shut(), "a locked gate bars the way to the hoard")
	if gate == null:
		await _stop_game()
		return
	game.player.position = gate.position + Vector2(0, 12)
	var opened := func() -> bool: return GameState.has_flag(&"grotto_gate")
	_check(await _wait_until(opened, 60), "the key opens the gate")
	await _stop_game()
	await _start_game(GROTTO_CAVE, &"North", false)
	var north := game.player.position
	_check(_find_actor("HoardGate") == null, "the gate stays open")
	var past := north.y < 192.0 and not game.room.is_solid_at(north + Vector2(0, -4))
	_check(past, "back from the hoard, the hero stands north of the gate")
	await _stop_game()


# In the hoard two tough corsairs guard the long chain on the hoard island.
# Without it the hook falls short of the strongbox post; picked up, the long
# chain makes the grapple reach half as far again, over to the strongbox.
func test_long_chain() -> void:
	await _start_game(GROTTO_HOARD, &"South")
	await _frames(3)
	var guards := get_tree().get_nodes_in_group(&"enemies").filter(
		func(foe: Node) -> bool: return foe is Enemy and (foe as Enemy).elite
	)
	_check(guards.size() >= 2, "two elite corsairs guard the hoard")
	_remove_enemies()
	_lots_of_hearts()
	GameState.give_item(Items.GRAPPLE, 1, false)
	_check(HeroGrapple.reach() == HeroGrapple.REACH, "the grapple starts with its own rope")
	var landing := _find_actor("LandingPost") as GrapplePost
	game.player.position = _ground_towards(landing.position, _find_actor("WestPost") as Node2D)
	await _frames(5)
	for hop: String in ["WestPost", "HoardPost"]:
		_check(await _hook_to(hop), "the hoard: the rope pulls the hero to " + hop)
	var strongbox := _find_actor("StrongboxPost") as GrapplePost
	var chain := _find_actor("LongChain") as QuestItem
	if strongbox == null or chain == null:
		_check(false, "the hoard has the strongbox post and the long chain")
		await _stop_game()
		return
	var island := game.player.position
	_check(not await _hook_to("StrongboxPost"), "the hook falls short of the strongbox post")
	game.player.position = chain.position
	await _frames(3)
	_check(GameState.has_flag(Items.LONG_CHAIN_FLAG), "the hero picks up the long chain")
	await _close_dialogue()
	_check(HeroGrapple.reach() == HeroGrapple.LONG_REACH, "the grapple reaches further now")
	game.player.position = island
	await _frames(5)
	var coins := GameState.coins
	_check(await _hook_to("StrongboxPost"), "now the hook reaches the strongbox post")
	var box := _find_actor("StrongboxChest") as Chest
	if box != null:
		box.open()
	_check(GameState.coins >= coins + 200, "the strongbox holds a heap of coins")
	await _stop_game()


# Moves the hero to the open ground nearest to a post (within reach of its
# islet), throws the hook straight at it and waits. True when the rope pulled
# the hero to stand beside it.
func _hook_to(post_name: String) -> bool:
	var post := _find_actor(post_name) as GrapplePost
	var grapple := game.player.get_node(^"Grapple") as HeroGrapple
	if post == null or grapple == null:
		return false
	game.player.position = _ground_towards(game.player.position, post)
	await _frames(20)
	grapple.throw(game.player.position.direction_to(post.position), 0.0)
	var landed := func() -> bool: return not grapple.is_busy()
	await _wait_until(landed, 180)
	await _frames(2)
	return game.player.position.distance_to(post.position) < 40.0


# The open ground nearest to target that the hero can walk to in a straight
# line from a spot (on the same islet), within 96 pixels of the spot.
func _ground_towards(from: Vector2, target: Node2D) -> Vector2:
	var best := from
	for dx: int in range(-12, 13):
		for dy: int in range(-12, 13):
			var spot := from + Vector2(dx, dy) * 8.0
			if spot.distance_to(target.position) >= best.distance_to(target.position):
				continue
			if spot.distance_to(target.position) < GrapplePost.BESIDE + 8.0:
				continue
			if _open_line(from, spot) and _open_line(spot, spot + Vector2(0, -12)):
				best = spot
	return best


# Open ground beside a post, as near as can be to the side away from another
# post, and within the grapple's reach of that one.
func _spot_near(post: Node2D, away_from: Node2D) -> Vector2:
	var away := away_from.position.direction_to(post.position)
	for i: int in 16:
		var turn := ceili(i / 2.0) * (1 if i % 2 == 0 else -1) * TAU / 16.0
		for gap: float in [28.0, 36.0, 44.0]:
			var spot := post.position + away.rotated(turn) * gap
			var near := spot.distance_to(away_from.position) < HeroGrapple.REACH
			if near and _open_line(spot, spot + Vector2(0, -1)):
				return spot
	return post.position + away * 28.0


# The first of eight ways in which a wall, a tree or a rock stands within
# the grapple's reach.
func _solid_way(from: Vector2) -> Vector2:
	for i: int in 8:
		var way := Vector2.RIGHT.rotated(TAU * i / 8.0)
		for step: int in range(1, int(HeroGrapple.REACH / 8.0)):
			var point := from + way * step * 8.0
			if game.room.is_solid_at(point) and not game.room.is_water_at(point):
				return way
			if game.room.is_solid_at(point):
				break
	return Vector2.ZERO


# One of the four ways that stays open for this far.
func _open_way(from: Vector2, length: float) -> Vector2:
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		if _open_line(from, from + way * (length + 24.0)):
			return way
	return Vector2.ZERO


# True when nothing solid and no hazard lies on the straight line between two
# points, for a hero's width.
func _open_line(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(int(from.distance_to(to) / 4.0), 1)
	for i: int in steps + 1:
		var point := from.lerp(to, float(i) / steps)
		for side: float in [-8.0, 8.0]:
			var spot := point + Vector2(side, -4)
			if game.room.is_solid_at(spot) or game.room.is_hazard_at(spot):
				return false
	return true
