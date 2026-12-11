class_name Ambience
extends Node2D
## Small floating specks that make a room feel alive: fireflies, glowing spores,
## cave dust, embers, ship sparks, falling leaves or gusts of sea wind. A Room adds one when its
## Ambience setting is not NONE. Drawn over the room; nothing can touch them.

enum Kind { NONE, FIREFLIES, SPORES, DUST, EMBERS, SPARKS, LEAVES, WIND }

## One speck for every this many square pixels of the room.
const AREA_PER_SPECK := 5000.0
const MAX_SPECKS := 220

## What floats here.
var kind: Kind = Kind.NONE
## Where the specks float (the room's tiles), in pixels.
var area: Rect2 = Rect2()
## One speck for every this many square pixels (fewer for a bigger number).
var area_per_speck: float = AREA_PER_SPECK

var _time: float = 0.0
var _origins: PackedVector2Array = PackedVector2Array()
var _phases: PackedFloat32Array = PackedFloat32Array()
var _speeds: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	z_index = 5
	var count := mini(int(area.get_area() / area_per_speck), MAX_SPECKS)
	for _i: int in count:
		var x := randf_range(area.position.x, area.end.x)
		var y := randf_range(area.position.y, area.end.y)
		_origins.append(Vector2(x, y))
		_phases.append(randf() * TAU)
		_speeds.append(randf_range(0.6, 1.4))


## How many specks float in the room.
func speck_count() -> int:
	return _origins.size()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i: int in _origins.size():
		var phase := _phases[i]
		var speed := _speeds[i]
		var spot := _origins[i]
		var colour := Color.WHITE
		var glows := true
		var size := Vector2(2, 2)
		match kind:
			Kind.FIREFLIES:
				spot += Vector2(sin(_time * 0.5 * speed + phase) * 18.0, 0.0)
				spot.y += cos(_time * 0.37 * speed + phase * 1.3) * 12.0
				colour = Color(0.85, 1.0, 0.45, maxf(0.0, sin(_time * 1.3 * speed + phase)))
			Kind.SPORES:
				spot = _drift(spot, -7.0 * speed, sin(_time * 0.8 + phase) * 10.0)
				var pink := i % 2 == 0
				colour = Color(1.0, 0.55, 0.9, 0.7) if pink else Color(0.5, 1.0, 0.95, 0.7)
				glows = false
			Kind.DUST:
				spot = _drift(spot, 4.0 * speed, sin(_time * 0.6 + phase) * 6.0)
				colour = Color(0.92, 0.9, 0.82, 0.4)
				glows = false
			Kind.EMBERS:
				spot = _drift(spot, -22.0 * speed, sin(_time * 2.0 + phase) * 5.0)
				var flicker := 0.55 + 0.45 * sin(_time * 9.0 * speed + phase)
				colour = Color(1.0, 0.62, 0.2, flicker)
			Kind.SPARKS:
				spot = _drift(spot, 0.0, 0.0)
				spot.x = area.position.x + fposmod(spot.x + _time * 12.0 * speed, area.size.x)
				var twinkle := maxf(0.0, sin(_time * 3.0 * speed + phase))
				colour = Color(0.45, 1.0, 1.0, twinkle)
			Kind.LEAVES:
				var flutter := sin(_time * 1.1 * speed + phase)
				spot = _drift(spot, 11.0 * speed, flutter * 16.0)
				var autumn := i % 3 == 0
				colour = Color(0.93, 0.6, 0.24, 0.85) if autumn else Color(0.56, 0.84, 0.36, 0.85)
				# A leaf turns as it falls: wide, then tall.
				size = Vector2(3, 2) if flutter > 0.0 else Vector2(2, 3)
				glows = false
			Kind.WIND:
				# Thin streaks blowing across, each one coming and going.
				var across := spot.x - area.position.x + _time * 110.0 * speed
				spot.x = area.position.x + fposmod(across, area.size.x)
				spot.y += sin(_time * 1.5 + phase) * 4.0
				colour = Color(1.0, 1.0, 1.0, 0.4 * maxf(0.0, sin(_time * 0.8 * speed + phase)))
				size = Vector2(roundf(6.0 + 6.0 * speed), 1)
				glows = false
		if colour.a <= 0.02:
			continue
		var corner := spot.round()
		if glows:
			# A faint glow around a bright middle.
			draw_rect(Rect2(corner - Vector2(1, 1), Vector2(4, 4)), Color(colour, colour.a * 0.3))
		draw_rect(Rect2(corner, size), colour)


# Moves a speck down (fall > 0) or up (fall < 0) over time, wrapping around
# inside the area, and sideways by sway.
func _drift(spot: Vector2, fall: float, sway: float) -> Vector2:
	var y := area.position.y + fposmod(spot.y - area.position.y + _time * fall, area.size.y)
	return Vector2(spot.x + sway, y)
