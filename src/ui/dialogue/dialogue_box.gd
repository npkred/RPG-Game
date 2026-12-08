class_name DialogueBox
extends CanvasLayer
## The box a conversation is shown in: the speaker's name, then the words
## letter by letter. The sword, jump or confirm button (or a click) shows the
## whole line at once, then the next one; after the last line the box closes.
## A line too long for the box is split over several boxes by itself.
##
## The Game opens one when GameState.start_dialogue() is called, and pauses
## the world while it is open. Laid out on a 320 x 180 grid and drawn twice
## as big, like the HUD.
##
## With a portrait, the speaker's bust stands in a frame on the box's left
## edge (above the box, or below it when the box is at the top). The mouth
## moves while the words appear, and the eyes blink now and then.

## The last line was read and the box closed.
signal finished

## Letters shown per second.
const LETTERS_PER_SECOND := 50.0
## Longest line of text, in letters, and lines in one box.
const MAX_LETTERS := 48
const MAX_LINES := 4
## How far up the box moves when it sits at the top of the screen.
const TOP_OFFSET := -108.0
## Seconds after opening before a button press counts.
const START_DELAY := 0.15
## The portrait's frames: mouth shut, talking, blinking.
const FRAME_SHUT := 0
const FRAME_TALK := 1
const FRAME_BLINK := 2
## Letters per open or shut mouth while talking.
const LETTERS_PER_MOUTH := 3
## Seconds between blinks, and how long one lasts.
const BLINK_EVERY := 3.2
const BLINK_TIME := 0.14
## Where the portrait's frame sits under the box at the top of the screen,
## and how far right the speaker's name moves beside it.
const PORTRAIT_BELOW_Y := 66.0
const NAME_SHIFT := 50.0

var _pages: PackedStringArray = PackedStringArray()
var _page: int = 0
var _shown: float = 0.0
var _age: float = 0.0
var _last_blip: int = 0
var _name_x: float = 0.0
var _name_back_x: float = 0.0

@onready var _box: Node2D = $Box
@onready var _name_back: ColorRect = $Box/NameBack
@onready var _name: PixelText = $Box/Name
@onready var _text: PixelText = $Box/Text
@onready var _more: PixelText = $Box/More
@onready var _portrait_frame: Node2D = $PortraitFrame
@onready var _portrait: Sprite2D = $PortraitFrame/Portrait
@onready var _portrait_top: float = _portrait_frame.position.y


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_name_x = _name.position.x
	_name_back_x = _name_back.position.x
	_portrait_frame.visible = false


func _process(delta: float) -> void:
	_age += delta
	if _pages.is_empty():
		return
	var page := _pages[_page]
	if _shown < page.length():
		_shown = minf(
			_shown + Settings.letters_per_second(LETTERS_PER_SECOND) * delta, page.length()
		)
		var count := int(_shown)
		_text.text = page.left(count)
		if count - _last_blip >= 3:
			_last_blip = count
			Sound.play(&"text_blip", 0.08)
	_more.visible = is_line_complete() and fmod(_age, 0.6) < 0.4
	_animate_portrait()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if _age < START_DELAY or event.is_echo():
		return
	var click := event as InputEventMouseButton
	var pressed_click := click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	for action: StringName in [&"ui_accept", &"attack", &"jump", &"shoot", &"ui_cancel"]:
		if event.is_action_pressed(action):
			advance()
			return
	if pressed_click:
		advance()


## Shows a conversation. at_top: put the box at the top of the screen (so it
## does not hide a hero standing low on the screen). portrait: the speaker's
## portrait (three frames side by side), or null.
func open(
	speaker: String, lines: PackedStringArray, at_top: bool = false, portrait: Texture2D = null
) -> void:
	_pages = _paginate(lines)
	_page = 0
	_box.position.y = TOP_OFFSET if at_top else 0.0
	_name.text = speaker
	_name_back.visible = speaker != ""
	_name_back.size.x = _name.get_text_size().x + 8.0
	_portrait_frame.visible = portrait != null
	_portrait.texture = portrait
	_portrait_frame.position.y = PORTRAIT_BELOW_Y if at_top else _portrait_top
	# Beside the portrait when it stands above the box.
	var shift := NAME_SHIFT if portrait != null and not at_top else 0.0
	_name.position.x = _name_x + shift
	_name_back.position.x = _name_back_x + shift
	_start_page()


## Shows the rest of the line at once, or goes on to the next one, or closes.
func advance() -> void:
	if _pages.is_empty():
		return
	if not is_line_complete():
		_shown = _pages[_page].length()
		_text.text = _pages[_page]
		return
	if _page + 1 >= _pages.size():
		_pages = PackedStringArray()
		Sound.play(&"menu_back", 0.0)
		finished.emit()
		queue_free()
		return
	_page += 1
	Sound.play(&"menu_move", 0.0)
	_start_page()


## True when the whole of the current box's text is shown.
func is_line_complete() -> bool:
	return _pages.is_empty() or int(_shown) >= _pages[_page].length()


## The portrait's frame shown now (FRAME_SHUT, FRAME_TALK or FRAME_BLINK),
## or -1 without a portrait (for the tests).
func portrait_frame() -> int:
	return _portrait.frame if _portrait_frame.visible else -1


## The text of the box shown now, all of it (for the tests).
func current_text() -> String:
	return _pages[_page] if not _pages.is_empty() else ""


func _start_page() -> void:
	_shown = 0.0
	_last_blip = 0
	_text.text = ""
	_more.visible = false


# The mouth opens and shuts while the letters appear; otherwise it is shut
# and the eyes blink now and then.
func _animate_portrait() -> void:
	if not _portrait_frame.visible:
		return
	if not is_line_complete():
		var talking := floori(_shown / LETTERS_PER_MOUTH) % 2 == 1
		_portrait.frame = FRAME_TALK if talking else FRAME_SHUT
	elif fmod(_age, BLINK_EVERY) > BLINK_EVERY - BLINK_TIME:
		_portrait.frame = FRAME_BLINK
	else:
		_portrait.frame = FRAME_SHUT


# Wraps every line to the box width and cuts it into boxes of MAX_LINES lines.
func _paginate(lines: PackedStringArray) -> PackedStringArray:
	var pages := PackedStringArray()
	for line: String in lines:
		var rows := _wrap(line.to_upper())
		for start: int in range(0, rows.size(), MAX_LINES):
			pages.append("\n".join(rows.slice(start, start + MAX_LINES)))
	return pages


func _wrap(line: String) -> PackedStringArray:
	var rows := PackedStringArray()
	for paragraph: String in line.split("\n"):
		var row := ""
		for word: String in paragraph.split(" ", false):
			if row == "":
				row = word
			elif row.length() + 1 + word.length() <= MAX_LETTERS:
				row += " " + word
			else:
				rows.append(row)
				row = word
		rows.append(row)
	return rows
