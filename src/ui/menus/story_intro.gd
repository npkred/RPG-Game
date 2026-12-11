class_name StoryIntro
extends CanvasLayer
## The opening story, shown after NEW GAME on the title screen: a few pages,
## each a picture with a line of story below it that types itself out.
##
## The pages are in data/dialogue/story_intro.json: a list of "pages", each
## with a "picture" (a res:// path, 300 x 130 pixels, shown twice as big) and
## a "text" (broken into lines by itself). The sword button, Enter, Space or a
## click shows the whole text at once, then turns the page. The pause button
## (or Escape) skips the rest of the story. When it ends it says finished and
## frees itself, or opens Next Scene when that is set.
##
## The same script shows the ending (src/ui/menus/story_ending.tscn, opened
## when the storm wyrm falls): its Data File is data/dialogue/story_ending.json
## and its Next Scene the victory screen.

signal finished

const DATA := "res://data/dialogue/story_intro.json"
## How many letters fit on one line, and how many lines fit under a picture.
const MAX_LETTERS := 48
const MAX_LINES := 3
const LETTERS_PER_SECOND := 40.0
## A short wait, so the button that picked NEW GAME does not turn a page.
const START_DELAY := 0.3
const FADE_TIME := 0.4

## Where the pages come from (see above).
@export_file("*.json") var data_file: String = DATA
## The scene opened when the story ends. Empty: the story just frees itself.
@export_file("*.tscn") var next_scene: String = ""
## Music started a moment after the story opens (Music Delay, in seconds).
## None: the music playing now goes on.
@export var music: AudioStream = null
@export var music_delay: float = 0.0

var _pages: Array[Dictionary] = []
var _page: int = -1
var _shown: float = 0.0
var _last_blip: int = 0
var _age: float = 0.0
var _ending: bool = false

@onready var _picture: Sprite2D = $Picture
@onready var _text: PixelText = $Text
@onready var _more: PixelText = $More
@onready var _hint: PixelText = $Hint


func _ready() -> void:
	_pages = pages(data_file)
	if music != null:
		_start_music.call_deferred()
	_hint.text = (
		"%s OR ENTER: NEXT    %s: SKIP"
		% [Controls.describe(&"attack", 1), Controls.describe(&"pause", 1)]
	)
	_more.visible = false
	if _pages.is_empty():
		_end.call_deferred()
		return
	_show_page(0)


func _process(delta: float) -> void:
	_age += delta
	if _page < 0 or _ending:
		return
	var full := current_text()
	if _shown < full.length():
		_shown = minf(
			_shown + Settings.letters_per_second(LETTERS_PER_SECOND) * delta, full.length()
		)
		var count := int(_shown)
		_text.text = full.left(count)
		if count - _last_blip >= 3:
			_last_blip = count
			Sound.play(&"text_blip", 0.08)
	_more.visible = is_page_complete() and fmod(_age, 0.6) < 0.4


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if _age < START_DELAY or event.is_echo() or _ending:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		skip()
		return
	for action: StringName in [&"ui_accept", &"attack", &"jump", &"shoot"]:
		if event.is_action_pressed(action):
			advance()
			return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		advance()


## The pages of a story (the opening one unless another file is given),
## each a Dictionary with "picture" and "text".
static func pages(path: String = DATA) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var json := load(path) as JSON
	if json == null or not json.data is Dictionary:
		push_error("StoryIntro: cannot read " + path)
		return list
	for entry: Variant in (json.data as Dictionary).get("pages", []):
		if entry is Dictionary:
			list.append(entry as Dictionary)
	return list


## Which page is shown (0 is the first), and how many there are.
func page_index() -> int:
	return _page


func page_count() -> int:
	return _pages.size()


## The whole text of the page shown now, broken into lines.
func current_text() -> String:
	if _page < 0 or _page >= _pages.size():
		return ""
	return Journal.wrap(str(_pages[_page].get("text", "")), MAX_LETTERS)


## True when all of the page's text is shown.
func is_page_complete() -> bool:
	return int(_shown) >= current_text().length()


## Shows the rest of the text at once, or turns the page, or ends the story.
func advance() -> void:
	if _ending or _page < 0:
		return
	if not is_page_complete():
		_shown = current_text().length()
		_text.text = current_text()
		return
	if _page + 1 >= _pages.size():
		skip()
		return
	Sound.play(&"menu_move", 0.0)
	_show_page(_page + 1)


## Ends the story now: everything fades out, then it says finished.
func skip() -> void:
	if _ending:
		return
	_ending = true
	Sound.play(&"menu_select", 0.0)
	_more.visible = false
	var fade := create_tween().set_parallel()
	for node: CanvasItem in [_picture, _text, _hint]:
		fade.tween_property(node, ^"modulate:a", 0.0, FADE_TIME)
	fade.chain().tween_callback(_end)


func _show_page(index: int) -> void:
	_page = index
	_shown = 0.0
	_last_blip = 0
	_text.text = ""
	_picture.texture = load(str(_pages[index].get("picture", ""))) as Texture2D
	_picture.modulate.a = 0.0
	create_tween().tween_property(_picture, ^"modulate:a", 1.0, FADE_TIME)


func _start_music() -> void:
	if music_delay > 0.0:
		await get_tree().create_timer(music_delay).timeout
	if is_inside_tree():
		Sound.play_music(music)


func _end() -> void:
	_ending = true
	finished.emit()
	if next_scene != "":
		get_tree().change_scene_to_file(next_scene)
	else:
		queue_free()
