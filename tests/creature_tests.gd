class_name CreatureTests
extends GameTestBase
## Game checks of the creatures themselves: the island creatures
## (raw_assets/sprites/make_shore_creatures_art.py and
## make_isle_creatures_art.py) have frames of the right size and show them as
## they move; and their shots, which the hero's sword can bat back at them.
## tests/smithy_tests.gd extends this script; this one extends
## tests/game_test_base.gd.

const ENEMIES := "res://src/entities/enemies/"
const CRAB_PATH := ENEMIES + "sand_crab.tscn"
const JELLY_PATH := ENEMIES + "jellyfish.tscn"
const GUNNER_PATH := ENEMIES + "corsair_gunner.tscn"
const BAT_PATH := ENEMIES + "cinder_bat.tscn"
const SLIME_PATH := ENEMIES + "ember_slime.tscn"
## The size of one frame of each creature's picture.
const FRAME_SIZES := {
	CRAB_PATH: Vector2(48, 36),
	SLIME_PATH: Vector2(48, 40),
	ENEMIES + "gull.tscn": Vector2(40, 28),
	ENEMIES + "snapjaw.tscn": Vector2(40, 44),
	ENEMIES + "burrowing_vine.tscn": Vector2(52, 60),
	JELLY_PATH: Vector2(28, 40),
	ENEMIES + "shellback.tscn": Vector2(58, 64),
	ENEMIES + "corsair.tscn": Vector2(58, 64),
	BAT_PATH: Vector2(58, 40),
	GUNNER_PATH: Vector2(48, 64),
	ENEMIES + "shade_panther.tscn": Vector2(56, 36),
	ENEMIES + "jungle_toad.tscn": Vector2(40, 32),
}


func test_creatures_animate() -> void:
	await _start_game(SUNHAVEN, &"Start")
	for path: String in FRAME_SIZES:
		var foe := (load(path) as PackedScene).instantiate() as Enemy
		var size: Vector2 = FRAME_SIZES[path]
		var shown := (foe.get_node(^"Sprite") as Sprite2D).get_rect().size
		_check(shown == size, "%s shows frames of %s (%s)" % [path.get_file(), size, shown])
		foe.free()
	var seen := await _frames_seen(CRAB_PATH, Vector2(140, 0), 90)
	_check(seen.size() >= 3, "the crab scuttles through its walk cycle (%s)" % [seen.keys()])
	seen = await _frames_seen(SLIME_PATH, Vector2(-140, 0), 90)
	_check(seen.size() >= 3, "the slime oozes along (%s)" % [seen.keys()])
	seen = await _frames_seen(JELLY_PATH, Vector2(-160, -40), 60)
	_check(seen.size() >= 3, "the jellyfish pulses (%s)" % [seen.keys()])
	seen = await _frames_seen(BAT_PATH, Vector2(0, -150), 60)
	_check(seen.size() >= 3, "the bat flaps its wings (%s)" % [seen.keys()])
	seen = await _frames_seen(GUNNER_PATH, Vector2(150, -20), 150)
	_check(seen.has(Gunner.CAST_FRAME), "the gunner raises its blunderbuss to fire")


# A swing of the sword bats a shot back (src/entities/projectiles/
# enemy_shot.gd): it turns gold, flies back faster, passes the hero by and
# hurts the creature it hits. A spin bats one back too; a shockwave along
# the ground cannot be batted back.
func test_batting_orbs_back() -> void:
	await _start_game(SUNHAVEN, &"Start")
	await _frames(2)
	_remove_enemies()
	GameState.give_item(Items.SWORD)
	_lots_of_hearts()
	var hero := game.player
	hero.global_position = Vector2(560, 400)
	hero.facing = Vector2.RIGHT
	var crab := (load(CRAB_PATH) as PackedScene).instantiate() as Enemy
	crab.max_health = 10
	crab.position = hero.global_position + Vector2(200, 0)
	game.room.add_actor(crab)
	# It stands still, so only the orb can reach it.
	crab.set_physics_process(false)
	await _frames(2)
	var health := GameState.health
	# Low, at the height of the crab's shell.
	var shot := _orb_at(hero.global_position + Vector2(100, -16), Vector2.LEFT)
	var near := func() -> bool: return shot.global_position.x - hero.global_position.x < 64.0
	await _wait_until(near, 60)
	hero.start_attack()
	var batted := func() -> bool: return is_instance_valid(shot) and shot.batted
	_check(await _wait_until(batted, 30), "a swing of the sword bats a shot back")
	if not is_instance_valid(shot):
		await _stop_game()
		return
	_check(shot.direction == Vector2.RIGHT, "back the way it came")
	var sprite := shot.get_node(^"Sprite") as Sprite2D
	var gold := sprite.texture == EnemyShot.BATTED_TEXTURE
	_check(shot.speed > 130.0 and gold, "faster, and golden")
	var hurt := func() -> bool: return crab.health < 10
	_check(await _wait_until(hurt, 90), "it hurts the creature it hits")
	_check(crab.health <= 10 - EnemyShot.BATTED_DAMAGE, "twice as hard as a plain hit")
	await _frames(1)
	_check(not is_instance_valid(shot), "and is gone")
	_check(GameState.health == health, "the batted shot never hurts the hero")
	crab.queue_free()
	await _frames(int(hero.attack_time * 60.0) + 10)
	shot = _orb_at(hero.global_position + Vector2(-40, -30), Vector2.RIGHT)
	await _frames(2)
	hero.spin_attack()
	_check(is_instance_valid(shot) and shot.batted, "a spin attack bats a shot back too")
	var wave := (
		(load("res://src/entities/projectiles/ground_wave.tscn") as PackedScene).instantiate()
	)
	_check(not (wave as EnemyShot).bat_back(), "a shockwave along the ground cannot be batted")
	wave.free()
	await _stop_game()


func _orb_at(spot: Vector2, direction: Vector2) -> EnemyShot:
	var shot := SHOT_SCENE.instantiate() as EnemyShot
	shot.direction = direction
	shot.position = spot
	game.room.add_actor(shot)
	return shot


# Puts the creature of the scene at path near the hero (offset from the
# hero), watches it for that many frames, takes it away again and returns
# the frames of its picture that were shown (as the keys).
func _frames_seen(path: String, offset: Vector2, frames: int) -> Dictionary:
	var foe := (load(path) as PackedScene).instantiate() as Enemy
	foe.position = game.player.position + offset
	game.room.add_actor(foe)
	var sprite := foe.get_node(^"Sprite") as Sprite2D
	var seen := {}
	for i: int in frames:
		await _frames(1)
		if not is_instance_valid(foe):
			break
		seen[sprite.frame] = true
	if is_instance_valid(foe):
		foe.queue_free()
	await _frames(1)
	return seen
