class_name CreatureTests
extends GameTestBase
## Game checks of the creatures themselves: the five first creatures, drawn
## again in detail (raw_assets/sprites/make_original_enemies_art.py), have
## frames of the right size and show them as they move.
## tests/side_area_tests.gd extends this script; this one extends
## tests/game_test_base.gd.

const WALKER_PATH := "res://src/entities/enemies/alien_walker.tscn"
const WISP_PATH := "res://src/entities/enemies/wisp.tscn"
const MAGE_PATH := "res://src/entities/enemies/ghost_mage.tscn"
const BAT_PATH := "res://src/entities/enemies/blood_bat.tscn"
const BRUTE_PATH := "res://src/entities/bosses/horned_brute.tscn"
## The size of one frame of each of the five pictures.
const FRAME_SIZES := {
	WALKER_PATH: Vector2(48, 64),
	WISP_PATH: Vector2(28, 40),
	MAGE_PATH: Vector2(48, 64),
	BAT_PATH: Vector2(58, 40),
	BRUTE_PATH: Vector2(80, 96),
}


func test_creatures_animate() -> void:
	await _start_game(VILLAGE, &"Start")
	for path: String in FRAME_SIZES:
		var foe := (load(path) as PackedScene).instantiate() as Enemy
		var size: Vector2 = FRAME_SIZES[path]
		var shown := (foe.get_node(^"Sprite") as Sprite2D).get_rect().size
		_check(shown == size, "%s shows frames of %s (%s)" % [path.get_file(), size, shown])
		foe.free()
	var seen := await _frames_seen(WALKER_PATH, Vector2(140, 0), 90)
	_check(seen.size() >= 3, "the walker steps through its walk cycle (%s)" % [seen.keys()])
	seen = await _frames_seen(WISP_PATH, Vector2(-160, -40), 60)
	_check(seen.size() >= 3, "the wisp's flame flickers (%s)" % [seen.keys()])
	seen = await _frames_seen(BAT_PATH, Vector2(0, -150), 60)
	_check(seen.size() >= 3, "the bat flaps its wings (%s)" % [seen.keys()])
	seen = await _frames_seen(MAGE_PATH, Vector2(150, -20), 150)
	_check(seen.has(GhostMage.CAST_FRAME), "the ghost mage raises its hand to cast")
	seen = await _frames_seen(BRUTE_PATH, Vector2(-250, 0), 170)
	var walks := seen.has(0) and seen.has(1)
	_check(walks and seen.has(HornedBrute.HEAD_DOWN_FRAME), "the brute walks, then lowers its head")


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
