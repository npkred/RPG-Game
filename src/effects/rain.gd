class_name Rain
extends Node2D
## The rain over an outdoor room (a room with Outdoors ticked in the Inspector
## of its top node). Room adds this node by itself. While the weather is dry
## (src/core/weather.gd) it shows nothing. When a shower starts it fades in:
## slanting streaks of rain, little splashes on the ground of a top-down room,
## a darker sky, the sound of rain, and now and then a flash of lightning with
## thunder after it. When the shower ends it fades out again. In a stormy
## room (Stormy on the room's top node) it rains all the time.

## How fast the rain fades in and out (1 = from dry to full rain in a second).
const FADE_SPEED := 0.35
const DROP_COUNT := 240
## How the rain falls, in pixels per second: down and a little to the left.
const FALL := Vector2(-130.0, 470.0)
## How long a streak of rain is, in pixels, at least and at most.
const DROP_LENGTH := Vector2(7.0, 15.0)
const DROP_COLOR := Color(0.8, 0.88, 1.0, 0.8)
## Splashes on the ground of a top-down room, every second at full rain.
const SPLASHES_PER_SECOND := 45.0
const SPLASH_TIME := 0.28
const SPLASH_COLOR := Color(0.86, 0.93, 1.0, 0.85)
## The sky darkens to this over the room at full rain.
const SHADE := Color(0.03, 0.05, 0.15, 0.4)
## Seconds between two flashes of lightning at full rain, at least and at most.
const FLASH_GAP := Vector2(10.0, 24.0)
## Seconds from a flash to its thunder, at least and at most.
const THUNDER_DELAY := Vector2(0.5, 1.4)
## How fast a flash dies away (1 = in a second).
const FLASH_FADE := 2.2
const FLASH_COLOR := Color(0.92, 0.95, 1.0, 0.6)
## How bright the lightning is with FLASHING off, next to a full flash.
const SOFT_FLASH := 0.2
## Seconds between two starts of the rain sound. rain.wav is 4 seconds long
## and fades in and out, so each start overlaps the one before it and they
## sound like one long shower.
const SOUND_GAP := 3.1
## How loud the rain sound is at full rain (decibels).
const SOUND_DB := -9.0

## On: it rains here whatever the weather (a stormy room, see room.gd).
var stormy: bool = false

var _amount: float = 0.0
var _flash: float = 0.0
var _time: float = 0.0
var _next_flash: float = 0.0
var _thunder_in: float = -1.0
var _sound_in: float = 0.0
var _drops: PackedVector2Array = PackedVector2Array()
var _speeds: PackedFloat32Array = PackedFloat32Array()
var _lengths: PackedFloat32Array = PackedFloat32Array()
## Each splash as (x, y, age), x and y in the room's own pixels.
var _splashes: PackedVector3Array = PackedVector3Array()
var _splash_due: float = 0.0
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	# Put over the screen in every frame, so never smoothed between steps.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Over the room and everything in it; the HUD and menus are drawn above.
	z_index = 7
	# The rain goes on falling while the world waits (a talk, the pause menu,
	# fishing), but no lightning strikes then.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var view := get_viewport_rect().size
	for _i: int in DROP_COUNT:
		_drops.append(Vector2(randf() * view.x, randf() * view.y))
		_speeds.append(randf_range(0.7, 1.3))
		_lengths.append(randf_range(DROP_LENGTH.x, DROP_LENGTH.y))
	for _i: int in 2:
		var player := AudioStreamPlayer.new()
		player.stream = Sound.get_sound(&"rain")
		player.bus = Sound.SOUNDS_BUS
		add_child(player)
		_players.append(player)
	_next_flash = randf_range(FLASH_GAP.x, FLASH_GAP.y) * 0.5
	# Coming in from another room during a shower: it is raining here too.
	_amount = 1.0 if _raining() else 0.0
	visible = _amount > 0.0


func _process(delta: float) -> void:
	var goal := 1.0 if _raining() else 0.0
	_amount = move_toward(_amount, goal, FADE_SPEED * delta)
	_flash = maxf(0.0, _flash - FLASH_FADE * delta)
	_update_sound(delta)
	if not get_tree().paused:
		_update_lightning(delta)
	visible = _amount > 0.0 or _flash > 0.0
	if not visible:
		_splashes.clear()
		return
	_time += delta
	# Cover exactly what the camera sees.
	global_position = get_viewport().get_canvas_transform().affine_inverse().origin
	_update_splashes(delta)
	queue_redraw()


## How hard it rains here now: 0 dry, 1 full rain.
func amount() -> float:
	return _amount


## How bright the lightning is now: 0 none, 1 just struck.
func flash_amount() -> float:
	return _flash


## How many splashes are on the ground now.
func splash_count() -> int:
	return _splashes.size()


## True while the sound of rain plays.
func is_sounding() -> bool:
	for player: AudioStreamPlayer in _players:
		if player.playing:
			return true
	return false


## A flash of lightning, with thunder a moment later.
func flash() -> void:
	_flash = 1.0
	_next_flash = randf_range(FLASH_GAP.x, FLASH_GAP.y)
	_thunder_in = randf_range(THUNDER_DELAY.x, THUNDER_DELAY.y)


func _update_sound(delta: float) -> void:
	if _amount <= 0.0:
		for player: AudioStreamPlayer in _players:
			player.stop()
		_sound_in = 0.0
		return
	for player: AudioStreamPlayer in _players:
		player.volume_db = SOUND_DB + linear_to_db(_amount)
	_sound_in -= delta
	if _sound_in <= 0.0:
		_sound_in = SOUND_GAP
		_players[_next_player].play()
		_next_player = (_next_player + 1) % _players.size()


func _update_lightning(delta: float) -> void:
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0:
			Sound.play(&"thunder", 0.08, -2.0)
			for node: Node in get_tree().get_nodes_in_group(&"player"):
				var hero := node as Player
				if hero != null:
					hero.shake_camera(1.5, 0.7)
	# Lightning only strikes in a full shower.
	if _amount < 0.9:
		return
	_next_flash -= delta
	if _next_flash <= 0.0:
		flash()


func _update_splashes(delta: float) -> void:
	var kept := PackedVector3Array()
	for splash: Vector3 in _splashes:
		if splash.z + delta < SPLASH_TIME:
			kept.append(Vector3(splash.x, splash.y, splash.z + delta))
	_splashes = kept
	var view := get_viewport_rect().size
	_splash_due += SPLASHES_PER_SECOND * _amount * delta
	while _splash_due >= 1.0:
		_splash_due -= 1.0
		var spot := global_position + Vector2(randf() * view.x, randf() * view.y)
		_splashes.append(Vector3(roundf(spot.x), roundf(spot.y), 0.0))


func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, view), Color(SHADE, SHADE.a * _amount))
	# The streaks: each falls through the room and wraps round the view, so
	# the rain stays put in the world when the camera moves.
	var along := FALL.normalized()
	var drops := int(DROP_COUNT * _amount)
	var strength := DROP_COLOR.a * minf(1.0, _amount * 1.5)
	for i: int in drops:
		var spot := _drops[i] + FALL * _speeds[i] * _time - global_position
		spot = Vector2(fposmod(spot.x, view.x), fposmod(spot.y, view.y)).round()
		# Near streaks fall faster and look longer and brighter than far ones.
		var near := (_speeds[i] - 0.7) / 0.6
		var colour := Color(DROP_COLOR, strength * (0.45 + 0.55 * near))
		draw_line(spot, spot + (along * _lengths[i] * (0.6 + 0.6 * near)).round(), colour)
	for splash: Vector3 in _splashes:
		var age := splash.z / SPLASH_TIME
		var spot := Vector2(splash.x, splash.y) - global_position
		var tint := Color(SPLASH_COLOR, SPLASH_COLOR.a * (1.0 - age) * _amount)
		if age < 0.35:
			draw_rect(Rect2(spot + Vector2(0, -2), Vector2(1, 2)), tint)
		var spread := 1.0 + roundf(age * 3.0)
		draw_rect(Rect2(spot + Vector2(-spread - 1, 0), Vector2(2, 1)), tint)
		draw_rect(Rect2(spot + Vector2(spread, 0), Vector2(2, 1)), tint)
		if age > 0.3:
			var rise := roundf(age * 2.0)
			draw_rect(Rect2(spot + Vector2(-1, -rise), Vector2(1, 1)), tint)
			draw_rect(Rect2(spot + Vector2(1, -rise), Vector2(1, 1)), tint)
	if _flash > 0.0:
		# A bright flash that flickers once as it dies away; with FLASHING off
		# in OPTIONS only a soft glow that fades.
		var flicker := 0.35 if _flash > 0.7 and _flash < 0.82 else 1.0
		var bright := _flash * _flash * flicker
		if not Settings.flashing:
			bright = _flash * _flash * SOFT_FLASH
		draw_rect(Rect2(Vector2.ZERO, view), Color(FLASH_COLOR, FLASH_COLOR.a * bright))


func _raining() -> bool:
	return stormy or Weather.is_raining()
