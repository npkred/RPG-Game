class_name OutfitRack
extends TableGame
## The clothes rack at Hearth & Home, the furniture shop on Market Row: the
## outfits that dye Hydra's hair, suit and boots (data/items/outfits.json,
## src/core/outfits.gd). Using the rack opens it
## (src/entities/npcs/card_dealer.gd); the world waits.
##
## The list on the left shows the outfits on the rack, with their colours and
## whether Hydra wears one, owns one or what it costs. More come in as the
## story goes on. The box on the right shows Hydra in the chosen outfit,
## turning round. Arrows (or the mouse) choose an outfit; the sword button
## (or a click) buys it and puts it on, or puts on one already owned. Esc
## leaves.

const LIST := Rect2(10, 22, 178, 142)
const ROW_HEIGHT := 15
const SIDE := Rect2(194, 22, 118, 142)
## Where Hydra's feet stand in the box on the right.
const FEET := Vector2(253, 98)
const HERO_FRAMES: SpriteFrames = preload("res://assets/sprites/player/hero_frames.tres")
const FACINGS: Array[StringName] = [&"idle_down", &"idle_side", &"idle_up", &"idle_side"]
const TURN_TIME := 1.1
const BACK_COLOR := Color(0.16, 0.1, 0.07, 0.97)
const FRAME_COLOR := Color(0.85, 0.62, 0.32)
const ROW_COLOR := Color(0.24, 0.16, 0.1)
const PICKED_COLOR := Color(1.0, 0.85, 0.35)
const TITLE_COLOR := Color(1.0, 0.9, 0.65)
const TEXT_COLOR := Color(0.95, 0.9, 0.82)
const DIM_COLOR := Color(0.7, 0.62, 0.55)
const GOOD_COLOR := Color(0.6, 1.0, 0.55)
const SHORT_COLOR := Color(1.0, 0.5, 0.42)
const WORN_COLOR := Color(0.55, 0.85, 1.0)
## Letters on one line of the box on the right.
const LINE_LETTERS := 23

## The chosen outfit: its place in the list.
var index: int = 0

var _canvas: Node2D = null
var _hero: AnimatedSprite2D = null
var _purse: PixelText = null
var _name: PixelText = null
var _state: PixelText = null
var _words: PixelText = null
var _hint: PixelText = null
var _row_names: Array[PixelText] = []
var _row_states: Array[PixelText] = []
var _turn: int = 0
# The outfit the picture of Hydra is dyed in.
var _dyed_for: StringName = &""
var _turn_time: float = TURN_TIME
var _note: String = ""
var _note_color: Color = Color.WHITE
var _note_time: float = 0.0


func _ready() -> void:
	_build()
	index = maxi(ids().find(Outfits.worn), 0)
	Sound.play(&"menu_select", 0.0)
	_show()


func _process(delta: float) -> void:
	_note_time = maxf(_note_time - delta, 0.0)
	_turn_time -= delta
	if _turn_time <= 0.0:
		_turn_time = TURN_TIME
		_turn = (_turn + 1) % FACINGS.size()
		_hero.play(FACINGS[_turn])
		_hero.flip_h = _turn == 3
	_show()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if _is_leave(event):
		stop()
		return
	if event is InputEventMouseMotion:
		var hovered := _row_at(_canvas.get_local_mouse_position())
		if hovered >= 0 and hovered != index:
			index = hovered
			Sound.play(&"menu_move", 0.0)
		return
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var row := _row_at(_canvas.get_local_mouse_position())
			if row >= 0:
				index = row
				use()
		return
	for step: Array in [[&"move_up", -1], [&"move_down", 1]]:
		if event.is_action_pressed(step[0], true):
			var to := index + int(step[1])
			if to >= 0 and to < ids().size():
				index = to
				Sound.play(&"menu_move", 0.0)
			return
	if _is_press(event) and not event.is_echo():
		use()


## The outfits on the rack, in order.
func ids() -> Array[StringName]:
	return Outfits.offered()


## The chosen outfit.
func chosen() -> StringName:
	var list := ids()
	return list[index] if index < list.size() else &""


## Chooses an outfit by its id. Returns false if it is not on the rack.
func choose(id: StringName) -> bool:
	var at := ids().find(id)
	if at < 0:
		return false
	index = at
	_show()
	return true


## Puts on the chosen outfit, buying it first if the hero does not own it.
## Returns true if Hydra wears it now.
func use() -> bool:
	var id := chosen()
	if id == &"":
		return false
	if Outfits.worn == id:
		Sound.play(&"menu_move", 0.0)
		_tell("YOU ARE WEARING IT ALREADY.", WORN_COLOR)
		return true
	if Outfits.owns(id):
		Outfits.wear(id)
		Sound.play(&"menu_select", 0.0)
		_tell("A NEW LOOK!", GOOD_COLOR)
		return true
	if Outfits.buy(id):
		Outfits.wear(id)
		Sound.play(&"purchase", 0.0)
		_tell("BOUGHT AND PUT ON. LOOKING GOOD!", GOOD_COLOR)
		return true
	Sound.play(&"locked", 0.0)
	_tell("NOT ENOUGH COINS.", SHORT_COLOR)
	return false


## The texts on the screen, for the tests.
func shown_text() -> String:
	var rows := PackedStringArray()
	for i: int in _row_names.size():
		if _row_names[i].visible:
			rows.append(_row_names[i].text + " " + _row_states[i].text)
	return "\n".join([_name.text, _state.text, _words.text, _hint.text, "\n".join(rows)])


## The hero picture in the box on the right, for the tests.
func preview() -> AnimatedSprite2D:
	return _hero


func _tell(text: String, color: Color) -> void:
	_note = text
	_note_color = color
	_note_time = 2.0


func _row_rect(i: int) -> Rect2:
	return Rect2(LIST.position + Vector2(2, 2 + i * ROW_HEIGHT), Vector2(LIST.size.x - 4, 13))


func _row_at(point: Vector2) -> int:
	for i: int in mini(ids().size(), _row_names.size()):
		if _row_rect(i).has_point(point):
			return i
	return -1


# WEARING, OWNED, FREE or the price of an outfit.
func _state_text(id: StringName) -> String:
	if Outfits.worn == id:
		return "WEARING"
	if Outfits.owns(id):
		return "OWNED"
	var price := Outfits.price(id)
	return "FREE" if price == 0 else "%d COINS" % price


func _state_color(id: StringName) -> Color:
	if Outfits.worn == id:
		return WORN_COLOR
	if Outfits.owns(id):
		return TEXT_COLOR
	return GOOD_COLOR if GameState.coins >= Outfits.price(id) else SHORT_COLOR


func _show() -> void:
	var list := ids()
	index = clampi(index, 0, maxi(list.size() - 1, 0))
	var id := chosen()
	var entry := Outfits.find(id)
	_purse.text = "COINS %d" % GameState.coins
	for i: int in _row_names.size():
		var shown := i < list.size()
		_row_names[i].visible = shown
		_row_states[i].visible = shown
		if not shown:
			continue
		_row_names[i].text = str(Outfits.find(list[i]).get("name", ""))
		_row_names[i].color = PICKED_COLOR if i == index else TEXT_COLOR
		_row_states[i].text = _state_text(list[i])
		_row_states[i].color = _state_color(list[i])
		_row_states[i].position.x = _row_rect(i).end.x - 3 - _row_states[i].get_text_size().x
	_name.text = str(entry.get("name", ""))
	_state.text = _state_text(id)
	_state.color = _state_color(id)
	_words.text = _wrap(str(entry.get("text", "")))
	if _dyed_for != id:
		_dyed_for = id
		Outfits.dye(_hero.material as ShaderMaterial, id)
	if _note_time > 0.0:
		_hint.text = _note
		_hint.color = _note_color
	else:
		var press := Controls.short_name(&"attack")
		_hint.text = "ARROWS: CHOOSE   %s: BUY / WEAR   ESC: LEAVE" % press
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
	_canvas.draw.connect(_draw_rack)
	_text(Vector2(12, 6), "HEARTH & HOME: CLOTHES RACK", TITLE_COLOR)
	_purse = _text(Vector2(240, 6), "", Color(1, 0.9, 0.5))
	for i: int in int(LIST.size.y / ROW_HEIGHT):
		var row := _row_rect(i)
		_row_names.append(_text(row.position + Vector2(26, 3), "", TEXT_COLOR))
		_row_states.append(_text(row.position + Vector2(120, 3), "", TEXT_COLOR))
	_hero = AnimatedSprite2D.new()
	_hero.name = "Hero"
	_hero.sprite_frames = HERO_FRAMES
	_hero.offset = Vector2(0, -46)
	_hero.position = FEET
	_hero.material = Outfits.dyed_material(Outfits.worn)
	_hero.z_index = 1
	_canvas.add_child(_hero)
	_hero.play(FACINGS[0])
	_name = _text(Vector2(SIDE.get_center().x, FEET.y + 6), "", TITLE_COLOR)
	_name.centered = true
	_state = _text(Vector2(SIDE.get_center().x, FEET.y + 16), "", TEXT_COLOR)
	_state.centered = true
	_words = _text(SIDE.position + Vector2(4, FEET.y + 28 - SIDE.position.y), "", DIM_COLOR)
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


func _draw_rack() -> void:
	_canvas.draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.45))
	_canvas.draw_rect(Rect2(4, 2, 312, 176), FRAME_COLOR)
	_canvas.draw_rect(Rect2(6, 4, 308, 172), BACK_COLOR)
	_canvas.draw_rect(LIST, Color(0.2, 0.13, 0.09))
	var list := ids()
	for i: int in mini(list.size(), _row_names.size()):
		var row := _row_rect(i)
		_canvas.draw_rect(row.grow(1), PICKED_COLOR if i == index else ROW_COLOR)
		_canvas.draw_rect(row, Color(0.28, 0.19, 0.12) if i == index else ROW_COLOR)
		var colours := Outfits.swatches(list[i])
		for c: int in colours.size():
			var swatch := Rect2(row.position + Vector2(4 + c * 6, 3), Vector2(5, 7))
			_canvas.draw_rect(swatch.grow(1), Color(0.08, 0.05, 0.04))
			_canvas.draw_rect(swatch, colours[c])
	_canvas.draw_rect(SIDE, Color(0.24, 0.16, 0.1))
	# A round rug for Hydra to stand on.
	var rug := FEET + Vector2(0, -1)
	_canvas.draw_set_transform(rug, 0.0, Vector2(1.0, 0.35))
	_canvas.draw_circle(Vector2.ZERO, 26.0, Color(0.42, 0.22, 0.26))
	_canvas.draw_circle(Vector2.ZERO, 22.0, Color(0.55, 0.3, 0.32))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
