class_name Night
extends Darkness
## Night over an outdoor room (a room with Outdoors ticked). As the day goes by
## (src/core/day_night.gd) the room turns blue and dim at dusk, stays so all
## night and grows light again at dawn. Light stays round the hero (further,
## and warm, with the lantern) and round anything in the "lights" group, like
## the lamps by the house doors and woken waystones (see
## src/effects/darkness.gd). Fireflies come out with the dark, crickets chirp
## (hushed by a shower) and now and then an owl hoots. Room adds this node by
## itself.
##
## At night a soft night tune (NIGHT_MUSIC, made by
## raw_assets/audio/synth/make_music.py) takes over from the room's own
## music, and the room's music comes back at dawn. A boss fight, the
## Champion's Trial and the like keep their own music.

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
## How loud the crickets are at the darkest of the night (dB), and how much
## of that is left during a shower.
const CRICKETS_DB := -13.0
const CRICKETS_IN_RAIN := 0.25
## The crickets sound fades in and out over this many seconds at each end, so
## the next one starts this long before the last one ends.
const CRICKETS_OVERLAP := 0.9
## Seconds between two owl hoots at night, at least and at most.
const HOOT_GAP := Vector2(18.0, 40.0)
const HOOT_DB := -6.0
## Played instead of the room's music at night.
const NIGHT_MUSIC: AudioStream = preload("res://assets/audio/music/night_theme.ogg")
## Seconds the room's music takes to fade into the night tune, and back.
const NIGHT_MUSIC_FADE := 4.0

## Where the room's tiles are, for the fireflies (pixels).
var area: Rect2 = Rect2()

var _fireflies: Ambience = null
var _crickets: Array[AudioStreamPlayer] = []
var _next_crickets: int = 0
var _crickets_in: float = 0.0
var _hoot_in: float = 0.0


## The music for this room now: its own, or the night tune outdoors at night.
static func music_for(room: Room) -> AudioStream:
	if room.music != null and room.outdoors and DayNight.is_night():
		return NIGHT_MUSIC
	return room.music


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
	for _i: int in 2:
		var player := AudioStreamPlayer.new()
		player.stream = Sound.get_sound(&"crickets")
		player.bus = Sound.SOUNDS_BUS
		add_child(player)
		_crickets.append(player)
	_hoot_in = randf_range(HOOT_GAP.x, HOOT_GAP.y) * 0.5
	_update_night()


func _process(delta: float) -> void:
	_age += delta
	_update_night()
	_update_sounds(delta)
	_update_music()


## The fireflies of the night, or null (the tests).
func fireflies() -> Ambience:
	return _fireflies


## True while the crickets can be heard (the tests).
func crickets_heard() -> bool:
	return _crickets.any(func(player: AudioStreamPlayer) -> bool: return player.playing)


func _hero_reach() -> float:
	return NIGHT_LANTERN_RADIUS if GameState.has_item(Items.LANTERN) else NIGHT_HERO_RADIUS


func _update_night() -> void:
	var dark := DayNight.darkness()
	strength = dark * DEEPEST
	tint = DUSK_TINT.lerp(NIGHT_TINT, smoothstep(0.15, 0.75, dark))
	if is_instance_valid(_fireflies) and _fireflies.is_inside_tree():
		# Over the night, so that they glow; seen only once it grows dark.
		_fireflies.z_index = GLOW_Z
		_fireflies.modulate.a = dark
		_fireflies.visible = dark > 0.0
	_update()
	_material.set_shader_parameter(&"fire_tint", Color(1.0, 0.6, 0.25, FIRE_GLOW * dark))


# Crickets as loud as it is dark (hushed by a shower), and an owl now and
# then at night while the world goes on.
func _update_sounds(delta: float) -> void:
	var loud := DayNight.darkness() * (CRICKETS_IN_RAIN if Weather.is_raining() else 1.0)
	if loud <= 0.01:
		for player: AudioStreamPlayer in _crickets:
			player.stop()
		_crickets_in = 0.0
		return
	for player: AudioStreamPlayer in _crickets:
		player.volume_db = CRICKETS_DB + linear_to_db(loud)
	_crickets_in -= delta
	if _crickets_in <= 0.0:
		var next := _crickets[_next_crickets]
		var length := next.stream.get_length() if next.stream != null else 4.0
		_crickets_in = maxf(length - CRICKETS_OVERLAP, 1.0)
		next.play()
		_next_crickets = (_next_crickets + 1) % _crickets.size()
	if DayNight.is_night() and not get_tree().paused:
		_hoot_in -= delta
		if _hoot_in <= 0.0:
			_hoot_in = randf_range(HOOT_GAP.x, HOOT_GAP.y)
			Sound.play(&"owl", 0.06, HOOT_DB)


# Night falling or day breaking swaps the room's music and the night tune,
# slowly. Any other music (a boss, the trial) is left alone.
func _update_music() -> void:
	var room := get_parent() as Room
	if room == null or room.music == null:
		return
	var playing := Sound.current_music()
	if playing != room.music and playing != NIGHT_MUSIC:
		return
	var wanted := music_for(room)
	if playing != wanted:
		Sound.play_music(wanted, true, NIGHT_MUSIC_FADE)
