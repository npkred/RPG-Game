class_name HeroWalk
extends Node
## Keeps the hero's walking smooth. A child of the hero (player.tscn); the
## hero calls after_move() after every move.
##
## Corner correction: when the hero walks (or jumps) into the corner of a wall
## that only overlaps him by a few pixels, he slides past it instead of
## getting stuck. Top-down: for straight left/right/up/down walking. Side view:
## for jumps that hit the edge of a ceiling, and jumps that just miss a ledge.
##
## Even diagonal steps (top-down rooms): the screen shows the hero on whole
## pixels. Walking diagonally, his across and his down (or up) movement are
## kept in time, so he and the camera step one pixel across and one down
## together, in a smooth line, instead of zig-zagging like a staircase.

## Walking into a wall corner that overlaps the hero by up to this many pixels
## slides him past it.
const CORNER_SLIDE := 11
## How fast that slide is, in pixels per second.
const CORNER_SLIDE_SPEED := 150.0

@onready var _hero: Player = get_parent() as Player


## direction: the direction the controls hold.
func after_move(direction: Vector2, delta: float) -> void:
	_slide_around_corners(direction, delta)
	if not _hero.side_view:
		_keep_diagonal_steps_even()


func _slide_around_corners(direction: Vector2, delta: float) -> void:
	if _hero.get_slide_collision_count() == 0:
		return
	var push := Vector2.ZERO
	if _hero.side_view:
		if _hero.velocity.y < 0.0 and _hero.is_on_ceiling():
			push = Vector2.UP
		elif not _hero.is_on_floor() and _hero.is_on_wall() and direction.x != 0.0:
			push = Vector2(signf(direction.x), 0.0)
	elif absf(direction.x) < 0.2 and direction.y != 0.0:
		push = Vector2(0.0, signf(direction.y))
	elif absf(direction.y) < 0.2 and direction.x != 0.0:
		push = Vector2(signf(direction.x), 0.0)
	var start := _hero.global_transform
	if push == Vector2.ZERO or not _hero.test_move(start, push * 2.0):
		return
	# Side view walls: only step up over a ledge, never down.
	var sideways := Vector2(absf(push.y), absf(push.x))
	var signs: Array[float] = [-1.0, 1.0]
	if _hero.side_view and push.y == 0.0:
		signs = [-1.0]
	for amount: int in range(1, CORNER_SLIDE + 1):
		for side: float in signs:
			var offset := sideways * side * amount
			if _hero.test_move(start, offset):
				continue
			if _hero.test_move(start.translated(offset), push * 2.0):
				continue
			var step := minf(float(amount), CORNER_SLIDE_SPEED * delta)
			_hero.global_position += sideways * side * step
			return


# Moving at the same speed across and up or down, the two parts of the
# position must cross the middle of a pixel in the same frame: the part of a
# pixel past the whole number is made the same for both (or the two add up to
# a whole pixel, when one grows and the other shrinks). Moves the hero by
# less than half a pixel, up or down.
func _keep_diagonal_steps_even() -> void:
	var speed := _hero.velocity
	if speed.length() < 10.0 or absf(absf(speed.x) - absf(speed.y)) > 1.0:
		return
	var across := _hero.global_position.x - floorf(_hero.global_position.x)
	var wanted := across if signf(speed.x) == signf(speed.y) else 1.0 - across
	var shift := wanted - (_hero.global_position.y - floorf(_hero.global_position.y))
	shift -= roundf(shift)
	if absf(shift) > 0.001 and not _hero.test_move(_hero.global_transform, Vector2(0.0, shift)):
		_hero.global_position.y += shift
