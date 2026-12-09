class_name Lighthouse
extends House
## The lighthouse of Lighthouse Isle: a house whose door leads into the tower
## (src/world/interiors/house_06_lighthouse_side.tscn). Its lamp went dark
## when aliens nested in the tower. Once the great lamp at the top burns
## again (a brazier whose Brazier Id is LIT_FLAG), the glass of the lamp room
## glows, at night it lights the dark round the top of the tower instead of
## the door, and two beams of light sweep round over the sea.

## Set by the great lamp at the top of the tower once it is lit.
const LIT_FLAG := &"lighthouse_lit"
## From the foot of the tower to the middle of the lamp.
const LAMP_SPOT := Vector2(0, -200)
const LAMP_LIGHT_RADIUS := 120.0
const BEAM_COLOR := Color(1.0, 0.95, 0.7, 0.3)
## How far a beam reaches, how wide it spreads (radians to each side) and how
## fast the beams turn (radians a second).
const BEAM_LENGTH := 300.0
const BEAM_SPREAD := 0.16
const BEAM_TURN := 0.8
## Beams sweep round in a flat circle: up and down they reach this much less.
const BEAM_FLATTEN := 0.45

var _age: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _beam: Node2D = $Beam


func _ready() -> void:
	super._ready()
	_beam.draw.connect(_draw_beam)
	# The beams glow over the dark of the night (src/effects/darkness.gd).
	_beam.z_as_relative = false
	_beam.z_index = Darkness.GLOW_Z
	_show_lamp()


func _process(delta: float) -> void:
	_age += delta
	_show_lamp()
	_beam.queue_redraw()


## True once the great lamp at the top of the tower burns again.
static func is_lit() -> bool:
	return GameState.has_flag(LIT_FLAG)


func _show_lamp() -> void:
	var lit := is_lit()
	_sprite.frame = 1 if lit else 0
	if lit:
		light_offset = LAMP_SPOT
		light_radius = LAMP_LIGHT_RADIUS
	_beam.visible = lit and DayNight.darkness() > 0.05


# Two beams, back to back, turning round the lamp; fainter at dusk and dawn.
func _draw_beam() -> void:
	var strength := clampf(DayNight.darkness(), 0.0, 1.0)
	for side: float in [0.0, PI]:
		var angle := _age * BEAM_TURN + side
		var points := PackedVector2Array([LAMP_SPOT])
		for step: int in range(5):
			var a := angle - BEAM_SPREAD + BEAM_SPREAD * 0.5 * step
			points.append(LAMP_SPOT + Vector2(cos(a), sin(a) * BEAM_FLATTEN) * BEAM_LENGTH)
		var color := BEAM_COLOR
		color.a *= strength
		var colors := PackedColorArray([color])
		for step: int in range(5):
			colors.append(Color(color, 0.0))
		_beam.draw_polygon(points, colors)
