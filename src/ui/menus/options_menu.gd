class_name OptionsMenu
extends CanvasLayer
## The OPTIONS page: the MUSIC and SOUNDS volumes, FULL SCREEN, SCREEN SHAKE,
## BLOOD, DAMAGE NUMBERS and TEXT SPEED. The title screen and the pause menu open it. Each
## change is saved at once (the volumes by src/autoload/sound.gd, the rest by
## src/autoload/settings.gd), so it lasts into the next game.
##
## Up/down or the mouse choose a line, left/right or Enter change it, BACK, Esc
## or the pause button go back. Laid out on a 320 x 180 grid and drawn twice
## as big, like the HUD.

## The page was closed.
signal closed

## How much one press of left or right changes a volume.
const VOLUME_STEP := 0.1

@onready var _choices: MenuList = $Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_choices.add_item(&"music", "MUSIC", "-")
	_choices.add_item(&"sounds", "SOUNDS", "-")
	_choices.add_item(&"fullscreen", "FULL SCREEN", "-")
	_choices.add_item(&"shake", "SCREEN SHAKE", "-")
	_choices.add_item(&"blood", "BLOOD", "-")
	_choices.add_item(&"numbers", "DAMAGE NUMBERS", "-")
	_choices.add_item(&"text", "TEXT SPEED", "-")
	_choices.add_item(&"back", "BACK")
	_choices.chosen.connect(_on_chosen)
	_choices.adjusted.connect(_on_adjusted)
	_refresh_values()


func _input(event: InputEvent) -> void:
	# F11 / Alt+Enter still switch full screen (the Settings autoload).
	if event.is_action_pressed(&"toggle_fullscreen"):
		_refresh_values.call_deferred()
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
	else:
		_choices.handle_input(event)


## Goes back to the menu that opened the page.
func close() -> void:
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## The list of choices (for the tests).
func get_choices() -> MenuList:
	return _choices


func _on_chosen(id: StringName) -> void:
	match id:
		&"back":
			close()
			return
		&"music":
			# Enter goes up one step, and from full back to silent.
			Sound.set_music_volume(_next_volume(Sound.music_volume, 1, true))
		&"sounds":
			Sound.set_sound_volume(_next_volume(Sound.sound_volume, 1, true))
			Sound.play(&"coin", 0.0)
		&"text":
			Settings.set_text_speed(Settings.text_speed + 1)
		_:
			_switch(id)
	_refresh_values()


func _on_adjusted(id: StringName, step: int) -> void:
	match id:
		&"back":
			return
		&"music":
			Sound.set_music_volume(_next_volume(Sound.music_volume, step, false))
		&"sounds":
			Sound.set_sound_volume(_next_volume(Sound.sound_volume, step, false))
			Sound.play(&"coin", 0.0)
		&"text":
			Settings.set_text_speed(Settings.text_speed + step)
		_:
			_switch(id)
	if id != &"sounds":
		Sound.play(&"menu_move", 0.0)
	_refresh_values()


# Turns an ON / OFF line the other way.
func _switch(id: StringName) -> void:
	match id:
		&"fullscreen":
			Settings.set_fullscreen(not Settings.fullscreen)
		&"shake":
			Settings.set_screen_shake(not Settings.screen_shake)
		&"blood":
			Settings.set_blood(not Settings.blood)
		&"numbers":
			Settings.set_damage_numbers(not Settings.damage_numbers)


# One step up or down. wrap: going up from full gives silent.
func _next_volume(volume: float, step: int, wrap: bool) -> float:
	var next := snappedf(volume + step * VOLUME_STEP, VOLUME_STEP)
	if wrap and next > 1.0 + VOLUME_STEP / 2.0:
		return 0.0
	return clampf(next, 0.0, 1.0)


func _refresh_values() -> void:
	_choices.set_value(&"music", _percent(Sound.music_volume))
	_choices.set_value(&"sounds", _percent(Sound.sound_volume))
	_choices.set_value(&"fullscreen", _on_off(Settings.fullscreen))
	_choices.set_value(&"shake", _on_off(Settings.screen_shake))
	_choices.set_value(&"blood", _on_off(Settings.blood))
	_choices.set_value(&"numbers", _on_off(Settings.damage_numbers))
	_choices.set_value(&"text", Settings.text_speed_name())


func _percent(volume: float) -> String:
	return "%d%%" % roundi(volume * 100.0)


func _on_off(on: bool) -> String:
	return "ON" if on else "OFF"
