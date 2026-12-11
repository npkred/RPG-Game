class_name DepthTests
extends CombatTests
## Game checks of what makes the flat world look deep: the shadows that
## things cast on the ground (src/effects/sun_shadows.gd), the cloud shadows
## that drift past (src/effects/cloud_shadows.gd), tall things that turn
## see-through while the hero is behind them (src/effects/see_through.gd) and
## thrown creatures that fly in an arc over their shadow (enemy.gd).
## tests/home_tests.gd extends this script; this one extends
## tests/combat_tests.gd.

const SHADOW_ARROW := "res://src/entities/projectiles/arrow.tscn"
const SHADOW_DRONE := "res://src/entities/enemies/alien_drone.tscn"


## Shadows, clouds, see-through trees and the arc of a thrown creature.
func test_depth() -> void:
	_check_sun_path()
	await _start_game(VILLAGE, &"Start")
	var shadows := game.room.get_node_or_null(^"SunShadows") as SunShadows
	var clouds := game.room.get_node_or_null(^"CloudShadows") as CloudShadows
	var veil := game.room.get_node_or_null(^"SeeThrough") as SeeThrough
	var all := shadows != null and clouds != null and veil != null
	_check(all, "an outdoor room has shadows, cloud shadows and see-through trees")
	if not all:
		await _stop_game()
		return
	var actors := game.room.get_node(^"Actors")
	var under := shadows.get_index() == actors.get_index() - 1
	_check(under, "the shadows lie just under the things in the room")
	await _frames(3)
	var drawn := shadows.drawn_count()
	_check(drawn > 5, "the things in sight cast shadows (%d pictures)" % drawn)
	_check_what_casts(shadows)
	await _check_light(shadows, clouds)
	await _check_see_through(veil)
	await _check_thrown_arc()
	await _stop_game()
	# Indoors the light stays the same and no clouds pass; side-view rooms
	# have none of it.
	await _start_game(COTTAGE, &"Door")
	shadows = game.room.get_node_or_null(^"SunShadows") as SunShadows
	var indoors := shadows != null and shadows.cast().is_equal_approx(SunShadows.INDOOR_CAST)
	_check(indoors, "a room indoors has shadows from a light that stays put")
	_check(game.room.get_node_or_null(^"CloudShadows") == null, "no clouds pass indoors")
	await _stop_game()
	await _start_game(WELL, &"Top")
	var none := game.room.get_node_or_null(^"SunShadows") == null
	none = none and game.room.get_node_or_null(^"SeeThrough") == null
	_check(none, "a side-view room has no ground shadows and no see-through things")
	await _stop_game()


# The path of the sun: long shadows in the morning and evening, short ones
# at noon, always away from the upper left (like the walls' own shadows).
func _check_sun_path() -> void:
	var morning := SunShadows.sun_cast(6.0)
	var noon := SunShadows.sun_cast(12.5)
	var evening := SunShadows.sun_cast(19.0)
	var long := morning.length() > noon.length() * 1.5
	long = long and evening.length() > noon.length() * 1.5
	_check(long, "shadows are long in the morning and evening, short at noon")
	var away := true
	for hour: int in 24:
		var cast := SunShadows.sun_cast(float(hour))
		away = away and cast.x > 0.0 and cast.y > 0.0
	_check(away, "the light always comes from the upper left")
	_check(morning.angle() < evening.angle(), "shadows turn through the day")


# What casts a shadow, and the settings of single things.
func _check_what_casts(shadows: SunShadows) -> void:
	var hero := game.player
	_check(SunShadows.casts(hero), "the hero casts a shadow")
	var puff := Sprite2D.new()
	_check(not SunShadows.casts(puff), "a puff of smoke (a bare picture) casts none")
	puff.free()
	var drone := (load(SHADOW_DRONE) as PackedScene).instantiate() as Enemy
	drone.position = hero.position + Vector2(200, -150)
	game.room.add_actor(drone)
	_check(not SunShadows.casts(drone), "the drone draws its own shadow, so it gets none")
	drone.free()
	var house := _find_actor("House")
	var low := house != null and float(house.get_meta(SunShadows.HEIGHT_META, 1.0)) < 1.0
	_check(low, "a house counts as lower than its picture (the roof is seen from above)")
	var arrow := (load(SHADOW_ARROW) as PackedScene).instantiate()
	_check(float(arrow.get_meta(SunShadows.LIFT_META, 0.0)) > 0.0, "an arrow flies over the ground")
	arrow.free()
	# Where a shadow lands: the feet stay put, the head goes where the light
	# throws it, half as far for something that counts half as tall.
	var feet := hero.global_position
	var head := feet + Vector2(0, -60)
	var cast := shadows.cast()
	_check(shadows.shadow_of(feet, feet.y).is_equal_approx(feet), "a shadow starts at the feet")
	var top := shadows.shadow_of(head, feet.y)
	_check(top.is_equal_approx(feet + cast * 60.0), "the head's shadow lies away from the light")
	var half := shadows.shadow_of(head, feet.y, 0.5)
	_check(half.is_equal_approx(feet + cast * 30.0), "something half as tall casts half as far")
	# Lifted off the ground (a hopping coin), the shadow stays on the ground.
	var lifted := shadows.shadow_of(feet + Vector2(0, -10), feet.y)
	_check(lifted.y > feet.y and lifted.x > feet.x, "what is in the air has its shadow apart")


# The light by day, at night and in the rain.
func _check_light(shadows: SunShadows, clouds: CloudShadows) -> void:
	var still := shadows.cast().is_equal_approx(SunShadows.sun_cast(SunShadows.STILL_HOUR))
	still = still and is_equal_approx(shadows.strength(), SunShadows.DAY_STRENGTH)
	_check(still, "while the day stands still the light is a morning's")
	_check(clouds.strength() > 0.0 and clouds.visible, "cloud shadows pass by day")
	var before := clouds.drifted()
	await _frames(30)
	_check(clouds.drifted().x > before.x, "they drift")
	DayNight.enabled = true
	DayNight.wait_until_hour(23.0)
	await _frames(2)
	var moon := shadows.cast().is_equal_approx(SunShadows.MOON_CAST)
	moon = moon and is_equal_approx(shadows.strength(), SunShadows.MOON_STRENGTH)
	_check(moon, "at night the moon casts faint shadows (%.2f)" % shadows.strength())
	_check(not clouds.visible, "no cloud shadows at night")
	DayNight.wait_until_hour(12.5)
	await _frames(2)
	var noon := shadows.cast().is_equal_approx(SunShadows.sun_cast(12.5))
	_check(noon, "at noon the sun casts short ones")
	Weather.start_rain(60.0)
	var faint := func() -> bool: return shadows.strength() < SunShadows.DAY_STRENGTH * 0.8
	_check(await _wait_until(faint, 400), "under rain clouds the shadows fade")
	_check(clouds.strength() < CloudShadows.STRENGTH, "and so do the cloud shadows")
	Weather.stop_rain()
	DayNight.enabled = false
	await _frames(2)
	# SHADOWS: OFF in OPTIONS (for slow computers) takes them all away.
	Settings.shadows = false
	await _frames(2)
	var none := shadows.strength() == 0.0 and not shadows.visible and clouds.strength() == 0.0
	_check(none, "with SHADOWS off there are no shadows and no cloud shadows")
	Settings.shadows = true
	await _frames(2)
	_check(shadows.strength() > 0.0, "and with it on again they come back")
	# Movement is drawn smoothly between the game's steps, so the screen
	# scrolls evenly on any monitor.
	var smooth: bool = ProjectSettings.get_setting("physics/common/physics_interpolation", false)
	_check(smooth and get_tree().physics_interpolation, "movement is drawn smoothly")


# A willow turns see-through while the hero stands behind it, and solid
# again once they step out in front; a sign is too small to hide anyone.
func _check_see_through(veil: SeeThrough) -> void:
	var hero := game.player
	var home := hero.global_position
	var tree := _find_actor("WillowTree7") as Node2D
	var sign := _find_actor("HintSign") as Node2D
	_check(tree != null and sign != null, "the village has a willow and a sign")
	if tree == null or sign == null:
		return
	var leaves := tree.get_node(^"Sprite") as Sprite2D
	var board := sign.get_node(^"Sprite") as Sprite2D
	await _frames(SeeThrough.RESCAN_FRAMES + 2)
	_check(
		veil.tall_count() > 5, "the village's trees and houses are tall (%d)" % veil.tall_count()
	)
	var behind := tree.global_position + Vector2(0, -40)
	_check(SeeThrough.hides(leaves, behind), "a willow hides who stands behind it")
	_check(
		not SeeThrough.hides(leaves, tree.global_position + Vector2(0, 30)), "not who is in front"
	)
	hero.global_position = behind
	await _frames(40)
	var faded := leaves.self_modulate.a
	_check(faded < 0.6, "the willow turns see-through for the hero (%.2f)" % faded)
	hero.global_position = sign.global_position + Vector2(0, -8)
	await _frames(40)
	_check(leaves.self_modulate.a > 0.95, "and solid again when the hero leaves")
	_check(board.self_modulate.a > 0.95, "a sign is too small to hide the hero")
	hero.global_position = home
	await _frames(2)


# A creature thrown by the finisher rises and comes down again.
func _check_thrown_arc() -> void:
	var hero := game.player
	var foe := _combo_foe(FOE_SPOT, 40)
	foe.set_physics_process(true)
	foe.set(&"wander_speed", 0.0)
	foe.set(&"chase_speed", 0.0)
	var picture := foe.get_node(^"Sprite") as Sprite2D
	await _frames(4)
	foe.launch(hero.global_position, 1.2, 0.4)
	await _frames(12)
	var height := -picture.position.y
	_check(height > Enemy.THROW_HEIGHT * 0.6, "a thrown creature flies up (%.0f pixels)" % height)
	await _frames(24)
	_check(is_zero_approx(picture.position.y), "and lands again")
	foe.free()
