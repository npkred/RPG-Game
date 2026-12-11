class_name FurnitureCatalog
extends TableGame
## Juniper's catalogue at Hearth & Home, the furniture shop on Market Row:
## every piece of furniture there is (data/world/furniture.json), in three
## pages: FLOOR, RUGS and WALL. Talking to Juniper opens it
## (src/entities/npcs/card_dealer.gd); the world waits.
##
## Arrows (or the mouse) choose a piece, Q / E (or a click on a page's name)
## turn the page, the sword button (or a click) buys the chosen piece. A
## bought piece goes into the furniture bag (src/core/decor.gd); the hero
## places it at the planning desk in the cottage. The box on the right shows
## the chosen piece, its price and how many the hero has. Esc leaves.

const COLUMNS := 8
const ROWS := 5
const PITCH := 26
const GRID := Vector2(10, 32)
const SIDE := Rect2(224, 32, 88, 132)
const PAGES: Array[StringName] = [Decor.FLOOR, Decor.RUG, Decor.WALL]
const PAGE_NAMES: Array[String] = ["FLOOR", "RUGS", "WALL"]
const BACK_COLOR := Color(0.16, 0.1, 0.07, 0.97)
const FRAME_COLOR := Color(0.85, 0.62, 0.32)
const SLOT_COLOR := Color(0.27, 0.18, 0.12)
const PICKED_COLOR := Color(1.0, 0.85, 0.35)
const TITLE_COLOR := Color(1.0, 0.9, 0.65)
const TEXT_COLOR := Color(0.95, 0.9, 0.82)
const DIM_COLOR := Color(0.7, 0.62, 0.55)
const GOOD_COLOR := Color(0.6, 1.0, 0.55)
const SHORT_COLOR := Color(1.0, 0.5, 0.42)
## Letters on one line of the box on the right.
const LINE_LETTERS := 19

## The page shown: Decor.FLOOR, Decor.RUG or Decor.WALL.
var page: StringName = Decor.FLOOR
## The chosen piece: its number on the page.
var index: int = 0

var _canvas: Node2D = null
var _purse: PixelText = null
var _name: PixelText = null
var _price: PixelText = null
var _owned: PixelText = null
var _words: PixelText = null
var _hint: PixelText = null
var _tabs: Array[PixelText] = []
var _note: String = ""
var _note_color: Color = Color.WHITE
var _note_time: float = 0.0


func _ready() -> void:
	_build()
	Sound.play(&"menu_select", 0.0)


func _process(delta: float) -> void:
	_note_time = maxf(_note_time - delta, 0.0)
	_show()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if _is_leave(event):
		stop()
		return
	if event is InputEventMouseMotion:
		var hovered := _slot_at(_canvas.get_local_mouse_position())
		if hovered >= 0 and hovered != index:
			index = hovered
			Sound.play(&"menu_move", 0.0)
		return
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_click(_canvas.get_local_mouse_position())
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode in [KEY_Q, KEY_E]:
		turn_page(-1 if key.keycode == KEY_Q else 1)
		return
	for step: Array in [
		[&"move_left", -1], [&"move_right", 1], [&"move_up", -COLUMNS], [&"move_down", COLUMNS]
	]:
		if event.is_action_pressed(step[0], true):
			var to := index + int(step[1])
			if to >= 0 and to < ids().size():
				index = to
				Sound.play(&"menu_move", 0.0)
			return
	if _is_press(event) and not event.is_echo():
		buy()


## The pieces on the page shown, in order.
func ids() -> Array[StringName]:
	var list: Array[StringName] = []
	for entry: Dictionary in Decor.pieces():
		if StringName(str(entry.get("kind", ""))) == page:
			list.append(StringName(str(entry.get("id", ""))))
	return list


## The chosen piece.
func chosen() -> StringName:
	var list := ids()
	return list[index] if index < list.size() else &""


## Turns to the next page (1) or the one before (-1).
func turn_page(step: int) -> void:
	page = PAGES[posmod(PAGES.find(page) + step, PAGES.size())]
	index = 0
	Sound.play(&"menu_move", 0.0)


## Chooses a piece by its id (turning to its page). Returns false if there is
## no such piece.
func choose(id: StringName) -> bool:
	if Decor.piece(id).is_empty():
		return false
	page = Decor.kind_of(id)
	index = ids().find(id)
	return true


## Buys the chosen piece. Returns true if it was bought.
func buy() -> bool:
	var id := chosen()
	if id == &"":
		return false
	if Decor.buy(id):
		Sound.play(&"purchase", 0.0)
		_tell("BOUGHT! IT WAITS IN YOUR FURNITURE BAG.", GOOD_COLOR)
		return true
	Sound.play(&"locked", 0.0)
	if Decor.count_owned(id) >= Decor.MAX_OWNED:
		_tell("YOUR BAG HOLDS NO MORE OF THESE.", SHORT_COLOR)
	else:
		_tell("NOT ENOUGH COINS.", SHORT_COLOR)
	return false


## The texts on the screen, for the tests.
func shown_text() -> String:
	return "\n".join([_name.text, _price.text, _owned.text, _words.text, _hint.text])


func _tell(text: String, color: Color) -> void:
	_note = text
	_note_color = color
	_note_time = 2.0


func _slot_rect(i: int) -> Rect2:
	var spot := GRID + Vector2(i % COLUMNS, floorf(i / float(COLUMNS))) * PITCH
	return Rect2(spot, Vector2(PITCH - 2, PITCH - 2))


func _slot_at(point: Vector2) -> int:
	for i: int in mini(ids().size(), COLUMNS * ROWS):
		if _slot_rect(i).has_point(point):
			return i
	return -1


func _tab_rect(i: int) -> Rect2:
	return Rect2(10 + i * 44, 18, 42, 11)


func _click(point: Vector2) -> void:
	for i: int in PAGES.size():
		if _tab_rect(i).has_point(point):
			if PAGES[i] != page:
				turn_page(i - PAGES.find(page))
			return
	var slot := _slot_at(point)
	if slot >= 0:
		index = slot
		buy()


# How many of the piece the hero has: in the bag and in the cottage.
func _how_many(id: StringName) -> int:
	var count := Decor.count_owned(id)
	for spot: Dictionary in Decor.placed:
		if spot["id"] == id:
			count += 1
	return count


func _show() -> void:
	var id := chosen()
	var entry := Decor.piece(id)
	var price := int(entry.get("price", 0))
	_purse.text = "COINS %d" % GameState.coins
	_name.text = _wrap(str(entry.get("name", "")))
	var lines := _name.text.count("\n") + 1
	_price.position.y = SIDE.position.y + 76 + lines * 9
	_price.text = "PRICE: %d" % price
	_price.color = GOOD_COLOR if GameState.coins >= price else SHORT_COLOR
	_owned.position.y = _price.position.y + 9
	_owned.text = "YOU HAVE: %d" % _how_many(id)
	_words.position.y = _owned.position.y + 12
	_words.text = _wrap(str(entry.get("text", "")))
	for i: int in _tabs.size():
		_tabs[i].color = PICKED_COLOR if PAGES[i] == page else DIM_COLOR
	if _note_time > 0.0:
		_hint.text = _note
		_hint.color = _note_color
	else:
		var buy_key := Controls.short_name(&"attack")
		_hint.text = "ARROWS: CHOOSE   Q / E: PAGE   %s: BUY   ESC: LEAVE" % buy_key
		_hint.color = DIM_COLOR
	_canvas.queue_redraw()


# The words broken into lines that fit the box on the right.
func _wrap(text: String) -> String:
	var lines := PackedStringArray()
	var line := ""
	for word: String in text.split(" ", false):
		if line != "" and line.length() + 1 + word.length() > LINE_LETTERS:
			lines.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	if line != "":
		lines.append(line)
	return "\n".join(lines)


func _build() -> void:
	_canvas = Node2D.new()
	add_child(_canvas)
	_canvas.draw.connect(_draw_catalog)
	_text(Vector2(12, 6), "HEARTH & HOME: FURNITURE", TITLE_COLOR)
	_purse = _text(Vector2(240, 6), "", Color(1, 0.9, 0.5))
	for i: int in PAGES.size():
		var tab := _text(_tab_rect(i).get_center() - Vector2(0, 4), PAGE_NAMES[i], DIM_COLOR)
		tab.centered = true
		_tabs.append(tab)
	_name = _text(SIDE.position + Vector2(4, 74), "", TITLE_COLOR)
	_price = _text(SIDE.position + Vector2(4, 0), "", GOOD_COLOR)
	_owned = _text(SIDE.position + Vector2(4, 0), "", TEXT_COLOR)
	_words = _text(SIDE.position + Vector2(4, 0), "", DIM_COLOR)
	_hint = _text(Vector2(160, 168), "", DIM_COLOR)
	_hint.centered = true


func _text(at: Vector2, text: String, color: Color) -> PixelText:
	var label := PixelText.new()
	label.position = at
	label.text = text
	label.color = color
	label.z_index = 1
	_canvas.add_child(label)
	return label


func _draw_catalog() -> void:
	_canvas.draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.45))
	_canvas.draw_rect(Rect2(4, 2, 312, 176), FRAME_COLOR)
	_canvas.draw_rect(Rect2(6, 4, 308, 172), BACK_COLOR)
	for i: int in PAGES.size():
		var box := _tab_rect(i)
		_canvas.draw_rect(box, SLOT_COLOR if PAGES[i] != page else Color(0.45, 0.3, 0.16))
	var list := ids()
	for i: int in mini(list.size(), COLUMNS * ROWS):
		var box := _slot_rect(i)
		_canvas.draw_rect(box.grow(1), PICKED_COLOR if i == index else SLOT_COLOR)
		_canvas.draw_rect(box, Color(0.2, 0.13, 0.09))
		var affordable := GameState.coins >= int(Decor.piece(list[i]).get("price", 0))
		var tint := Color.WHITE if affordable else Color(1, 1, 1, 0.45)
		_canvas.draw_texture(Decor.icon(list[i]), box.position, tint)
	_canvas.draw_rect(SIDE, Color(0.24, 0.16, 0.1))
	var id := chosen()
	if id == &"":
		return
	var region := Decor.region_of(id)
	var size := region.size
	if size.x > SIDE.size.x - 8 or size.y > 66:
		size *= 0.5
	var spot := SIDE.position + Vector2((SIDE.size.x - size.x) / 2.0, 70 - size.y)
	_canvas.draw_texture_rect_region(Decor.SHEET, Rect2(spot, size), region)
