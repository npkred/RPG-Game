class_name CloudShadows
extends Node2D
## The shadows of clouds drifting slowly over an outdoor room by day, so the
## ground looks as if it lies under a real sky. They pass over the ground and
## everything on it, fade away as night falls and under rain clouds (the whole
## sky is grey then). Room adds this node by itself in top-down rooms with
## Outdoors ticked (room.gd).
##
## The picture (assets/sprites/effects/cloud_shadows.png, drawn by
## raw_assets/sprites/make_cloud_shadow_art.py) repeats without a seam.

const CLOUDS: Texture2D = preload("res://assets/sprites/effects/cloud_shadows.png")
## Pixels of the room for each pixel of the picture.
const ZOOM := 2.0
## How fast the clouds drift (pixels a second, to the right and down).
const DRIFT := Vector2(11.0, 4.0)
## The colour of a cloud's shadow, and how dark it is at midday: 0 not at
## all, 1 this colour itself.
const SHADE := Color(0.02, 0.03, 0.12)
const STRENGTH := 0.13
## Drawn this many pixels past each edge of the screen.
const MARGIN := 8.0

## The room's rain, if it has one.
var rain: Rain = null

var _time: float = 0.0
var _strength: float = 0.0


func _ready() -> void:
	# Put over the screen in every frame, so never smoothed between steps.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Over the things in the room; under the fireflies, the rain and the night.
	z_index = 3
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_update()


func _process(delta: float) -> void:
	_time += delta
	_update()


## How dark the cloud shadows are now: 0 not at all.
func strength() -> float:
	return _strength


## How far the clouds have drifted since the hero came in (pixels).
func drifted() -> Vector2:
	return (DRIFT * _time).floor()


func _update() -> void:
	var light := 1.0 - DayNight.darkness()
	if rain != null:
		light *= 1.0 - rain.amount()
	_strength = STRENGTH * light if Settings.shadows else 0.0
	visible = _strength > 0.005
	if visible:
		# Kept over the screen, on whole pixels.
		global_position = get_viewport().get_canvas_transform().affine_inverse().origin.floor()
		queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size + Vector2(MARGIN, MARGIN) * 2.0
	var corner := global_position - Vector2(MARGIN, MARGIN)
	# The piece of the (endless, repeating) picture that lies over the screen.
	var source := Rect2((corner - drifted()) / ZOOM, size / ZOOM)
	draw_texture_rect_region(
		CLOUDS, Rect2(-Vector2(MARGIN, MARGIN), size), source, Color(SHADE, _strength)
	)
