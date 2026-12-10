class_name SeeThrough
extends Node
## Tall things (trees, houses, big rocks, the lighthouse) turn see-through
## while the hero stands behind them, so the hero is never lost from sight and
## the world looks as if it has a front and a back. Room adds this node by
## itself in top-down rooms (room.gd).
##
## What counts: a StaticBody2D among the room's Actors whose "Sprite" picture
## is at least MIN_HEIGHT pixels tall. The hero is behind it while their feet
## are further up the screen than its own and their chest is inside its
## picture.

## Pictures at least this tall (pixels) can hide the hero.
const MIN_HEIGHT := 90.0
## How solid a thing is while the hero is behind it: 0 gone, 1 solid.
const FADED := 0.45
## How fast it fades and comes back (a whole fade takes 1 / this seconds).
const FADE_SPEED := 4.0
## The spot of the hero that must be covered, measured from their feet.
const HERO_CHEST := Vector2(0.0, -36.0)
## The edge of a picture that does not count (pixels): mostly empty.
const INSET := 8.0
## Every this many frames the tall things are looked up again.
const RESCAN_FRAMES := 30

## The node whose children can hide the hero (the room's "Actors").
var actors: Node = null

var _tall: Array[Sprite2D] = []
var _frames_to_rescan: int = 0


## True if this picture hides someone whose feet are at feet (in the room).
static func hides(picture: Sprite2D, feet: Vector2) -> bool:
	var thing := picture.get_parent() as Node2D
	if thing == null or feet.y >= thing.global_position.y:
		return false
	var box := (picture.global_transform * picture.get_rect()).grow(-INSET)
	return box.has_point(feet + HERO_CHEST)


func _process(delta: float) -> void:
	_frames_to_rescan -= 1
	if _frames_to_rescan <= 0:
		_frames_to_rescan = RESCAN_FRAMES
		_find_tall()
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	for picture: Sprite2D in _tall:
		if not is_instance_valid(picture):
			continue
		var behind := hero != null and picture.visible and hides(picture, hero.global_position)
		picture.self_modulate.a = move_toward(
			picture.self_modulate.a, FADED if behind else 1.0, FADE_SPEED * delta
		)


## How many tall things there are (for the tests).
func tall_count() -> int:
	return _tall.size()


func _find_tall() -> void:
	_tall.clear()
	if actors == null:
		return
	for thing: Node in actors.get_children():
		if not thing is StaticBody2D:
			continue
		var picture := thing.get_node_or_null(^"Sprite") as Sprite2D
		if picture == null or picture.texture == null:
			continue
		if picture.get_rect().size.y * absf(picture.global_scale.y) >= MIN_HEIGHT:
			_tall.append(picture)
