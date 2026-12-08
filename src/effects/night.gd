class_name Night
extends Darkness
## Night over an outdoor room (a room with Outdoors ticked). As the day goes by
## (src/core/day_night.gd) the room turns blue and dim at dusk, stays so all
## night and grows light again at dawn. Light stays round the hero (further,
## and warm, with the lantern) and round anything in the "lights" group, like
## the lamps by the house doors and woken waystones (see
## src/effects/darkness.gd). Fireflies come out with the dark. Room adds this
## node by itself.

## How dark the deepest night is: 0 not at all, 1 black.
const DEEPEST := 0.68
## The colour of the night, and of the first of the dusk (and the last of the
## dawn), a warm sunset glow.
const NIGHT_TINT := Color(0.03, 0.05, 0.2)
const DUSK_TINT := Color(0.5, 0.22, 0.12)
## How strongly firelight (the lantern, the lamps by the doors) colours what
## it lights at the darkest of the night.
const FIRE_GLOW := 0.12
## How far the hero sees at night without the lantern, and with it (pixels).
const NIGHT_HERO_RADIUS := 84.0
const NIGHT_LANTERN_RADIUS := 150.0
## Fireflies for every this many square pixels of the room at full night.
const AREA_PER_FIREFLY := 9000.0

## Where the room's tiles are, for the fireflies (pixels).
var area: Rect2 = Rect2()

var _fireflies: Ambience = null


func _ready() -> void:
	# Kept up to date while the game is paused too (a message, the menu).
	process_mode = Node.PROCESS_MODE_ALWAYS
	strength = 0.0
	tint = NIGHT_TINT
	super()
	# Never lifted by braziers: only the morning ends the night.
	_lifting = true
	if area.has_area():
		_fireflies = Ambience.new()
		_fireflies.name = "Fireflies"
		_fireflies.kind = Ambience.Kind.FIREFLIES
		_fireflies.area = area
		_fireflies.area_per_speck = AREA_PER_FIREFLY
		add_sibling.call_deferred(_fireflies)
	_update_night()


func _process(delta: float) -> void:
	_age += delta
	_update_night()


## The fireflies of the night, or null (the tests).
func fireflies() -> Ambience:
	return _fireflies


func _hero_reach() -> float:
	return NIGHT_LANTERN_RADIUS if GameState.has_item(Items.LANTERN) else NIGHT_HERO_RADIUS


func _update_night() -> void:
	var dark := DayNight.darkness()
	strength = dark * DEEPEST
	tint = DUSK_TINT.lerp(NIGHT_TINT, smoothstep(0.15, 0.75, dark))
	if is_instance_valid(_fireflies) and _fireflies.is_inside_tree():
		# Over the night, so that they glow; seen only once it grows dark.
		_fireflies.z_index = RenderingServer.CANVAS_ITEM_Z_MAX
		_fireflies.modulate.a = dark
		_fireflies.visible = dark > 0.0
	_update()
	_material.set_shader_parameter(&"fire_tint", Color(1.0, 0.6, 0.25, FIRE_GLOW * dark))
