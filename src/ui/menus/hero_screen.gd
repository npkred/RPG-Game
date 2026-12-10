class_name HeroScreen
extends CanvasLayer
## The HERO screen, opened with the bag button (Tab) while playing, or with
## CHARACTER, ITEMS, QUESTS, CREATURES or FEATS in the pause menu:
## everything about Hydra on seven pages, each behind a tab with a picture
## (the tab in front also shows its name):
## - HERO (src/ui/menus/hero_page.gd): the level, the experience, the points
##   to spend and the four stats; Enter or a click on a stat spends a point.
## - ITEMS (items_page.gd): every item the hero can keep.
## - UPGRADES (upgrades_page.gd): each piece of gear step by step, and where
##   to look for the next step.
## - QUESTS (quests_page.gd): every quest heard of, its steps and where it
##   goes on, and the pieces of heart, secrets and quests found or done.
## - FISH (fish_page.gd): the bag of fish and the fish log.
## - CREATURES (creatures_page.gd): the creature book.
## - FEATS (feats_page.gd): goals to earn and how far along they are.
##
## Made to be easy for everyone: pointing at anything with the mouse, or
## moving to it with the arrow keys, WASD, the D-pad or the stick, frames
## it in gold and shows a tip that tells what it is and what it does (see
## src/ui/menus/info_tip.gd). A tip shows only while something is pointed
## at: the screen opens without one, and it goes away when the mouse leaves
## the thing it was on. Q and E, the shoulder buttons, the mouse
## wheel (over the tabs, or over a page with nothing to scroll), the keys 1
## to 7 or a click on a tab change the page. The bar at
## the bottom names the player's own keys. Tab, Esc, the pause button or
## the X in the corner close the screen; nothing else does, so a stray
## click never throws the player out. Laid out on a 320 x 180 grid and drawn
## twice as big, like the HUD.

## The screen was closed.
signal closed

enum Tab { HERO, ITEMS, UPGRADES, QUESTS, FISH, CREATURES, FEATS }

const TAB_NAMES: Array[String] = [
	"HERO", "ITEMS", "UPGRADES", "QUESTS", "FISH", "CREATURES", "FEATS"
]
const TAB_ICONS: Array[Texture2D] = [
	preload("res://assets/ui/icons/icon_tab_hero.png"),
	preload("res://assets/ui/icons/icon_tab_items.png"),
	preload("res://assets/ui/icons/icon_tab_upgrades.png"),
	preload("res://assets/ui/icons/icon_menu_quests.png"),
	preload("res://assets/ui/icons/icon_tab_fish.png"),
	preload("res://assets/ui/icons/icon_menu_creatures.png"),
	preload("res://assets/ui/icons/icon_menu_feats.png"),
]
const TAB_HELP: Array[String] = [
	"YOUR LEVEL, EXPERIENCE AND STATS. SPEND YOUR POINTS HERE.",
	"EVERY ITEM YOU CAN KEEP, AND WHAT IT DOES.",
	"YOUR GEAR STEP BY STEP, AND WHERE TO LOOK FOR THE NEXT STEP.",
	"EVERY QUEST YOU HAVE HEARD OF: WHAT TO DO NEXT, AND WHERE.",
	"THE FISH IN YOUR BAG, WHAT THEY ARE WORTH, AND YOUR FISH LOG.",
	"EVERY KIND OF CREATURE, AND HOW MANY OF EACH YOU HAVE BEATEN.",
	"GOALS TO EARN ON YOUR ADVENTURE, AND HOW FAR ALONG YOU ARE.",
]
## The tabs: their top, height, the space round a tab's picture and name,
## the width of a tab without its name, and the gap between two tabs.
const TAB_TOP := 4.0
const TAB_HEIGHT := 18.0
const TAB_PAD := 5.0
const SMALL_TAB := 22.0
const TAB_GAP := 3.0
## The panel the pages sit on, the X that closes the screen, and the top of
## the bar of keys.
const PANEL := Rect2(3, 22, 314, 145)
const CLOSE_BOX := Rect2(300, 4, 16, 16)
const KEYS_TOP := 169.0
## What the mouse can point at besides the spots of a page.
const NOTHING := -1
const CLOSE := -2
const BACK_TOP := Color(0.11, 0.07, 0.2)
const BACK_BOTTOM := Color(0.04, 0.03, 0.09)
const PANEL_COLOR := Color(0.08, 0.055, 0.15)
const TAB_COLOR := Color(0.07, 0.05, 0.13)
const EDGE := Color(0.5, 0.4, 0.75)
const DARK_EDGE := Color(0.03, 0.02, 0.07)
const GOLD := Color(1.0, 0.82, 0.3)
const GOLD_LIGHT := Color(1.0, 0.95, 0.65)
const MUTED := Color(0.62, 0.58, 0.78)
const KEY_COLOR := Color(0.86, 0.85, 0.94)
const KEY_TEXT := Color(0.1, 0.07, 0.18)
const WORDS_COLOR := Color(0.85, 0.85, 0.95)

## The page shown last: the bag button opens the screen on it again.
static var last_tab: int = Tab.HERO

var _tab: int = Tab.HERO
var _age: float = 0.0
var _tab_boxes: Array[Rect2] = []
var _tab_labels: Array[PixelText] = []
## Where the focus was on each page, or -1 for a page not shown yet.
var _focus_of: Array[int] = []
## A tab number, CLOSE or NOTHING: what the mouse points at besides spots.
var _hovered: int = NOTHING
## True while the spot in focus shows its tip: the mouse is on it, or the
## focus was moved there with the keys. A page opens without a tip.
var _pointing: bool = false
var _key_labels: Array[PixelText] = []
var _keycaps: Array[Rect2] = []

@onready var _back: Node2D = $Back
@onready var _front: Node2D = $Front
@onready var _tip: InfoTip = $Tip
@onready var _pages: Array[ScreenPage] = [
	$Pages/HeroPage as ScreenPage,
	$Pages/ItemsPage as ScreenPage,
	$Pages/UpgradesPage as ScreenPage,
	$Pages/QuestsPage as ScreenPage,
	$Pages/FishPage as ScreenPage,
	$Pages/CreaturesPage as ScreenPage,
	$Pages/FeatsPage as ScreenPage,
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_back.draw.connect(_draw_back)
	_front.draw.connect(_draw_front)
	_focus_of.resize(_pages.size())
	_focus_of.fill(-1)
	for i: int in TAB_NAMES.size():
		var label := PixelText.new()
		label.text = TAB_NAMES[i]
		_back.add_child(label)
		_tab_labels.append(label)
	show_tab(last_tab)


func _process(delta: float) -> void:
	_age += delta
	_back.queue_redraw()
	_front.queue_redraw()


func _input(event: InputEvent) -> void:
	# F11 / Alt+Enter still switch full screen (the Settings autoload).
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouse:
		_handle_mouse(event as InputEventMouse)
		return
	# Keys and buttons: the tip follows the focus again, not the mouse.
	if event.is_pressed() and _hovered != NOTHING:
		_hovered = NOTHING
		_show_tip()
	if (
		event.is_action_pressed(&"bag")
		or event.is_action_pressed(&"pause")
		or event.is_action_pressed(&"ui_cancel")
	):
		close()
	elif _is_key(event, KEY_Q) or _is_button(event, JOY_BUTTON_LEFT_SHOULDER):
		_change_tab(-1)
	elif _is_key(event, KEY_E) or _is_button(event, JOY_BUTTON_RIGHT_SHOULDER):
		_change_tab(1)
	elif _number_key(event) >= 0:
		_pick_tab(_number_key(event))
	elif _pressed(event, &"ui_left", &"move_left"):
		_step(Vector2.LEFT)
	elif _pressed(event, &"ui_right", &"move_right"):
		_step(Vector2.RIGHT)
	elif _pressed(event, &"ui_up", &"move_up"):
		_step(Vector2.UP)
	elif _pressed(event, &"ui_down", &"move_down"):
		_step(Vector2.DOWN)
	elif event.is_action_pressed(&"ui_accept"):
		_use(get_page().focused)


func close() -> void:
	if is_queued_for_deletion():
		return
	Sound.play(&"menu_back", 0.0)
	closed.emit()
	queue_free()


## Shows a page (a Tab: HERO, ITEMS, UPGRADES, QUESTS, FISH, CREATURES or
## FEATS).
func show_tab(tab: int) -> void:
	_tab = clampi(tab, 0, _pages.size() - 1)
	last_tab = _tab
	for i: int in _pages.size():
		var shown := i == _tab
		_pages[i].visible = shown
		_pages[i].process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
	var page := get_page()
	page.refresh()
	if _focus_of[_tab] < 0:
		_focus_of[_tab] = page.start_spot()
	page.set_focus(_focus_of[_tab])
	_hovered = NOTHING
	_pointing = false
	_lay_out_tabs()
	_make_key_bar()
	_show_tip()


## The page shown now (a Tab).
func get_tab() -> int:
	return _tab


func get_page() -> ScreenPage:
	return _pages[_tab]


## Puts the focus on spot number index of the page shown, and shows its tip.
func focus_spot(index: int) -> void:
	var page := get_page()
	page.set_focus(index)
	_focus_of[_tab] = page.focused
	_pointing = true
	_show_tip()


## Puts the focus on the spot named id (an item, a fish, a stat) of the page
## shown. Returns false when the page has no such spot.
func focus_id(id: StringName) -> bool:
	var index := get_page().find_spot(id)
	if index >= 0:
		focus_spot(index)
	return index >= 0


## The page's own words and then the tip (the tests read them).
func shown_text() -> String:
	return get_page().shown_text() + "\n" + _tip.shown_text()


## The words of the tip shown now.
func tip_text() -> String:
	return _tip.shown_text()


func get_tip() -> InfoTip:
	return _tip


## Where the tab of a page is.
func tab_rect(tab: int) -> Rect2:
	return _tab_boxes[tab] if tab >= 0 and tab < _tab_boxes.size() else Rect2()


## The mouse points at this spot of the 320 x 180 grid: a spot of the page
## gets the focus and shows its tip; a tab or the X shows its own tip; with
## the mouse on none of them no tip is shown.
func hover(point: Vector2) -> void:
	var page := get_page()
	var spot := page.spot_at(point)
	var before := _hovered
	_hovered = _thing_at(point)
	if spot >= 0 and _hovered == NOTHING:
		if spot != page.focused:
			Sound.play(&"menu_move", 0.0)
		if spot != page.focused or not _pointing:
			focus_spot(spot)
	elif _hovered != before or _pointing:
		_pointing = false
		_show_tip()


## A click at this spot of the 320 x 180 grid: a tab shows its page, the X
## closes the screen, a spot of the page is used (a stat gets a point).
func click(point: Vector2) -> void:
	hover(point)
	var spot := get_page().spot_at(point)
	if _hovered >= 0:
		_pick_tab(_hovered)
	elif _hovered == CLOSE:
		close()
	elif spot >= 0:
		_use(spot)


# The tab in front shows its picture and its name, the others only their
# picture (their tips tell their names), so that all seven fit.
func _lay_out_tabs() -> void:
	var widths: Array[float] = []
	var total := 0.0
	for i: int in TAB_NAMES.size():
		var width := SMALL_TAB
		if i == _tab:
			width = roundf(TAB_PAD * 2.0 + 10.0 + 4.0 + _tab_labels[i].get_text_size().x)
		widths.append(width)
		total += width + (TAB_GAP if i > 0 else 0.0)
		_tab_labels[i].visible = i == _tab
	_tab_boxes.clear()
	var x := roundf((CLOSE_BOX.position.x - total) / 2.0)
	for i: int in widths.size():
		var box := Rect2(x, TAB_TOP, widths[i], TAB_HEIGHT)
		_tab_boxes.append(box)
		_tab_labels[i].position = box.position + Vector2(TAB_PAD + 14.0, 5.0)
		x += widths[i] + TAB_GAP


# The bar of keys at the bottom, made again for each page: each part is a
# row of keys (drawn as keycaps) and what they do.
func _make_key_bar() -> void:
	for label: PixelText in _key_labels:
		label.queue_free()
	_key_labels.clear()
	_keycaps.clear()
	var parts: Array[Array] = [[["Q", "E"], "PAGE"], [["ARROWS"], "MOVE"]]
	if get_page().use_words() != "":
		parts.append([["ENTER"], get_page().use_words()])
	parts.append([[Controls.describe_short(&"bag", 1), "ESC"], "CLOSE"])
	parts.append([["MOUSE"], "INFO"])
	var x := 0.0
	var items: Array[PixelText] = []
	for part: Array in parts:
		for key: Variant in part[0]:
			var cap := _add_key_label(str(key), KEY_TEXT)
			_keycaps.append(Rect2(x, KEYS_TOP, cap.get_text_size().x + 4.0, 9.0))
			cap.position = Vector2(x + 2.0, KEYS_TOP + 1.0)
			x += cap.get_text_size().x + 6.0
			items.append(cap)
		var words := _add_key_label(str(part[1]), WORDS_COLOR)
		words.position = Vector2(x, KEYS_TOP + 1.0)
		x += words.get_text_size().x + 9.0
		items.append(words)
	# Centred on the screen.
	var shift := roundf((320.0 - (x - 9.0)) / 2.0)
	for label: PixelText in items:
		label.position.x += shift
	for i: int in _keycaps.size():
		_keycaps[i].position.x += shift


func _add_key_label(words: String, color: Color) -> PixelText:
	var label := PixelText.new()
	label.text = words
	label.color = color
	label.shadow = color != KEY_TEXT
	_front.add_child(label)
	_key_labels.append(label)
	return label


func _handle_mouse(event: InputEventMouse) -> void:
	var point := (_back.make_input_local(event) as InputEventMouse).position
	hover(point)
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	match button.button_index:
		MOUSE_BUTTON_LEFT:
			click(point)
		MOUSE_BUTTON_WHEEL_UP:
			_wheel(point, -1)
		MOUSE_BUTTON_WHEEL_DOWN:
			_wheel(point, 1)


# The wheel over a page with a long list scrolls it; anywhere else it
# changes the page.
func _wheel(point: Vector2, step: int) -> void:
	var page := get_page()
	if PANEL.has_point(point) and page.scroll(step):
		focus_spot(page.focused)
		hover(point)
	else:
		_change_tab(step)


# A tab number, CLOSE or NOTHING.
func _thing_at(point: Vector2) -> int:
	if CLOSE_BOX.has_point(point):
		return CLOSE
	for i: int in _tab_boxes.size():
		if _tab_boxes[i].has_point(point):
			return i
	return NOTHING


func _change_tab(step: int) -> void:
	_pick_tab(wrapi(_tab + step, 0, _pages.size()))


func _pick_tab(tab: int) -> void:
	if tab == _tab:
		return
	Sound.play(&"menu_select", 0.0)
	show_tab(tab)


# Moves the focus that way: where the page says, or to the nearest spot.
func _step(direction: Vector2) -> void:
	var page := get_page()
	var best := page.step_from(page.focused, direction)
	if best == ScreenPage.FIND_NEAREST:
		best = _nearest(page, direction)
	if best >= 0:
		Sound.play(&"menu_move", 0.0)
		focus_spot(best)


# The nearest spot that way. Sideways only spots no further off to the side
# than ahead count; up and down take the nearest spot above or below,
# however far to the side.
func _nearest(page: ScreenPage, direction: Vector2) -> int:
	var from := page.spot_rect(page.focused).get_center()
	var best := -1
	var best_score := INF
	for i: int in page.spot_count():
		if i == page.focused:
			continue
		var offset := page.spot_rect(i).get_center() - from
		var ahead := offset.dot(direction)
		var side := absf(offset.dot(Vector2(direction.y, direction.x)))
		if ahead < 1.0 or (direction.y == 0.0 and side > ahead):
			continue
		var score := ahead + side * 2.5
		if score < best_score:
			best_score = score
			best = i
	return best


func _use(index: int) -> void:
	if get_page().use(index):
		_pointing = true
		_show_tip()


# The tip of what the mouse points at (a tab or the X), else of the spot in
# focus while it is pointed at, else none.
func _show_tip() -> void:
	if _hovered >= 0:
		var words := TAB_HELP[_hovered]
		if _hovered == Tab.HERO and HeroStats.points > 0:
			words += " YOU HAVE A POINT TO SPEND!"
		var tab_tip := {
			"icon": TAB_ICONS[_hovered],
			"title": TAB_NAMES[_hovered],
			"text": words,
			"hint": "CLICK, OR PRESS %d" % (_hovered + 1),
			"color": GOLD,
		}
		_tip.show_tip(_tab_boxes[_hovered], tab_tip)
	elif _hovered == CLOSE:
		var back := "THE PAUSE MENU" if get_parent() is PauseMenu else "THE GAME"
		var close_tip := {
			"title": "CLOSE",
			"text": "BACK TO %s." % back,
			"hint": "CLICK, OR PRESS %s OR ESC" % Controls.describe_short(&"bag", 1),
			"color": GOLD,
		}
		_tip.show_tip(CLOSE_BOX, close_tip)
	elif _pointing:
		var page := get_page()
		_tip.show_tip(page.spot_rect(page.focused), page.tip(page.focused))
	else:
		_tip.hide_tip()


func _pressed(event: InputEvent, ui_action: StringName, move_action: StringName) -> bool:
	return event.is_action_pressed(ui_action, true) or event.is_action_pressed(move_action, true)


func _is_key(event: InputEvent, keycode: int) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.physical_keycode == keycode


func _is_button(event: InputEvent, button: JoyButton) -> bool:
	var pad := event as InputEventJoypadButton
	return pad != null and pad.pressed and pad.button_index == button


# 0 to 6 for the keys 1 to 7, else -1.
func _number_key(event: InputEvent) -> int:
	for i: int in _pages.size():
		if _is_key(event, KEY_1 + i):
			return i
	return -1


func _draw_back() -> void:
	var bands := 18
	for band: int in bands:
		var color := BACK_TOP.lerp(BACK_BOTTOM, float(band) / (bands - 1))
		_back.draw_rect(Rect2(0, band * 10, 320, 10), color)
	# Faint stars that twinkle.
	for i: int in 26:
		var spot := Vector2((i * 97 + 13) % 320, (i * 53 + 7) % 180)
		var twinkle := 0.5 + 0.5 * sin(_age * 1.7 + i * 2.3)
		_back.draw_rect(Rect2(spot, Vector2.ONE), Color(0.8, 0.75, 1.0, 0.08 + 0.18 * twinkle))
	_back.draw_rect(PANEL.grow(1.0), DARK_EDGE)
	_back.draw_rect(PANEL, PANEL_COLOR)
	_back.draw_rect(PANEL.grow(-0.5), EDGE.darkened(0.3), false, 1.0)
	for i: int in _tab_boxes.size():
		_draw_tab(i)
	_draw_close()


func _draw_tab(index: int) -> void:
	var box := _tab_boxes[index]
	var shown := index == _tab
	var hovered := index == _hovered
	if shown:
		# The tab in front joins the panel below it.
		box.size.y += 2.0
	_back.draw_rect(box.grow(1.0), DARK_EDGE)
	var fill := PANEL_COLOR if shown else TAB_COLOR.lerp(PANEL_COLOR, 0.5 if hovered else 0.0)
	_back.draw_rect(box, fill)
	var edge := GOLD if shown else (EDGE if hovered else EDGE.darkened(0.35))
	_back.draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), edge)
	_back.draw_rect(Rect2(box.position, Vector2(1, box.size.y)), edge.darkened(0.2))
	_back.draw_rect(Rect2(box.end.x - 1, box.position.y, 1, box.size.y), edge.darkened(0.2))
	var tint := Color.WHITE if shown or hovered else Color(1, 1, 1, 0.55)
	var icon_x := TAB_PAD if shown else (box.size.x - 10.0) / 2.0
	_back.draw_texture(TAB_ICONS[index], box.position + Vector2(icon_x, 4), tint)
	_tab_labels[index].color = GOLD_LIGHT if shown else (Color.WHITE if hovered else MUTED)
	if index == Tab.HERO and HeroStats.points > 0:
		# A gem that pulses on the HERO tab while there is a point to spend.
		var pulse := 0.5 + 0.5 * sin(_age * 5.0)
		var centre := Vector2(box.end.x - 2, box.position.y + 1)
		var gem := PackedVector2Array(
			[
				centre + Vector2(0, -3 - pulse),
				centre + Vector2(3 + pulse, 0),
				centre + Vector2(0, 3 + pulse),
				centre + Vector2(-3 - pulse, 0)
			]
		)
		_back.draw_colored_polygon(gem, GOLD.lerp(GOLD_LIGHT, pulse))


# The X in the corner that closes the screen.
func _draw_close() -> void:
	var box := CLOSE_BOX
	var hovered := _hovered == CLOSE
	_back.draw_rect(box.grow(1.0), DARK_EDGE)
	_back.draw_rect(box, Color(0.45, 0.12, 0.2) if hovered else TAB_COLOR)
	_back.draw_rect(box.grow(-0.5), GOLD if hovered else EDGE.darkened(0.2), false, 1.0)
	var color := Color.WHITE if hovered else MUTED
	for i: int in 8:
		_back.draw_rect(Rect2(box.position + Vector2(4 + i, 4 + i), Vector2(1, 1)), color)
		_back.draw_rect(Rect2(box.position + Vector2(11 - i, 4 + i), Vector2(1, 1)), color)


# The gold frame round the spot in focus, and the keycaps of the bar.
func _draw_front() -> void:
	for cap: Rect2 in _keycaps:
		_front.draw_rect(cap.grow(1.0), DARK_EDGE)
		_front.draw_rect(cap, KEY_COLOR)
		_front.draw_rect(
			Rect2(cap.position.x, cap.end.y - 1, cap.size.x, 1), KEY_COLOR.darkened(0.35)
		)
	var page := get_page()
	if page.spot_count() == 0:
		return
	var box := page.spot_rect(page.focused).grow(2.0)
	if not _pointing:
		# Nothing is pointed at: a faint frame marks where the keys start.
		_front.draw_rect(box.grow(-0.5), Color(GOLD, 0.3), false, 1.0)
		return
	var pulse := 0.55 + 0.45 * sin(_age * 6.0)
	_front.draw_rect(box.grow(1.0), DARK_EDGE, false, 1.0)
	var line := GOLD
	line.a = 0.5 + 0.5 * pulse
	_front.draw_rect(box.grow(-0.5), line, false, 1.0)
	# Bright corners, a little bigger while they pulse.
	var arm := 4.0 + roundf(pulse)
	for corner: Vector2 in [
		box.position,
		Vector2(box.end.x, box.position.y),
		box.end,
		Vector2(box.position.x, box.end.y)
	]:
		var x_dir := -1.0 if corner.x > box.get_center().x else 1.0
		var y_dir := -1.0 if corner.y > box.get_center().y else 1.0
		var x_from := minf(corner.x, corner.x + x_dir * arm)
		var y_from := minf(corner.y, corner.y + y_dir * arm)
		var x_edge := corner.x - (2.0 if x_dir < 0.0 else 0.0)
		var y_edge := corner.y - (2.0 if y_dir < 0.0 else 0.0)
		_front.draw_rect(Rect2(x_from, y_edge, arm, 2), GOLD_LIGHT)
		_front.draw_rect(Rect2(x_edge, y_from, 2, arm), GOLD_LIGHT)
