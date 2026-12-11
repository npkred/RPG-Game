extends Node
## Player settings that last between games: the buttons (see
## src/core/controls.gd), full screen, screen shake, blood, damage numbers,
## flashing and how fast words appear.
## Settings (Project > Project Settings > Globals lists it) loads them when the
## game starts.
##
## F11 or Alt+Enter switches between a window and full screen. The choice is
## saved in user://settings.cfg.
##
## Also gives the mouse pointer a crosshair picture
## (assets/ui/icons/cursor_crosshair.png), drawn as big as the game's pixels.

const SAVE_PATH := "user://settings.cfg"
# A path, not a preload: autoloads are read before Godot has imported the
# pictures of a freshly downloaded project.
const CURSOR_PATH := "res://assets/ui/icons/cursor_crosshair.png"
## The game's picture size (Project Settings > Display > Window).
const GAME_SIZE := Vector2i(640, 360)
## How fast words appear in the dialogue box and on the story pages, as the
## OPTIONS page names them; INSTANT shows a whole page at once.
const TEXT_SPEED_NAMES: PackedStringArray = ["SLOW", "NORMAL", "FAST", "INSTANT"]
## How many times faster than normal each of them is.
const TEXT_SPEED_FACTORS: PackedFloat32Array = [0.5, 1.0, 2.0, 100000.0]
const NORMAL_TEXT_SPEED := 1

## True while the game fills the whole screen.
var fullscreen: bool = false
## False: the screen never shakes (bomb blasts, a boss landing). The pause
## menu switches it.
var screen_shake: bool = true
## False: no blood or gore (src/effects/gore.gd). The pause menu switches it.
var blood: bool = true
## False: no numbers rise over a creature that is hit, or over the hero (see
## src/effects/float_text.gd). The pause menu switches it.
var damage_numbers: bool = true
## False: no bright flashes or quick flicker (lightning lighting up the
## screen, a beaten boss flashing white). The OPTIONS page switches it.
var flashing: bool = true
## False: no shadows on the ground and no cloud shadows (src/effects/
## sun_shadows.gd, cloud_shadows.gd), for slow computers. The OPTIONS page
## switches it.
var shadows: bool = true
## Which of TEXT_SPEED_NAMES is chosen. The OPTIONS page changes it.
var text_speed: int = NORMAL_TEXT_SPEED

var _cursor_image: Image = null
var _cursor_scale: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Saves made under the game's old name live in another folder.
	OldSaves.copy_over()
	Controls.load_saved()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		fullscreen = file.get_value("display", "fullscreen", false) == true
		screen_shake = file.get_value("display", "screen_shake", true) == true
		blood = file.get_value("display", "blood", true) == true
		damage_numbers = file.get_value("display", "damage_numbers", true) == true
		flashing = file.get_value("display", "flashing", true) == true
		shadows = file.get_value("display", "shadows", true) == true
		var speed: Variant = file.get_value("display", "text_speed", NORMAL_TEXT_SPEED)
		if speed is int:
			text_speed = clampi(speed, 0, TEXT_SPEED_NAMES.size() - 1)
	if not _has_window():
		return
	if fullscreen:
		_apply_window_mode()
	get_tree().root.size_changed.connect(_update_cursor)
	_update_cursor()


func _exit_tree() -> void:
	# Lets go of the crosshair picture before the game closes; otherwise
	# Godot reports it as leaked.
	if _cursor_scale > 0:
		Input.set_custom_mouse_cursor(null)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()


## Switches full screen on or off, and saves the choice.
func set_fullscreen(on: bool) -> void:
	fullscreen = on
	if _has_window():
		_apply_window_mode()
	_save_value("fullscreen", fullscreen)


## Switches screen shake on or off, and saves the choice.
func set_screen_shake(on: bool) -> void:
	screen_shake = on
	_save_value("screen_shake", screen_shake)


## Switches blood and gore on or off, and saves the choice.
func set_blood(on: bool) -> void:
	blood = on
	_save_value("blood", blood)


## Switches damage numbers on or off, and saves the choice.
func set_damage_numbers(on: bool) -> void:
	damage_numbers = on
	_save_value("damage_numbers", damage_numbers)


## Switches flashing on or off, and saves the choice.
func set_flashing(on: bool) -> void:
	flashing = on
	_save_value("flashing", flashing)


## Switches the shadows on the ground and the cloud shadows on or off, and
## saves the choice.
func set_shadows(on: bool) -> void:
	shadows = on
	_save_value("shadows", shadows)


## Chooses how fast words appear (an index into TEXT_SPEED_NAMES; past the
## ends it goes round), and saves the choice.
func set_text_speed(index: int) -> void:
	text_speed = posmod(index, TEXT_SPEED_NAMES.size())
	_save_value("text_speed", text_speed)


## The name of the chosen text speed ("NORMAL").
func text_speed_name() -> String:
	return TEXT_SPEED_NAMES[text_speed]


## Letters a second, for text that shows normal_rate letters a second at
## NORMAL speed.
func letters_per_second(normal_rate: float) -> float:
	return normal_rate * TEXT_SPEED_FACTORS[text_speed]


# Saves one setting of the "display" section, keeping the others.
func _save_value(key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(SAVE_PATH)
	file.set_value("display", key, value)
	file.save(SAVE_PATH)


func _apply_window_mode() -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


# Tests and the export check run without a window: nothing to show then.
func _has_window() -> bool:
	return DisplayServer.get_name() != "headless"


# The crosshair, as big as one game pixel is on the screen right now.
func _update_cursor() -> void:
	var window := DisplayServer.window_get_size()
	var pixel_scale := maxi(1, mini(window.x / GAME_SIZE.x, window.y / GAME_SIZE.y))
	if pixel_scale == _cursor_scale:
		return
	if _cursor_image == null:
		var texture := load(CURSOR_PATH) as Texture2D
		if texture == null:
			return
		_cursor_image = texture.get_image()
		if _cursor_image == null:
			return
		if _cursor_image.is_compressed():
			_cursor_image.decompress()
	_cursor_scale = pixel_scale
	var big := _cursor_image.duplicate() as Image
	big.resize(
		big.get_width() * pixel_scale, big.get_height() * pixel_scale, Image.INTERPOLATE_NEAREST
	)
	var hotspot := Vector2(big.get_size() / 2)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(big), Input.CURSOR_ARROW, hotspot)
