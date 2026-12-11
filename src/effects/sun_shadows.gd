class_name SunShadows
extends Node2D
## The shadows that everything standing in a top-down room casts on the
## ground: the hero, creatures, villagers, trees, houses, pots, coins, arrows.
## Each shadow is the thing's own picture laid flat on the ground, dark and
## slanted away from the light, so a tall tree throws a long shadow and a
## coin that hops leaves its shadow below it. Room adds this node by itself,
## just under the "Actors" (room.gd); side-view rooms have none. Where two
## shadows overlap the ground is no darker than under one
## (assets/shaders/ground_shadow.gdshader).
##
## Outdoors the light is the sun: shadows are long and point to the right in
## the morning, are shortest at noon and grow long again towards the evening
## (src/core/day_night.gd). At night the moon casts faint ones, and under
## rain clouds they nearly fade away. Indoors the light stays the same.
##
## What casts a shadow: every body and area among the room's Actors (so not
## puffs of smoke and other effects). To change one thing's shadow, select
## its top node in the editor and use the Inspector:
## - Node > Groups > "no_shadow": it casts none (flat things like a rug, or
##   a creature that draws its own).
## - Metadata > "shadow_height" (a number): how tall it counts, 1 is the
##   height of its picture. A house's picture also shows its roof from above,
##   so houses use less.
## - Metadata > "shadow_lift" (a number): how many pixels it floats over the
##   ground, for things that fly (an arrow, a bat).

## How dark the shadows are: 0 not at all, 1 black. By day, under the moon
## and indoors.
const DAY_STRENGTH := 0.36
const MOON_STRENGTH := 0.16
const INDOOR_STRENGTH := 0.26
## How much of them is left under rain clouds.
const RAIN_LEFT := 0.3
## The hours the sun rises and sets at.
const SUNRISE := 5.0
const SUNSET := 20.0
## How long the shadow of something one pixel high is at sunrise and sunset,
## and at noon.
const LONG := 1.0
const SHORT := 0.5
## Where shadows point in the morning and in the evening: degrees turned from
## "to the right" towards "down the screen".
const MORNING_ANGLE := 28.0
const EVENING_ANGLE := 58.0
## The shadow of something one pixel high under the moon and indoors (pixels
## to the right, pixels down the screen).
const MOON_CAST := Vector2(0.42, 0.34)
const INDOOR_CAST := Vector2(0.3, 0.2)
## The hour the light is taken from while the day stands still (the tests and
## the screenshot maker turn DayNight off).
const STILL_HOUR := 9.0
const SHADER: Shader = preload("res://assets/shaders/ground_shadow.gdshader")
const SKIP_GROUP := &"no_shadow"
const HEIGHT_META := &"shadow_height"
const LIFT_META := &"shadow_lift"
## Things further than this from the middle of the screen are left out
## (pixels: half the screen and room for a long shadow).
const REACH := Vector2(600.0, 440.0)
## Every this many frames the pictures of each thing are looked up again.
const RESCAN_FRAMES := 20
## A thing that moved further than this (pixels) in one step jumped there:
## its shadow is not smoothed.
const JUMP := 48.0

## The node whose children cast shadows (the room's "Actors").
var actors: Node = null
## On: the room is under the open sky.
var outdoors: bool = false
## The room's rain, if it has one.
var rain: Rain = null

var _material: ShaderMaterial
var _strength: float = 0.0
## Each thing's pictures, by the thing's instance id.
var _pictures: Dictionary[int, Array] = {}
var _frames_to_rescan: int = 0
var _cast: Vector2 = INDOOR_CAST
var _drawn: int = 0
## Where each thing stood after the last two steps of the game, by instance
## id: the game draws things smoothly between its steps (physics
## interpolation), and their shadows follow them the same way.
var _was: Dictionary[int, Vector2] = {}
var _now: Dictionary[int, Vector2] = {}


## The shadow of something one pixel high at this hour of the day (pixels to
## the right, pixels down the screen).
static func sun_cast(hour: float) -> Vector2:
	var day := clampf(inverse_lerp(SUNRISE, SUNSET, hour), 0.0, 1.0)
	var length := lerpf(LONG, SHORT, sin(day * PI))
	return Vector2.from_angle(deg_to_rad(lerpf(MORNING_ANGLE, EVENING_ANGLE, day))) * length


## True if this child of the Actors casts a shadow.
static func casts(thing: Node) -> bool:
	return thing is CollisionObject2D and not thing.is_in_group(SKIP_GROUP)


func _ready() -> void:
	# Kept right while the game is paused too (the sun stands still then).
	process_mode = Node.PROCESS_MODE_ALWAYS
	# After every thing has moved in a step of the game.
	process_physics_priority = 100
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	_update_light()


func _process(_delta: float) -> void:
	_update_light()
	if not visible:
		return
	_frames_to_rescan -= 1
	if _frames_to_rescan <= 0:
		_frames_to_rescan = RESCAN_FRAMES
		_pictures.clear()
	queue_redraw()


func _physics_process(_delta: float) -> void:
	_was = _now
	_now = {}
	if actors == null or not visible or get_tree().paused:
		return
	for thing: Node in actors.get_children():
		var body := thing as Node2D
		if body != null and casts(body):
			_now[body.get_instance_id()] = body.global_position


## The shadow of something one pixel high in this room now (pixels to the
## right, pixels down the screen).
func cast() -> Vector2:
	return _cast


## How dark the shadows are now: 0 not at all, 1 black.
func strength() -> float:
	return _strength if visible else 0.0


## How many pictures cast a shadow in the last frame drawn (for the tests).
func drawn_count() -> int:
	return _drawn


## Where the shadow of a point lands: the point is at spot (in the room) and
## belongs to something that stands on the ground at the height ground_y.
func shadow_of(spot: Vector2, ground_y: float, tall: float = 1.0) -> Vector2:
	return _flat(ground_y, tall) * spot


func _update_light() -> void:
	var dark := INDOOR_STRENGTH
	_cast = INDOOR_CAST
	if outdoors:
		var night := DayNight.darkness()
		var hour := DayNight.hour() if DayNight.enabled else STILL_HOUR
		_cast = sun_cast(hour).lerp(MOON_CAST, night)
		dark = lerpf(DAY_STRENGTH, MOON_STRENGTH, night)
		if rain != null:
			dark *= lerpf(1.0, RAIN_LEFT, rain.amount())
	_strength = dark if Settings.shadows else 0.0
	_material.set_shader_parameter(&"strength", dark)
	visible = _strength > 0.01


## Lays things flat: turns a spot in the room into the spot of its shadow.
func _flat(ground_y: float, tall: float) -> Transform2D:
	var slant := _cast * tall
	return Transform2D(
		Vector2(1.0, 0.0), -slant, Vector2(ground_y * slant.x, ground_y * (1.0 + slant.y))
	)


func _draw() -> void:
	_drawn = 0
	if actors == null:
		return
	var here := get_viewport().get_canvas_transform().affine_inverse()
	var middle := here * (get_viewport_rect().size * 0.5)
	var to_room := global_transform.affine_inverse()
	for thing: Node in actors.get_children():
		var body := thing as Node2D
		if body == null or not body.visible or not casts(body):
			continue
		var spot := body.global_position
		if absf(spot.x - middle.x) > REACH.x or absf(spot.y - middle.y) > REACH.y:
			continue
		if body.has_method(&"is_wading") and body.call(&"is_wading") == true:
			continue
		var tall := float(body.get_meta(HEIGHT_META, 1.0))
		var shift := _smoothing(body)
		var ground_y := spot.y + shift.y + float(body.get_meta(LIFT_META, 0.0))
		# A picture may have been freed since it was looked up (the item
		# shown over an opened chest), so each is checked before it is used.
		for entry: Variant in _pictures_of(body):
			if not is_instance_valid(entry):
				continue
			var picture := entry as Node2D
			if picture.is_visible_in_tree():
				_draw_picture(picture, ground_y, tall, to_room, shift)


# How far from where it stands the thing is drawn now: between its last two
# steps, like the game draws it.
func _smoothing(body: Node2D) -> Vector2:
	if not get_tree().physics_interpolation or get_tree().paused:
		return Vector2.ZERO
	var id := body.get_instance_id()
	if not _was.has(id) or not _now.has(id) or _now[id] != body.global_position:
		return Vector2.ZERO
	var before: Vector2 = _was[id]
	var after: Vector2 = _now[id]
	if before.distance_to(after) > JUMP:
		return Vector2.ZERO
	return before.lerp(after, Engine.get_physics_interpolation_fraction()) - after


## The Sprite2D and AnimatedSprite2D nodes of a thing.
func _pictures_of(body: Node2D) -> Array:
	var id := body.get_instance_id()
	if not _pictures.has(id):
		var found: Array[Node2D] = []
		_find_pictures(body, found)
		_pictures[id] = found
	return _pictures[id]


func _find_pictures(node: Node, found: Array[Node2D]) -> void:
	for child: Node in node.get_children():
		var item := child as Node2D
		if item == null or item.top_level or item.is_in_group(SKIP_GROUP):
			continue
		if item is Sprite2D or item is AnimatedSprite2D:
			found.append(item)
		_find_pictures(item, found)


func _draw_picture(
	picture: Node2D, ground_y: float, tall: float, to_room: Transform2D, shift: Vector2
) -> void:
	var texture: Texture2D = null
	var source := Rect2()
	var box := Rect2()
	var flip := Vector2.ONE
	var sprite := picture as Sprite2D
	var animated := picture as AnimatedSprite2D
	if sprite != null and sprite.texture != null:
		texture = sprite.texture
		box = sprite.get_rect()
		var sheet := Rect2(Vector2.ZERO, texture.get_size())
		if sprite.region_enabled:
			sheet = sprite.region_rect
		var size := sheet.size / Vector2(sprite.hframes, sprite.vframes)
		source = Rect2(sheet.position + Vector2(sprite.frame_coords) * size, size)
		flip = Vector2(-1.0 if sprite.flip_h else 1.0, -1.0 if sprite.flip_v else 1.0)
	elif animated != null and animated.sprite_frames != null:
		var frames := animated.sprite_frames
		if frames.has_animation(animated.animation):
			texture = frames.get_frame_texture(animated.animation, animated.frame)
		if texture != null:
			var size := texture.get_size()
			var corner := animated.offset - (size * 0.5 if animated.centered else Vector2.ZERO)
			box = Rect2(corner, size)
			source = Rect2(Vector2.ZERO, size)
			flip = Vector2(-1.0 if animated.flip_h else 1.0, -1.0 if animated.flip_v else 1.0)
	if texture == null:
		return
	# A picture that reaches below the thing's feet (a bed seen from above,
	# drawn round its middle) stands on its own lower edge.
	var place := Transform2D(0.0, shift) * picture.global_transform
	var ground := maxf(ground_y, (place * box).end.y)
	# A picture that fades (a creature melting away) takes its shadow with it.
	# (Not self_modulate: a tree the hero stands behind keeps its shadow.)
	var solid := picture.modulate.a
	draw_set_transform_matrix(to_room * _flat(ground, tall) * place)
	draw_texture_rect_region(
		texture, Rect2(box.position, box.size * flip), source, Color(0.0, 0.0, 0.0, solid)
	)
	_drawn += 1
