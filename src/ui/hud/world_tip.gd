class_name WorldTip
extends Node2D
## A tip over a thing in the room, like the ones of the HERO screen: a box
## with its picture, its name and a few words about it (src/ui/menus/info_tip.gd).
## It shows while the hero stands near the thing, or while the mouse points at
## it, and hides while the game is paused or a message is on screen.
##
## Pointing the mouse at the HUD's hearts, counters, bars and item slots
## shows their tips too (src/ui/hud/hud_tips.gd).
##
## Things with a tip join the "tip_spots" group and have two functions:
## tip_area() -> Rect2, where they are in the room, and world_tip() ->
## Dictionary, the tip (see src/ui/menus/screen_page.gd). The shop items
## (src/entities/objects/shop_item.gd) have one. A hidden thing has no tip.
## The HUD (src/ui/hud/hud.gd) makes one; it is laid out on the HUD's
## 320 x 180 grid.

## Things with a tip are in this group.
const GROUP := &"tip_spots"
## The hero must stand this close (room pixels) to the middle of a thing.
const NEAR := 64.0

## True once the mouse has moved: from then on, pointing at a thing shows its
## tip too.
var _mouse_used: bool = false
var _tip := InfoTip.new()
var _spot: Node2D = null
var _shown_tip: Dictionary = {}
var _shown_area := Rect2()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tip.above_first = true
	add_child(_tip)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_used = true


func _process(_delta: float) -> void:
	var choice := _choose()
	_spot = choice.get("spot", null) as Node2D
	if choice.is_empty():
		_shown_tip = {}
		_tip.hide_tip()
		return
	var tip: Dictionary = choice["tip"]
	var area: Rect2 = choice["area"]
	if tip == _shown_tip and area == _shown_area and _tip.visible:
		return
	_shown_tip = tip
	_shown_area = area
	# Over a thing in the room when there is room; under the HUD's spots.
	_tip.above_first = _spot != null
	_tip.show_tip(area, tip)


## The words of the tip on screen now (see InfoTip.shown_text()), or "".
func shown_text() -> String:
	return _tip.shown_text()


## The thing whose tip shows now, or null.
func get_spot() -> Node2D:
	return _spot if _tip.visible else null


## The thing with a tip shown in the room at this point (room pixels), or
## null.
func spot_under(point: Vector2) -> Node2D:
	for spot: Node2D in _spots():
		if (spot.call("tip_area") as Rect2).has_point(point):
			return spot
	return null


## The thing with a tip shown nearest to this point (room pixels) and closer
## than NEAR, or null.
func spot_near(point: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance := NEAR
	for spot: Node2D in _spots():
		var distance := point.distance_to((spot.call("tip_area") as Rect2).get_center())
		if distance < best_distance:
			best = spot
			best_distance = distance
	return best


# What to tell about: the spot of the HUD or the thing in the room under the
# mouse, else the nearest thing the hero stands near. A Dictionary with
# "area" (on the HUD's grid), "tip" and, for a thing in the room, "spot";
# empty while paused, while a message shows, or with nothing to tell about.
func _choose() -> Dictionary:
	var hud := get_parent() as Hud
	var hero := get_tree().get_first_node_in_group(&"player") as Node2D
	if get_tree().paused or hero == null or hud == null or hud.current_message() != "":
		return {}
	var spot: Node2D = null
	if _mouse_used:
		var mouse := get_viewport().get_mouse_position()
		var on_hud := HudTips.spot_at(hud, mouse / 2.0)
		if not on_hud.is_empty():
			return on_hud
		spot = spot_under(get_viewport().get_canvas_transform().affine_inverse() * mouse)
	if spot == null:
		spot = spot_near(hero.global_position)
	if spot == null:
		return {}
	return {"spot": spot, "tip": spot.call("world_tip"), "area": _on_grid(spot.call("tip_area"))}


# The things with a tip that are shown now.
func _spots() -> Array[Node2D]:
	var list: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node is Node2D and (node as Node2D).is_visible_in_tree():
			list.append(node as Node2D)
	return list


# A box in the room, on the HUD's grid (half the screen's pixels).
func _on_grid(area: Rect2) -> Rect2:
	var on_screen := get_viewport().get_canvas_transform() * area
	return Rect2(on_screen.position / 2.0, on_screen.size / 2.0)
