class_name CombatTests
extends NightTests
## Game checks of what makes the sword fun to swing
## (src/entities/player/hero_combo.gd): the combo and its finisher, the wall
## slam, the dash strike, the perfect dodge and its counter, the hit streak
## with FURY and its meter in the HUD (src/ui/hud/combo_meter.gd), and the
## loot that hops out and flies to the hero. tests/depth_tests.gd extends this
## script; this one extends tests/night_tests.gd.

const COMBO_FOE_SCENE: PackedScene = preload("res://src/entities/enemies/alien_walker.tscn")
## Where a creature to hit stands, from the hero: in reach of the sword, clear
## of the hero's own body.
const FOE_SPOT := Vector2(36, 0)


## The combo, the finisher and the streak; then the dash and the loot.
func test_sword_combos() -> void:
	await _start_game(VILLAGE, &"Start")
	GameState.give_item(Items.SWORD)
	var hero := game.player
	var combo := hero.get_node_or_null(^"Combo") as HeroCombo
	var meter := game.get_hud().get_node_or_null(^"ComboMeter") as ComboMeter
	_check(combo != null and meter != null, "the hero has a combo and the HUD a streak meter")
	if combo == null or meter == null:
		await _stop_game()
		return
	var foe := _combo_foe(FOE_SPOT, 40)
	await _frames(2)
	_check(meter.shown_text() == "", "no streak is shown before the first hit")
	var taken: Array[int] = []
	var steps: Array[int] = []
	var plain_speed := 1.0
	for _i: int in HeroCombo.STEPS:
		var before := foe.health
		foe.global_position = hero.global_position + FOE_SPOT
		hero.facing = Vector2.RIGHT
		hero.start_attack()
		steps.append(combo.step)
		for _f: int in int(hero.attack_time * 60.0) + 2:
			await _frames(1)
			if not combo.heavy:
				plain_speed = minf(plain_speed, Engine.time_scale)
		taken.append(before - foe.health)
	_check(steps == [0, 1, 2], "three quick swings are the three steps of a combo: %s" % [steps])
	_check(plain_speed == 1.0, "a plain hit never freezes the game (%.2f)" % plain_speed)
	var doubled := taken == [1, 1, HeroCombo.HEAVY_DAMAGE]
	_check(doubled, "the third swing, the finisher, hits twice as hard: %s" % [taken])
	_check(combo.streak == 3, "three hits in a row are a streak of 3 (%d)" % combo.streak)
	await _frames(2)
	_check(meter.shown_text() == "3 HITS", "the HUD shows it: " + meter.shown_text())
	await _frames(int(HeroCombo.COMBO_WINDOW * 60.0) + 6)
	foe.global_position = hero.global_position + FOE_SPOT
	hero.facing = Vector2.RIGHT
	hero.start_attack()
	_check(combo.step == 0 and not combo.heavy, "after a rest a swing starts a new combo")
	await _frames(int(hero.attack_time * 60.0) + 2)
	# A hit gives a little stamina back.
	HeroStats.stamina = 10.0
	combo.on_hit(foe)
	_check(HeroStats.stamina >= 10.0 + HeroCombo.STAMINA_PER_HIT, "a hit gives stamina back")
	# FURY: a long streak makes every blow one harder.
	combo.streak = HeroCombo.FURY_HITS - 1
	_check(combo.damage(1) == 1 and not combo.is_fury(), "a short streak adds no damage")
	combo.on_hit(foe)
	var burning := combo.is_fury() and combo.damage(1) == 1 + HeroCombo.FURY_DAMAGE
	_check(burning, "a streak of %d is FURY: one more damage" % HeroCombo.FURY_HITS)
	_check(combo.pitch() > 1.0, "the hits of a streak ring higher")
	await _frames(2)
	_check(meter.shown_text().contains("FURY"), "the HUD says FURY: " + meter.shown_text())
	# Being hurt ends the streak; a good streak gets a word of praise.
	var ended: Array[int] = []
	combo.streak_ended.connect(func(hits: int) -> void: ended.append(hits))
	hero.take_damage(1, hero.global_position + Vector2(20, 0))
	_check(combo.streak == 0 and ended == [0], "a blow to the hero ends the streak")
	await _frames(70)
	combo.streak = 5
	combo.on_hit(foe)
	await _frames(int(HeroCombo.STREAK_TIME * 60.0) + 4)
	_check(combo.streak == 0 and ended == [0, 6], "the streak ends when no hit follows in time")
	_check(meter.shown_text().begins_with("NICE!"), "with praise: " + meter.shown_text())
	foe.queue_free()
	await _frames(2)
	await _check_finisher_throw()
	await _check_dash_strike_and_dodge()
	await _check_last_blow()
	await _check_loot_flies()
	Engine.time_scale = 1.0
	await _stop_game()


## Health bars over creatures, creatures that wind up before they attack,
## arrows that count in the streak, the sprint after a dash and the plunge.
func test_fighting_moves() -> void:
	await _start_game(VILLAGE, &"Start")
	GameState.give_item(Items.SWORD)
	await _check_health_bar()
	await _check_wind_up()
	await _check_arrow_streak()
	await _check_sprint()
	await _stop_game()
	await _check_plunge()


# A creature's health bar shows once it is hurt (a boss has the big bar at
# the bottom of the screen instead: tests/level_tests.gd).
func _check_health_bar() -> void:
	var hero := game.player
	await _clear_foes()
	var foe := _combo_foe(FOE_SPOT, 5)
	await _frames(2)
	var bar := _health_bar(foe)
	_check(bar != null and not bar.visible, "a creature has a health bar, hidden while unhurt")
	foe.take_hit(1, hero.global_position, &"sword")
	await _frames(2)
	_check(bar != null and bar.visible, "it shows once the creature is hurt")
	var above := bar != null and bar.position.y < foe.head_top().y
	_check(above, "over the creature's head")
	foe.queue_free()
	await _frames(2)


func _health_bar(foe: Enemy) -> FoeHealthBar:
	for child: Node in foe.get_children():
		if child is FoeHealthBar:
			return child as FoeHealthBar
	return null


# A walker close to the hero stops, winds up (crouches, shakes, glows red),
# then leaps at the hero. A blow during the wind-up stops the attack.
func _check_wind_up() -> void:
	var hero := game.player
	await _clear_foes()
	var foe := _combo_foe(Vector2(60, 0), 20, false)
	foe.set_physics_process(true)
	var winds := await _wait_until(func() -> bool: return foe.wind_up > 0.4, 40)
	_check(winds, "a creature close to the hero winds up before it attacks")
	var gap := foe.global_position.distance_to(hero.global_position)
	var leaps := func() -> bool:
		return foe.global_position.distance_to(hero.global_position) < gap - 16.0
	_check(await _wait_until(leaps, 40), "then it leaps at the hero")
	foe.queue_free()
	foe = _combo_foe(Vector2(60, 0), 20, false)
	foe.set_physics_process(true)
	await _wait_until(func() -> bool: return foe.wind_up > 0.3, 40)
	foe.take_hit(1, hero.global_position, &"sword")
	await _frames(1)
	_check(foe.wind_up == 0.0, "a blow during the wind-up breaks it off")
	foe.queue_free()
	await _frames(2)


# Arrows count in the sword's streak; during a long streak an arrow is a power
# shot that hits one harder and flies through every creature in its way.
func _check_arrow_streak() -> void:
	var hero := game.player
	var combo := hero.get_node(^"Combo") as HeroCombo
	await _clear_foes()
	GameState.give_item(Items.BOW)
	combo.streak = 0
	var foe := _combo_foe(Vector2(70, 0), 20)
	await _frames(2)
	hero.shoot_arrow(Vector2.RIGHT)
	var hit := await _wait_until(func() -> bool: return foe.health < 20, 30)
	_check(hit and combo.streak == 1, "an arrow that hits counts in the streak (%d)" % combo.streak)
	var back := _combo_foe(Vector2(110, 0), 20)
	combo.streak = HeroCombo.POWER_STREAK
	await _frames(int(hero.shoot_cooldown * 60.0) + 2)
	var front := foe.health
	hero.shoot_arrow(Vector2.RIGHT)
	var through := await _wait_until(func() -> bool: return back.health < 20, 40)
	_check(through, "a power shot in a long streak flies on into the next creature")
	var harder := front - foe.health == 1 + HeroCombo.POWER_DAMAGE
	_check(harder, "and hits one harder (%d)" % (front - foe.health))
	foe.queue_free()
	back.queue_free()
	await _frames(2)


# A dash starts with a burst of wind; holding the direction after it keeps
# the hero sprinting, faster than walking, until it is let go.
func _check_sprint() -> void:
	var hero := game.player
	var sprint := hero.get_node(^"Sprint") as HeroSprint
	await _clear_foes()
	await _frames(int(hero.dash_cooldown * 60.0) + 4)
	HeroStats.stamina = 100.0
	Input.action_press(&"move_right")
	await _frames(2)
	hero.start_dash()
	await _frames(1)
	var bursts := hero.get_parent().get_children().filter(
		func(n: Node) -> bool: return n is DashBurst
	)
	_check(not bursts.is_empty(), "a dash starts with a burst of wind")
	await _wait_until(func() -> bool: return not hero.is_dashing(), 30)
	await _frames(4)
	_check(sprint.sprinting, "holding the direction after a dash keeps the hero sprinting")
	var speed := hero.velocity.length()
	_check(speed > hero.walk_speed * 1.3, "a sprint is faster than a walk (%.0f)" % speed)
	Input.action_release(&"move_right")
	await _frames(2)
	_check(not sprint.sprinting, "letting go ends the sprint")


# In a side-view room, down and the sword in the air: Hydra plunges, bounces
# off a creature under the blade, and the landing shakes creatures close by.
func _check_plunge() -> void:
	await _start_game(WELL, &"Den")
	var hero := game.player
	var plunge := hero.get_node(^"Plunge") as HeroPlunge
	var combo := hero.get_node(^"Combo") as HeroCombo
	GameState.give_item(Items.SWORD)
	# Open ground on the well's floor, between the springboard and the pots.
	await _clear_foes()
	hero.global_position = Vector2(340, 880)
	await _frames(2)
	await _wait_until(hero.is_on_floor, 120)
	var ground := hero.global_position
	var near := _combo_foe(Vector2(36, 0), 20, false)
	hero.global_position = ground + Vector2(0, -90)
	await _frames(2)
	Input.action_press(&"move_down")
	hero.start_attack()
	Input.action_release(&"move_down")
	_check(plunge.plunging and not hero.is_attacking(), "down and the sword in the air: a plunge")
	_check(hero.velocity.y >= HeroPlunge.FALL_SPEED, "Hydra drops like a stone")
	await _wait_until(func() -> bool: return not plunge.plunging, 60)
	_check(hero.is_on_floor() and near.health == 19, "the landing shakes a creature close by")
	near.queue_free()
	var under := _combo_foe(Vector2.ZERO, 20, false)
	hero.global_position = ground + Vector2(0, -90)
	await _frames(int(hero.attack_time * 60.0) + 2)
	combo.streak = 0
	Input.action_press(&"move_down")
	hero.start_attack()
	Input.action_release(&"move_down")
	var hit := await _wait_until(func() -> bool: return under.health < 20, 60)
	var hard := 20 - under.health == 2 * hero.sword_damage
	_check(
		hit and hard, "the blade hits a creature under it twice as hard (%d)" % (20 - under.health)
	)
	_check(hero.velocity.y < 0.0, "and Hydra bounces off it")
	_check(combo.streak >= 1, "the plunge counts in the streak")
	under.queue_free()
	await _stop_game()


# The finisher throws a creature back further than a plain swing, and one
# thrown into a wall loses one more heart.
func _check_finisher_throw() -> void:
	var hero := game.player
	var combo := hero.get_node(^"Combo") as HeroCombo
	var foe := _combo_foe(FOE_SPOT, 40)
	foe.set_physics_process(true)
	foe.set(&"wander_speed", 0.0)
	foe.set(&"chase_speed", 0.0)
	await _frames(int(HeroCombo.COMBO_WINDOW * 60.0) + 30)
	var plain := await _thrown(foe)
	_check(not combo.heavy and plain > 4.0, "a plain swing pushes a creature back (%.0f)" % plain)
	foe.global_position = hero.global_position + FOE_SPOT
	await _thrown(foe)
	foe.global_position = hero.global_position + FOE_SPOT
	var far := await _thrown(foe)
	_check(far > plain * 1.8, "the finisher throws it much further (%.0f, %.0f)" % [far, plain])
	# A wall right behind the creature.
	foe.global_position = hero.global_position + FOE_SPOT
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(16, 96)
	shape.shape = box
	wall.add_child(shape)
	game.room.add_actor(wall)
	await _frames(int(HeroCombo.COMBO_WINDOW * 60.0) + 30)
	for i: int in HeroCombo.STEPS:
		foe.global_position = hero.global_position + FOE_SPOT
		wall.global_position = foe.global_position + Vector2(40, -8)
		var before := foe.health
		hero.facing = Vector2.RIGHT
		hero.start_attack()
		await _frames(int(hero.attack_time * 60.0) + 2)
		if i == HeroCombo.STEPS - 1:
			var slammed := before - foe.health == HeroCombo.HEAVY_DAMAGE + Enemy.SLAM_DAMAGE
			_check(
				slammed, "thrown into a wall, it loses one more heart (%d)" % (before - foe.health)
			)
	wall.queue_free()
	foe.queue_free()
	await _frames(2)


# How far one swing pushes foe to the right, in pixels.
func _thrown(foe: Enemy) -> float:
	var hero := game.player
	var from := foe.global_position.x
	var furthest := from
	hero.facing = Vector2.RIGHT
	hero.start_attack()
	for _i: int in int(hero.attack_time * 60.0) + 2:
		await _frames(1)
		furthest = maxf(furthest, foe.global_position.x)
	return furthest - from


# A swing right after a dash is a dash strike; a dash through a creature
# that would have hurt is a perfect dodge, and the next blow a counter.
func _check_dash_strike_and_dodge() -> void:
	var hero := game.player
	var combo := hero.get_node(^"Combo") as HeroCombo
	await _clear_foes()
	await _frames(int(HeroCombo.COMBO_WINDOW * 60.0) + 30)
	hero.facing = Vector2.RIGHT
	hero.start_dash()
	await _wait_until(func() -> bool: return not hero.is_dashing(), 30)
	hero.start_attack()
	_check(combo.heavy, "a swing right after a dash is a dash strike, as heavy as a finisher")
	await _frames(int(hero.attack_time * 60.0) + 30)
	# The sword button during the dash asks for it too.
	hero.facing = Vector2.RIGHT
	hero.start_dash()
	await _frames(2)
	Input.action_press(&"attack")
	await _frames(2)
	Input.action_release(&"attack")
	await _wait_until(func() -> bool: return not hero.is_dashing(), 30)
	await _frames(2)
	_check(hero.is_attacking() and combo.heavy, "the sword button during a dash strikes after it")
	await _frames(int(hero.attack_time * 60.0) + 60)
	hero.start_attack()
	_check(not combo.heavy, "long after a dash a swing is a plain one")
	await _frames(int(hero.attack_time * 60.0) + 60)
	# The perfect dodge.
	var foe := _combo_foe(Vector2(40, 0), 40, false)
	await _frames(2)
	var health := GameState.health
	HeroStats.stamina = 40.0
	hero.facing = Vector2.RIGHT
	hero.start_dash()
	var dodged := await _wait_until(combo.is_counter_ready, 20)
	_check(dodged, "a dash through a creature is a perfect dodge")
	var slow := is_equal_approx(Engine.time_scale, HeroCombo.SLOW)
	_check(slow, "the world slows for a moment (%.2f)" % Engine.time_scale)
	_check(HeroStats.stamina >= 40.0 + HeroStats.DASH_COST, "and the dash's stamina comes back")
	await _wait_until(func() -> bool: return not hero.is_dashing(), 60)
	foe.collision_layer = 1
	_check(GameState.health == health, "the dash itself kept the hero safe")
	await _wait_until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0), 120)
	_check(is_equal_approx(Engine.time_scale, 1.0), "then the world runs at its own speed again")
	foe.global_position = hero.global_position + FOE_SPOT
	await _frames(int(HeroCombo.DASH_STRIKE_GRACE * 60.0) + 4)
	var before := foe.health
	hero.facing = Vector2.RIGHT
	hero.start_attack()
	await _frames(int(hero.attack_time * 60.0) + 2)
	var countered := before - foe.health == HeroCombo.COUNTER_DAMAGE
	_check(countered, "the next blow is a counter, twice as hard (%d)" % (before - foe.health))
	_check(not combo.is_counter_ready(), "only that one blow")
	foe.queue_free()
	await _frames(2)


# The last creature of a fight, beaten in a streak: the world slows.
func _check_last_blow() -> void:
	var hero := game.player
	var combo := hero.get_node(^"Combo") as HeroCombo
	await _frames(int(HeroCombo.SLOW_REST * 60.0) + 10)
	await _clear_foes()
	# With another creature near, a beaten one is not the last.
	var other := _combo_foe(Vector2(-80, 0), 5)
	var foe := _combo_foe(FOE_SPOT, 1)
	await _frames(2)
	var is_slow := func() -> bool: return is_equal_approx(Engine.time_scale, HeroCombo.SLOW)
	combo.streak = HeroCombo.LAST_BLOW_STREAK
	hero.facing = Vector2.RIGHT
	hero.start_attack()
	_check(not await _wait_until(is_slow, 30), "a creature beaten in a fight falls at once")
	other.queue_free()
	foe = _combo_foe(FOE_SPOT, 1)
	await _frames(30)
	combo.streak = HeroCombo.LAST_BLOW_STREAK
	hero.facing = Vector2.RIGHT
	hero.start_attack()
	_check(await _wait_until(is_slow, 30), "the last creature of a fight falls in slow motion")
	await _wait_until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0), 120)
	_check(is_equal_approx(Engine.time_scale, 1.0), "for a moment only")


# A dropped coin hops out; a heart near the hero flies to them, one far away
# stays; coins picked up one after another ring higher.
func _check_loot_flies() -> void:
	var hero := game.player
	var hop := CoinPickup.hop_height(CoinPickup.HOP_TIME * 0.5, 10.0)
	_check(hop > 0.0, "a dropped coin hops out of what left it")
	_check(
		CoinPickup.hop_height(CoinPickup.HOP_TIME * 0.5, 0.0) == 0.0,
		"a coin that lies there does not hop"
	)
	var first := CoinPickup.chain_pitch()
	var second := CoinPickup.chain_pitch()
	_check(second > first, "coins picked up one after another ring higher")
	GameState.damage(1)
	var health := GameState.health
	var near := Loot.HEART_SCENE.instantiate() as HeartPickup
	near.position = hero.position + Vector2(40, -8)
	game.room.add_actor(near)
	var far := Loot.HEART_SCENE.instantiate() as HeartPickup
	far.position = hero.position + Vector2(120, -8)
	game.room.add_actor(far)
	var near_id := near.get_instance_id()
	var got := await _wait_until(func() -> bool: return not is_instance_id_valid(near_id), 90)
	_check(got and GameState.health == health + 1, "a heart near the hero flies to them")
	_check(is_instance_valid(far), "a heart far away stays where it is")
	if is_instance_valid(far):
		far.queue_free()


# Takes away every creature left from the checks before (or living in the
# room), so only the ones a check makes are near the hero.
func _clear_foes() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.queue_free()
	await _frames(2)


# A creature that stands still at offset from the hero. harmless: the hero's
# body does not feel it (it is on the walls' layer, which the sword hits too).
func _combo_foe(offset: Vector2, hearts: int, harmless: bool = true) -> Enemy:
	var foe := COMBO_FOE_SCENE.instantiate() as Enemy
	foe.max_health = hearts
	foe.heart_drop_chance = 0.0
	foe.coin_drop_chance = 0.0
	foe.can_be_elite = false
	if harmless:
		foe.collision_layer = 1
	foe.position = game.player.position + offset
	game.room.add_actor(foe)
	foe.set_physics_process(false)
	return foe
