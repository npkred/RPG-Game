extends Node
## Plays the game's sound effects and music. Sound (Project > Project Settings
## > Globals lists it) is there all the time, so music keeps playing when the
## room changes.
##
## Sound.play(&"coin") plays the sound effect named in SOUNDS. To add one, put
## the .wav file in assets/audio/sfx/ and add a line to SOUNDS.
## Sound.play_music(track) starts a music track and fades out the old one.
## Every room picks its track with its Music property (see src/world/room.gd).
##
## Two volumes, MUSIC and SOUNDS, are kept in user://settings.cfg. In the
## editor they show as the buses "Music" and "Sounds" (Audio panel, bottom of
## the screen) while the game runs.

## Where the volumes are saved (shared with src/autoload/settings.gd).
const SAVE_PATH := "user://settings.cfg"
const SECTION := "audio"
# Paths, not preloads: autoloads are read before Godot has imported the sounds
# of a freshly downloaded project.
const SOUNDS: Dictionary[StringName, String] = {
	&"sword_swing": "res://assets/audio/sfx/weapons/sword_swing.wav",
	&"sword_hit": "res://assets/audio/sfx/weapons/sword_hit.wav",
	&"arrow_shoot": "res://assets/audio/sfx/weapons/arrow_shoot.wav",
	&"arrow_hit": "res://assets/audio/sfx/weapons/arrow_hit.wav",
	&"bomb_fuse": "res://assets/audio/sfx/weapons/bomb_fuse.wav",
	&"bomb_explode": "res://assets/audio/sfx/weapons/bomb_explode.wav",
	&"spin_ready": "res://assets/audio/sfx/weapons/spin_ready.wav",
	&"sword_spin": "res://assets/audio/sfx/weapons/sword_spin.wav",
	&"enemy_hurt": "res://assets/audio/sfx/enemies/enemy_hurt.wav",
	&"enemy_die": "res://assets/audio/sfx/enemies/enemy_die.wav",
	&"boss_stomp": "res://assets/audio/sfx/enemies/boss_stomp.wav",
	&"boss_roar": "res://assets/audio/sfx/enemies/boss_roar.wav",
	&"boss_charge": "res://assets/audio/sfx/enemies/boss_charge.wav",
	&"orb_fire": "res://assets/audio/sfx/enemies/orb_fire.wav",
	&"sentry_warn": "res://assets/audio/sfx/enemies/sentry_warn.wav",
	&"burrow": "res://assets/audio/sfx/enemies/burrow.wav",
	&"egg_hatch": "res://assets/audio/sfx/enemies/egg_hatch.wav",
	&"hop": "res://assets/audio/sfx/enemies/hop.wav",
	&"gore_splat": "res://assets/audio/sfx/enemies/gore_splat.wav",
	&"cast": "res://assets/audio/sfx/objects/cast.wav",
	&"bite": "res://assets/audio/sfx/objects/bite.wav",
	&"reel": "res://assets/audio/sfx/objects/reel.wav",
	&"line_snap": "res://assets/audio/sfx/objects/line_snap.wav",
	&"glide": "res://assets/audio/sfx/player/glide.wav",
	&"shield_block": "res://assets/audio/sfx/weapons/shield_block.wav",
	&"orb_deflect": "res://assets/audio/sfx/weapons/orb_deflect.wav",
	&"heavy_swing": "res://assets/audio/sfx/weapons/heavy_swing.wav",
	&"heavy_hit": "res://assets/audio/sfx/weapons/heavy_hit.wav",
	&"perfect_dodge": "res://assets/audio/sfx/player/perfect_dodge.wav",
	&"fury": "res://assets/audio/sfx/player/fury.wav",
	&"player_hurt": "res://assets/audio/sfx/player/player_hurt.wav",
	&"jump": "res://assets/audio/sfx/player/jump.wav",
	&"land": "res://assets/audio/sfx/player/land.wav",
	&"dash": "res://assets/audio/sfx/player/dash.wav",
	&"potion": "res://assets/audio/sfx/player/potion.wav",
	&"coin": "res://assets/audio/sfx/items/coin.wav",
	&"heart": "res://assets/audio/sfx/items/heart.wav",
	&"item_get": "res://assets/audio/sfx/items/item_get.wav",
	&"purchase": "res://assets/audio/sfx/items/purchase.wav",
	&"chest_open": "res://assets/audio/sfx/objects/chest_open.wav",
	&"door_unlock": "res://assets/audio/sfx/objects/door_unlock.wav",
	&"door": "res://assets/audio/sfx/objects/door.wav",
	&"locked": "res://assets/audio/sfx/objects/locked.wav",
	&"crystal_break": "res://assets/audio/sfx/objects/crystal_break.wav",
	&"crystal_clink": "res://assets/audio/sfx/objects/crystal_clink.wav",
	&"wall_crumble": "res://assets/audio/sfx/objects/wall_crumble.wav",
	&"splash": "res://assets/audio/sfx/environment/splash.wav",
	&"grass_cut": "res://assets/audio/sfx/environment/grass_cut.wav",
	&"thunder": "res://assets/audio/sfx/environment/thunder.wav",
	&"rain": "res://assets/audio/sfx/environment/rain.wav",
	&"chirp": "res://assets/audio/sfx/environment/chirp.wav",
	&"flap": "res://assets/audio/sfx/environment/flap.wav",
	&"crickets": "res://assets/audio/sfx/environment/crickets.wav",
	&"owl": "res://assets/audio/sfx/environment/owl.wav",
	&"growl": "res://assets/audio/sfx/enemies/growl.wav",
	&"bark": "res://assets/audio/sfx/environment/bark.wav",
	&"whine": "res://assets/audio/sfx/environment/whine.wav",
	&"dig": "res://assets/audio/sfx/environment/dig.wav",
	&"anvil": "res://assets/audio/sfx/objects/anvil.wav",
	&"armor_clang": "res://assets/audio/sfx/player/armor_clang.wav",
	&"scrap_pickup": "res://assets/audio/sfx/objects/scrap_pickup.wav",
	&"plate_mend": "res://assets/audio/sfx/player/plate_mend.wav",
	&"pot_break": "res://assets/audio/sfx/objects/pot_break.wav",
	&"block_push": "res://assets/audio/sfx/objects/block_push.wav",
	&"block_lock": "res://assets/audio/sfx/objects/block_lock.wav",
	&"waystone_wake": "res://assets/audio/sfx/objects/waystone_wake.wav",
	&"brazier_light": "res://assets/audio/sfx/objects/brazier_light.wav",
	&"gong": "res://assets/audio/sfx/objects/gong.wav",
	&"target_hit": "res://assets/audio/sfx/objects/target_hit.wav",
	&"spring": "res://assets/audio/sfx/objects/spring.wav",
	&"waystone_travel": "res://assets/audio/sfx/objects/waystone_travel.wav",
	&"low_health": "res://assets/audio/sfx/ui/low_health.wav",
	&"menu_move": "res://assets/audio/sfx/ui/menu_move.wav",
	&"menu_select": "res://assets/audio/sfx/ui/menu_select.wav",
	&"menu_back": "res://assets/audio/sfx/ui/menu_back.wav",
	&"pause": "res://assets/audio/sfx/ui/pause.wav",
	&"game_over": "res://assets/audio/sfx/ui/game_over.wav",
	&"text_blip": "res://assets/audio/sfx/ui/text_blip.wav",
	&"secret": "res://assets/audio/sfx/ui/secret.wav",
	&"fanfare": "res://assets/audio/sfx/ui/fanfare.wav",
	&"level_up": "res://assets/audio/sfx/ui/level_up.wav",
}
const MUSIC_BUS := &"Music"
const SOUNDS_BUS := &"Sounds"
## How many sound effects can play at the same time.
const VOICES := 12
## Seconds one music track takes to fade into the next.
const MUSIC_FADE := 0.8
## The same sound started again sooner than this (seconds) is left out, so a
## ring of shots does not play ten times as loud.
const REPEAT_GAP := 0.04
const DEFAULT_MUSIC_VOLUME := 0.6
const DEFAULT_SOUND_VOLUME := 0.8

## From 0.0 (silent) to 1.0 (full).
var music_volume: float = DEFAULT_MUSIC_VOLUME
var sound_volume: float = DEFAULT_SOUND_VOLUME

var _streams: Dictionary[StringName, AudioStream] = {}
var _last_played: Dictionary[StringName, int] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _music_players: Array[AudioStreamPlayer] = []
var _music_fades: Array[Tween] = [null, null]
var _music_index: int = 0
var _music: AudioStream = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_bus(MUSIC_BUS)
	_add_bus(SOUNDS_BUS)
	for i: int in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = SOUNDS_BUS
		add_child(voice)
		_voices.append(voice)
	for i: int in 2:
		var player := AudioStreamPlayer.new()
		player.bus = MUSIC_BUS
		add_child(player)
		_music_players.append(player)
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		var music: Variant = file.get_value(SECTION, "music", DEFAULT_MUSIC_VOLUME)
		var sounds: Variant = file.get_value(SECTION, "sounds", DEFAULT_SOUND_VOLUME)
		music_volume = _volume_from(music, DEFAULT_MUSIC_VOLUME)
		sound_volume = _volume_from(sounds, DEFAULT_SOUND_VOLUME)
	_apply_volumes()


## Plays a sound effect from SOUNDS. pitch_variation: how much higher or lower
## than normal it may play (0.05 = up to 5 %), so repeats sound less alike.
## pitch: how many times as high as normal it plays (1.2 = a fifth higher).
func play(
	sound: StringName, pitch_variation: float = 0.05, volume_db: float = 0.0, pitch: float = 1.0
) -> void:
	var stream := get_sound(sound)
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	var last: int = _last_played.get(sound, -100000)
	if now - last < REPEAT_GAP * 1000.0:
		return
	_last_played[sound] = now
	var voice := _free_voice()
	voice.stream = stream
	voice.pitch_scale = pitch * (1.0 + randf_range(-pitch_variation, pitch_variation))
	voice.volume_db = volume_db
	voice.play()


## The sound effect called sound in SOUNDS (null, with an error, if there is
## no such sound).
func get_sound(sound: StringName) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	if not SOUNDS.has(sound):
		push_error("Sound: there is no sound called '%s' in SOUNDS." % sound)
		return null
	var stream := load(SOUNDS[sound]) as AudioStream
	_streams[sound] = stream
	return stream


## Starts a music track, fading out the one playing now. The same track is
## not restarted. loop: off for a tune that plays once (the victory fanfare).
## null fades the music out. fade_time: seconds the old track takes to fade
## into the new one (night falling takes longer, src/effects/night.gd).
func play_music(track: AudioStream, loop: bool = true, fade_time: float = MUSIC_FADE) -> void:
	if track == _music and track != null:
		return
	_fade_music_out(fade_time)
	_music = track
	if track == null:
		return
	_set_loop(track, loop)
	_music_index = 1 - _music_index
	var player := _music_players[_music_index]
	player.stream = track
	player.volume_linear = 0.0
	player.play()
	_fade(_music_index, 1.0, fade_time)


## Fades the music out. The next play_music() starts its track again, even if
## it is the same one.
func stop_music(fade_time: float = MUSIC_FADE) -> void:
	_fade_music_out(fade_time)
	_music = null


## The track play_music() started last, or null.
func current_music() -> AudioStream:
	return _music


## Sets the music volume (0.0 to 1.0) and saves it.
func set_music_volume(value: float) -> void:
	music_volume = _volume_from(value, music_volume)
	_apply_volumes()
	_save()


## Sets the sound effects volume (0.0 to 1.0) and saves it.
func set_sound_volume(value: float) -> void:
	sound_volume = _volume_from(value, sound_volume)
	_apply_volumes()
	_save()


func _free_voice() -> AudioStreamPlayer:
	for voice: AudioStreamPlayer in _voices:
		if not voice.playing:
			return voice
	# Every voice is busy: take over the next one in turn.
	var taken := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	return taken


func _fade_music_out(fade_time: float) -> void:
	var player := _music_players[_music_index]
	if player.playing:
		_fade(_music_index, 0.0, fade_time)


# Fades one of the two music players to a volume; stops it at 0.
func _fade(index: int, to: float, seconds: float) -> void:
	var old := _music_fades[index]
	if old != null and old.is_valid():
		old.kill()
	var player := _music_players[index]
	var tween := create_tween()
	tween.tween_property(player, ^"volume_linear", to, maxf(seconds, 0.01))
	if to <= 0.0:
		tween.tween_callback(player.stop)
	_music_fades[index] = tween


func _set_loop(track: AudioStream, loop: bool) -> void:
	var ogg := track as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = loop
	var mp3 := track as AudioStreamMP3
	if mp3 != null:
		mp3.loop = loop


func _add_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")


func _apply_volumes() -> void:
	_set_bus_volume(MUSIC_BUS, music_volume)
	_set_bus_volume(SOUNDS_BUS, sound_volume)


func _set_bus_volume(bus_name: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))


func _save() -> void:
	var file := ConfigFile.new()
	file.load(SAVE_PATH)
	file.set_value(SECTION, "music", music_volume)
	file.set_value(SECTION, "sounds", sound_volume)
	file.save(SAVE_PATH)


# A volume from 0.0 to 1.0 in steps of 0.05, or fallback if value is no number.
func _volume_from(value: Variant, fallback: float) -> float:
	if not (value is float or value is int):
		return fallback
	return clampf(snappedf(float(value), 0.05), 0.0, 1.0)
