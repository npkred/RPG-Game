class_name HeroBow
extends Node
## The hero's bow, and where it aims. A child of the hero (player.tscn).
##
## With the mouse, arrows fly exactly towards the pointer, at any angle, in
## top-down and side-view rooms (see direction_to()).
##
## With keys and the gamepad, in top-down rooms the bow aims in eight
## directions: the way the hero walks, diagonals included. Keys are seldom let
## go in the very same moment, so after walking diagonally the diagonal is
## kept for a short moment (Release Grace) when one of its two keys is let go;
## letting go of both keeps it. A gamepad stick near the edge between two
## directions does not flick between them. In side-view rooms arrows fly left
## or right, or diagonally up or down while up or down is held.

const ARROW_SCENE: PackedScene = preload("res://src/entities/projectiles/arrow.tscn")
## Seconds a diagonal is kept after one of its two directions is let go.
const RELEASE_GRACE := 0.1
## How far (in radians) past the edge between two of the eight directions a
## gamepad stick must point before the aim changes.
const STICKY_ANGLE := 0.14
## Where an arrow starts, from the hero's feet. In side-view rooms it flies at
## chest height. In top-down rooms it flies along the ground, where the walls
## are, and is drawn Drawn Height pixels higher, at chest height.
const SIDE_VIEW_START := Vector2(0, -44)
const TOP_DOWN_START := Vector2(0, -8)
const DRAWN_HEIGHT := 34.0
## How far in front of that spot the arrow appears.
const START_GAP := 14.0

var _grace_timer: float = 0.0

@onready var _hero: Player = get_parent() as Player
@onready var _combo: HeroCombo = get_node(^"../Combo") as HeroCombo


## Turns the walking direction (top-down rooms) into the hero's aim, one of
## eight directions, and the way he faces, one of four: a diagonal faces
## left or right, so the side pictures show it.
func follow(direction: Vector2, delta: float) -> void:
	if direction == Vector2.ZERO:
		_grace_timer = 0.0
		return
	var eighth := _nearest_eighth(direction)
	if eighth == _hero.aim:
		_grace_timer = 0.0
		return
	var was_diagonal := _hero.aim.x != 0.0 and _hero.aim.y != 0.0
	var straight := eighth.x == 0.0 or eighth.y == 0.0
	if was_diagonal and straight and _hero.aim.dot(eighth) > 0.5:
		_grace_timer += delta
		if _grace_timer < RELEASE_GRACE:
			return
	_grace_timer = 0.0
	face(eighth)


## Aims the hero at once in the nearest of eight directions, facing left or
## right for a diagonal.
func face(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	var eighth := eighth_of(direction)
	_hero.facing = Vector2(signf(eighth.x), 0.0) if eighth.x != 0.0 else eighth
	_hero.aim = eighth


## The direction the next arrow flies when no direction is given.
func shot_direction() -> Vector2:
	if not _hero.side_view:
		return _hero.aim
	var up_down := 0.0
	if _hero.input_enabled:
		up_down = Input.get_axis(&"move_up", &"move_down")
	var side := signf(_hero.facing.x) if _hero.facing.x != 0.0 else 1.0
	if absf(up_down) < 0.5:
		return Vector2(side, 0.0)
	return Vector2(side, signf(up_down)).normalized()


## The exact direction from where an arrow is seen leaving the bow to a point
## in the room (the mouse pointer), so the arrow flies right through it.
func direction_to(target: Vector2) -> Vector2:
	var start := SIDE_VIEW_START
	if not _hero.side_view:
		start = TOP_DOWN_START - Vector2(0.0, DRAWN_HEIGHT)
	var towards := target - (_hero.global_position + start)
	if towards.length() < 1.0:
		return shot_direction()
	return towards.normalized()


## The one of eight directions nearest to a direction (exact values, so
## Vector2.UP and the like compare equal).
static func eighth_of(direction: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(direction.angle(), PI / 4.0)).round().normalized()


## Shoots one arrow, or three with Rowan's quiver (two more fan out).
func shoot(aim: Vector2) -> void:
	_spawn_arrow(aim)
	if GameState.has_item(Items.QUIVER):
		_spawn_arrow(aim.rotated(Items.QUIVER_SPREAD))
		_spawn_arrow(aim.rotated(-Items.QUIVER_SPREAD))


func _nearest_eighth(direction: Vector2) -> Vector2:
	if absf(direction.angle_to(_hero.aim)) < PI / 8.0 + STICKY_ANGLE:
		return _hero.aim
	return eighth_of(direction)


func _spawn_arrow(aim: Vector2) -> void:
	var arrow := ARROW_SCENE.instantiate() as Arrow
	arrow.direction = aim
	arrow.combo = _combo
	arrow.power = _combo.is_power_shot()
	if GameState.has_item(Items.BOW_UPGRADE):
		arrow.damage *= 2
	if _hero.side_view:
		arrow.position = _hero.position + SIDE_VIEW_START + aim * START_GAP
	else:
		arrow.position = _hero.position + TOP_DOWN_START + aim * START_GAP
		arrow.visual_height = DRAWN_HEIGHT
	_hero.get_parent().add_child(arrow)
