class_name Darkness
extends Node2D
## The darkness over a dark room (a room with Dark ticked): everything is
## black except round pools of light round the hero and round anything in
## the "lights" group, such as a lit brazier. The hero's own pool is small,
## and much bigger (and warm, like firelight) with the lantern. Room adds
## this node by itself; the picture comes from
## assets/shaders/darkness.gdshader.
##
## Something that should give light joins the group "lights" and has a
## light_radius property (in pixels). It may also have a light_offset (from
## its position to the middle of the light) and a light_warmth (0 plain light,
## 1 orange firelight), like src/entities/objects/brazier.gd.

const SHADER: Shader = preload("res://assets/shaders/darkness.gdshader")
const MAX_LIGHTS := 16
## How far the hero sees without the lantern, and with it (pixels).
const HERO_RADIUS := 44.0
const LANTERN_RADIUS := 124.0
## The hero's light is round the chest, not the feet.
const HERO_LIGHT_OFFSET := Vector2(0, -28)

## How dark it is: 0 not at all, 1 black.
@export_range(0.0, 1.0) var strength: float = 0.95

var _age: float = 0.0
var _rect: ColorRect = null
var _material: ShaderMaterial = null


func _ready() -> void:
	# Over everything in the room; the HUD and menus are drawn above it.
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	add_child(_rect)
	_update()


func _process(delta: float) -> void:
	_age += delta
	_update()


## How far the hero's light reaches now (pixels).
static func hero_radius() -> float:
	return LANTERN_RADIUS if GameState.has_item(Items.LANTERN) else HERO_RADIUS


## Every pool of light, as (x, y, radius, warmth), x and y in the room's own
## pixels.
func light_spots() -> Array[Vector4]:
	var spots: Array[Vector4] = []
	var flicker := 1.0 + 0.025 * sin(_age * 9.0) + 0.015 * sin(_age * 23.0)
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var hero := node as Node2D
		if hero != null:
			var spot := hero.global_position + HERO_LIGHT_OFFSET
			var warmth := 1.0 if GameState.has_item(Items.LANTERN) else 0.0
			spots.append(Vector4(spot.x, spot.y, hero_radius() * flicker, warmth))
	for node: Node in get_tree().get_nodes_in_group(&"lights"):
		var lamp := node as Node2D
		if lamp == null or spots.size() >= MAX_LIGHTS:
			continue
		var offset: Variant = lamp.get(&"light_offset")
		var warmth: Variant = lamp.get(&"light_warmth")
		var spot := (
			lamp.global_position + (offset as Vector2 if offset is Vector2 else Vector2.ZERO)
		)
		var reach := float(lamp.get(&"light_radius")) * flicker
		spots.append(Vector4(spot.x, spot.y, reach, float(warmth) if warmth is float else 0.0))
	return spots


func _update() -> void:
	# Cover exactly what the camera sees.
	var view := get_viewport_rect().size
	global_position = get_viewport().get_canvas_transform().affine_inverse().origin
	_rect.size = view
	var packed := PackedVector4Array()
	packed.resize(MAX_LIGHTS)
	var spots := light_spots()
	for i: int in spots.size():
		var spot := spots[i]
		packed[i] = Vector4(spot.x - global_position.x, spot.y - global_position.y, spot.z, spot.w)
	_material.set_shader_parameter(&"lights", packed)
	_material.set_shader_parameter(&"light_count", spots.size())
	_material.set_shader_parameter(&"rect_size", view)
	_material.set_shader_parameter(&"shade", Color(0.02, 0.01, 0.05, strength))
