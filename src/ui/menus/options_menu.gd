class_name OptionsMenu
extends CanvasLayer
## The OPTIONS page: the MUSIC and SOUNDS volumes, FULL SCREEN, SCREEN SHAKE,
## BLOOD, DAMAGE NUMBERS, FLASHING, SHADOWS and TEXT SPEED. The title screen and the
## pause menu open it. Each change is saved at once (the volumes by
## src/autoload/sound.gd, the rest by src/autoload/settings.gd), so it lasts
## into the next game.
##
## Each line has a picture, and the line at the bottom tells what the chosen
## line does. Up/down or the mouse choose a line, left/right or Enter change
## it, BACK, Esc or the pause button go back. Laid out on a 320 x 180 grid and
## drawn twice as big, like the HUD.

## The page was closed.
signal closed

## How much one press of left or right changes a volume.
const VOLUME_STEP := 0.1
## The lines of the page: id, words, picture (in ICON_FOLDER) and what the
## line does, shown at the bottom while it is chosen.
const LINES: Array[Array] = [
	[&"music", "MUSIC", "icon_opt_music", "HOW LOUD THE MUSIC IS."],
	[&"sounds", "SOUNDS", "icon_opt_sounds", "HOW LOUD THE SOUNDS ARE."],
	[&"fullscreen", "FULL SCREEN", "icon_opt_screen", "FILL THE WHOLE SCREEN (OR PRESS F11)."],
	[&"shake", "SCREEN SHAKE", "icon_opt_shake", "BLASTS AND BIG FOES SHAKE THE SCREEN."],
	[&"blood", "BLOOD", "icon_opt_blood", "BLOOD AND GORE WHEN A CREATURE IS HIT."],
	[&"numbers", "DAMAGE NUMBERS", "icon_opt_numbers", "NUMBERS RISE OVER WHOEVER IS HIT."],
	[&"flashing", "FLASHING", "icon_opt_flash", "OFF: NO BRIGHT FLASHES OR QUICK BLINKING."],
	[&"shadows", "SHADOWS", "icon_opt_shadow", "SHADOWS ON THE GROUND. OFF: FASTER ON SLOW PCS."],
	[&"text", "TEXT SPEED", "icon_opt_text", "HOW FAST THE WORDS OF A TALK APPEAR."],
	[&"back", "BACK", "icon_menu_back", "BACK TO THE MENU."],
]
const ICON_FOLDER := "res://assets/ui/icons/"

@onready var _choices: MenuList = $Menu
@onready var _about: PixelText = $About


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for line: Array in LINES:
		var id: StringName = line[0]
		_choices.add_item(id, str(line[1]), "" if id == &"back" else "-")
		_choices.set_icon(id, load(ICON_FOLDER + str(line[2]) + ".png") as Texture2D)
	_choices.chosen.connect(_on_chosen)
	_choices.adjusted.connect(_on_adjusted)
	_choices.highlighted.connect(_on_highlighted)
	_refresh_values()
	_on_highlighted(_choices.selected_id())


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
		&"flashing":
			Settings.set_flashing(not Settings.flashing)
		&"shadows":
			Settings.set_shadows(not Settings.shadows)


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
	_choices.set_value(&"flashing", _on_off(Settings.flashing))
	_choices.set_value(&"shadows", _on_off(Settings.shadows))
	_choices.set_value(&"text", Settings.text_speed_name())


# The line at the bottom tells what the chosen line does.
func _on_highlighted(id: StringName) -> void:
	for line: Array in LINES:
		if line[0] == id:
			_about.text = str(line[3])


func _percent(volume: float) -> String:
	return "%d%%" % roundi(volume * 100.0)


func _on_off(on: bool) -> String:
	return "ON" if on else "OFF"
