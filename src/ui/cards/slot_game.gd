class_name SlotGame
extends TableGame
## The slot machines of the Lucky Star casino on Market Row. Walking up to a
## machine and pressing the sword button opens it (src/entities/npcs/
## card_dealer.gd with Game Scene slot_game.tscn); the world waits while it
## is open.
##
## How it plays:
## - The sword button pays BET coins (times Stakes: the gold machine plays
##   for more) and pulls the lever: the three reels spin.
## - Each press of the sword button stops the next reel, from the left; a reel
##   left alone stops by itself (AUTO_STOP). A reel stops a symbol or two
##   after the press, so the timing is only half the luck.
## - The symbols on the red line pay (PAYS): three of a kind pay that many
##   times the bet, two cherries anywhere pay TWO_CHERRIES times. Three
##   crystals are the jackpot.
## The cancel button (Esc) leaves the machine; reels still spinning stop at
## once and a win is paid. Laid out on a 320 x 180 grid and drawn twice as
## big, like the HUD. A click on the button or the lever pulls it too.

enum State { IDLE, SPINNING }
enum Symbol { CHERRY, BELL, COIN, CLOVER, STAR, CRYSTAL }

## What one pull costs (times Stakes).
const BET := 5
## The symbols round each reel, in order (all three reels have the same).
const STRIP: Array[int] = [0, 1, 0, 2, 1, 0, 3, 1, 0, 2, 4, 1, 0, 2, 3, 5]
## Three of a kind on the line pay this many times the bet.
const PAYS: Array[int] = [5, 10, 15, 30, 60, 150]
const NAMES: Array[String] = ["CHERRIES", "BELLS", "COINS", "CLOVERS", "STARS", "CRYSTALS"]
## Two cherries on the line (not three) pay this many times the bet.
const TWO_CHERRIES := 2
## Symbols a second while a reel spins, and seconds after the pull before
## each reel stops by itself.
const SPIN_SPEED := 15.0
const AUTO_STOP: Array[float] = [1.1, 1.6, 2.1]
## Seconds a reel spins at least before a press stops it, and how long it
## takes to settle.
const MIN_SPIN := 0.25
const SETTLE_TIME := 0.32
const START_DELAY := 0.25
const SYMBOLS: Texture2D = preload("res://assets/ui/menus/slot_symbols.png")
const SYMBOL_SIZE := 24
## Where the reels are: the left edge of each, the top of the window and the
## height of the window (three symbols).
const REEL_X: Array[int] = [106, 146, 186]
const REEL_WIDTH := 28
const WINDOW_TOP := 34
const WINDOW_HEIGHT := 72
const LINE_Y := 70
const BUTTON := Rect2(120, 142, 80, 13)
const LEVER := Rect2(226, 30, 14, 60)
const GOLD := Color(0.95, 0.75, 0.3)
const BULB_ON := Color(1.0, 0.96, 0.7)
const BULB_OFF := Color(0.55, 0.35, 0.15)

## What is happening now (the tests read it).
var state: State = State.IDLE
## The coins the last pull won (0: nothing).
var last_win: int = 0
## For the tests: the symbols the next reels stop on, from the left.
var stacked: Array[int] = []

var _rng := RandomNumberGenerator.new()
var _calm: float = 0.0
var _time: float = 0.0
var _spin_time: float = 0.0
var _flash: float = 0.0
var _lever: float = 0.0
# Per reel: the place on the strip at the line (can pass STRIP.size()),
# whether it spins, and where it settles.
var _pos: Array[float] = [0.0, 5.0, 10.0]
var _spinning: Array[bool] = [false, false, false]
var _from: Array[float] = [0.0, 0.0, 0.0]
var _to: Array[float] = [0.0, 5.0, 10.0]
var _settle: Array[float] = [-1.0, -1.0, -1.0]
var _coins: Array[Dictionary] = []
var _canvas: Node2D = null
var _result: PixelText = null
var _win_text: PixelText = null
var _purse: PixelText = null
var _button_text: PixelText = null
var _hint: PixelText = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_calm = START_DELAY
	_build()
	_result.text = "%d COINS A PULL. GOOD LUCK!" % bet()
	_show()


func _process(delta: float) -> void:
	_time += delta
	_calm = maxf(_calm - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_lever = maxf(_lever - delta * 3.0, 0.0)
	if state == State.SPINNING:
		_spin_time += delta
		_turn_reels(delta)
	_move_coins(delta)
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	if _is_leave(event):
		stop()
		return
	if _calm > 0.0:
		return
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var point := _canvas.get_local_mouse_position()
			if BUTTON.has_point(point) or LEVER.has_point(point):
				press()
		return
	if _is_press(event):
		press()


## What one pull costs on this machine.
func bet() -> int:
	return BET * stakes


## How many times the bet these three symbols (left to right) pay.
static func payout(symbols: Array[int]) -> int:
	if symbols.size() != 3:
		return 0
	if symbols[0] == symbols[1] and symbols[1] == symbols[2]:
		return PAYS[symbols[0]]
	if symbols.count(Symbol.CHERRY) >= 2:
		return TWO_CHERRIES
	return 0


## The sword button: pull the lever, or stop the next reel.
func press() -> void:
	if state == State.IDLE:
		spin()
	elif _spin_time >= MIN_SPIN:
		for reel: int in 3:
			if _spinning[reel]:
				_stop_reel(reel)
				return


## Pays the bet and spins the reels. False without the coins.
func spin() -> bool:
	if state != State.IDLE:
		return false
	if not GameState.spend_coins(bet()):
		Sound.play(&"locked", 0.0)
		_result.text = "NOT ENOUGH COINS. A PULL IS %d." % bet()
		_show()
		return false
	Sound.play(&"menu_select", 0.0)
	Sound.play(&"reel", 0.1)
	state = State.SPINNING
	last_win = 0
	_spin_time = 0.0
	_lever = 1.0
	_win_text.text = ""
	_result.text = "STOP THE REELS!"
	for reel: int in 3:
		_spinning[reel] = true
		_settle[reel] = -1.0
	_show()
	return true


## Stops every reel at once and pays (Esc, and the tests).
func stop_all() -> void:
	if state != State.SPINNING:
		return
	for reel: int in 3:
		if _spinning[reel]:
			_stop_reel(reel)
		_pos[reel] = _to[reel]
		_settle[reel] = -1.0
	_finish()


## The symbols on the line now, from the left.
func line() -> Array[int]:
	var symbols: Array[int] = []
	for reel: int in 3:
		symbols.append(STRIP[posmod(roundi(_pos[reel]), STRIP.size())])
	return symbols


## Leaves the machine; spinning reels stop and a win is paid.
func stop() -> void:
	if is_queued_for_deletion():
		return
	stop_all()
	super.stop()


## The text shown now (the tests read it).
func shown_text() -> String:
	return "%s\n%s\n%s" % [_result.text, _win_text.text, _hint.text]


func _turn_reels(delta: float) -> void:
	var size := float(STRIP.size())
	var all_still := true
	for reel: int in 3:
		if _spinning[reel]:
			_pos[reel] = fmod(_pos[reel] + SPIN_SPEED * delta, size)
			if _spin_time >= AUTO_STOP[reel]:
				_stop_reel(reel)
			all_still = false
		elif _settle[reel] >= 0.0:
			_settle[reel] += delta / SETTLE_TIME
			if _settle[reel] >= 1.0:
				_settle[reel] = -1.0
				_pos[reel] = _to[reel]
				Sound.play(&"block_lock", 0.15, -4.0)
			else:
				_pos[reel] = lerpf(_from[reel], _to[reel], _ease_back(_settle[reel]))
				all_still = false
	if all_still:
		_finish()


# Picks where the reel stops: a symbol or two past the press, or the next
# stacked symbol for the tests.
func _stop_reel(reel: int) -> void:
	_spinning[reel] = false
	var place := ceili(_pos[reel])
	if not stacked.is_empty():
		var wanted := clampi(int(stacked.pop_front()), 0, PAYS.size() - 1)
		while STRIP[posmod(place, STRIP.size())] != wanted:
			place += 1
	else:
		place += _rng.randi_range(0, 2)
	_from[reel] = _pos[reel]
	_to[reel] = float(place)
	_settle[reel] = 0.0


func _finish() -> void:
	state = State.IDLE
	_calm = START_DELAY
	for reel: int in 3:
		_pos[reel] = fmod(_to[reel], float(STRIP.size()))
		_to[reel] = _pos[reel]
	var symbols := line()
	var times := payout(symbols)
	last_win = times * bet()
	if last_win > 0:
		GameState.add_coins(last_win)
		_celebrate(symbols, times)
	else:
		Sound.play(&"menu_move", 0.0)
		_result.text = "NO LUCK THIS TIME."
	_show()


func _celebrate(symbols: Array[int], times: int) -> void:
	var three := symbols[0] == symbols[1] and symbols[1] == symbols[2]
	if three and symbols[0] == Symbol.CRYSTAL:
		_result.text = "JACKPOT! THREE CRYSTALS!"
	elif three:
		_result.text = "THREE %s!" % NAMES[symbols[0]]
	else:
		_result.text = "TWO CHERRIES!"
	_win_text.text = "+%d" % last_win
	_flash = 4.0 if times >= 60 else 2.0 if times >= 10 else 1.0
	Sound.play(&"fanfare" if times >= 30 else &"purchase", 0.0)
	Sound.play(&"coin", 0.1)
	for i: int in clampi(times * 2, 8, 70):
		var dir := Vector2(_rng.randf_range(-1.0, 1.0), -1.0)
		(
			_coins
			. append(
				{
					"at": Vector2(160 + _rng.randf_range(-40, 40), 128),
					"speed": dir * _rng.randf_range(80.0, 170.0),
					"life": _rng.randf_range(0.9, 1.6),
					"wait": i * 0.02,
				}
			)
		)


func _move_coins(delta: float) -> void:
	for coin: Dictionary in _coins:
		if float(coin["wait"]) > 0.0:
			coin["wait"] = float(coin["wait"]) - delta
			continue
		coin["speed"] = (coin["speed"] as Vector2) + Vector2(0, 260.0) * delta
		coin["at"] = (coin["at"] as Vector2) + (coin["speed"] as Vector2) * delta
		coin["life"] = float(coin["life"]) - delta
	var flying: Array[Dictionary] = []
	for coin: Dictionary in _coins:
		if float(coin["life"]) > 0.0:
			flying.append(coin)
	_coins = flying


static func _ease_back(t: float) -> float:
	var c := 1.70158
	var u := t - 1.0
	return 1.0 + (c + 1.0) * u * u * u + c * u * u


# Everything is drawn on one canvas, laid out on the 320 x 180 grid.
func _build() -> void:
	_canvas = Node2D.new()
	add_child(_canvas)
	_canvas.draw.connect(_draw_machine)
	var name_text := "LUCKY STAR SLOTS" if stakes <= 1 else "GOLD STAR SLOTS"
	_text(Vector2(160, 13), name_text, Color(1, 0.9, 0.5), true)
	_result = _text(Vector2(160, 113), "", Color(1, 0.99, 0.6), true)
	_win_text = _text(Vector2(160, 123), "", Color(1, 0.86, 0.3), true)
	_win_text.big = true
	_button_text = _text(Vector2(160, 145), "", Color.WHITE, true)
	_hint = _text(Vector2(160, 170), "", Color(0.85, 0.8, 0.9), true)
	_purse = _text(Vector2(276, 34), "", Color(1, 0.9, 0.5), true)
	_text(Vector2(276, 46), "BET %d" % bet(), Color(0.9, 0.85, 1), true)
	_text(Vector2(44, 32), "PAYS (x BET)", Color(1, 0.9, 0.5), true)
	for symbol: int in PAYS.size():
		_text(Vector2(52, 46 + symbol * 14), "x %d" % PAYS[symbol], Color.WHITE, false)
	_text(Vector2(44, 132), "2 CHERRIES x %d" % TWO_CHERRIES, Color.WHITE, true)


func _text(at: Vector2, text: String, color: Color, centered: bool) -> PixelText:
	var label := PixelText.new()
	label.position = at
	label.text = text
	label.color = color
	label.centered = centered
	label.z_index = 1
	_canvas.add_child(label)
	return label


func _draw_machine() -> void:
	var c := _canvas
	c.draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.5))
	var body := Color(0.62, 0.14, 0.2) if stakes <= 1 else Color(0.72, 0.52, 0.16)
	# The pay table and the purse.
	c.draw_rect(Rect2(6, 26, 76, 114), GOLD)
	c.draw_rect(Rect2(7, 27, 74, 112), Color(0.1, 0.06, 0.16, 0.96))
	for symbol: int in PAYS.size():
		var at := Rect2(14, 43 + symbol * 14, 12, 12)
		for k: int in 3:
			c.draw_texture_rect_region(
				SYMBOLS,
				Rect2(at.position + Vector2(k * 9 - 4, 0), at.size),
				Rect2(symbol * SYMBOL_SIZE, 0, SYMBOL_SIZE, SYMBOL_SIZE)
			)
	c.draw_rect(Rect2(238, 26, 76, 28), GOLD)
	c.draw_rect(Rect2(239, 27, 74, 26), Color(0.1, 0.06, 0.16, 0.96))
	# The cabinet with its bulbs.
	c.draw_rect(Rect2(90, 4, 140, 164), GOLD)
	c.draw_rect(Rect2(92, 6, 136, 160), body)
	c.draw_rect(Rect2(92, 6, 136, 18), body.darkened(0.35))
	var fast := 10.0 if _flash > 0.0 else 3.0
	var step := int(_time * fast)
	var bulbs := 0
	for x: int in range(96, 226, 8):
		for y: int in [8, 162]:
			c.draw_rect(Rect2(x, y, 3, 3), BULB_ON if (bulbs + step) % 2 == 0 else BULB_OFF)
			bulbs += 1
	for y: int in range(28, 160, 8):
		for x: int in [94, 223]:
			c.draw_rect(Rect2(x, y, 3, 3), BULB_ON if (bulbs + step) % 2 == 0 else BULB_OFF)
			bulbs += 1
	# The window and the reels.
	c.draw_rect(Rect2(102, WINDOW_TOP - 4, 116, WINDOW_HEIGHT + 8), GOLD)
	c.draw_rect(Rect2(104, WINDOW_TOP - 2, 112, WINDOW_HEIGHT + 4), Color(0.08, 0.05, 0.1))
	for reel: int in 3:
		_draw_reel(reel)
	var line_color := Color(1, 0.2, 0.25, 0.9)
	if last_win > 0 and state == State.IDLE and int(_time * 8.0) % 2 == 0:
		line_color = Color(1, 0.95, 0.4)
	c.draw_rect(Rect2(104, LINE_Y - 1, 112, 2), line_color)
	# The button and the lever.
	var lit := state == State.IDLE or _spin_time >= MIN_SPIN
	c.draw_rect(BUTTON.grow(1), GOLD)
	c.draw_rect(BUTTON, Color(0.85, 0.2, 0.25) if lit else Color(0.35, 0.15, 0.2))
	var knob_y := LEVER.position.y + 8 + _lever * 40.0
	c.draw_rect(Rect2(232, 50, 6, 30), Color(0.6, 0.6, 0.66))
	c.draw_line(Vector2(235, 64), Vector2(235, knob_y), Color(0.8, 0.8, 0.86), 2.0)
	c.draw_circle(Vector2(235, knob_y), 5.0, Color(0.9, 0.15, 0.2))
	c.draw_circle(Vector2(234, knob_y - 1), 2.0, Color(1, 0.6, 0.6))
	# A flash over everything on a big win, and the coins flying out.
	if _flash > 0.0 and int(_time * 12.0) % 2 == 0:
		c.draw_rect(Rect2(92, 6, 136, 160), Color(1, 1, 0.8, 0.12))
	for coin: Dictionary in _coins:
		if float(coin["wait"]) > 0.0:
			continue
		var at: Vector2 = coin["at"]
		var turn := absf(sin(_time * 9.0 + at.x))
		c.draw_rect(Rect2(at.x - 3.0 * turn, at.y - 3, 6.0 * turn + 1, 6), Color(0.95, 0.72, 0.2))
		c.draw_rect(Rect2(at.x - 1.0 * turn, at.y - 2, 2.0 * turn + 1, 2), Color(1, 0.95, 0.6))


# One reel: the symbols round the line, cut off at the window's edges.
func _draw_reel(reel: int) -> void:
	var x := REEL_X[reel]
	_canvas.draw_rect(Rect2(x, WINDOW_TOP, REEL_WIDTH, WINDOW_HEIGHT), Color(0.97, 0.95, 0.9))
	var first := floori(_pos[reel]) - 2
	var bottom := float(WINDOW_TOP + WINDOW_HEIGHT)
	for k: int in range(first, first + 5):
		var top := LINE_Y - SYMBOL_SIZE / 2.0 + (k - _pos[reel]) * SYMBOL_SIZE
		var cut_top := maxf(WINDOW_TOP - top, 0.0)
		var cut_bottom := maxf(top + SYMBOL_SIZE - bottom, 0.0)
		var height := SYMBOL_SIZE - cut_top - cut_bottom
		if height <= 0.0:
			continue
		var symbol := STRIP[posmod(k, STRIP.size())]
		var source := Rect2(symbol * SYMBOL_SIZE, cut_top, SYMBOL_SIZE, height)
		var spot := Rect2(x + 2, top + cut_top, SYMBOL_SIZE, height)
		var tint := Color(1, 1, 1, 0.75) if _spinning[reel] else Color.WHITE
		_canvas.draw_texture_rect_region(SYMBOLS, spot, source, tint)
	# Shading at the top and bottom, so the reel looks round.
	_canvas.draw_rect(Rect2(x, WINDOW_TOP, REEL_WIDTH, 8), Color(0, 0, 0, 0.25))
	_canvas.draw_rect(Rect2(x, bottom - 8, REEL_WIDTH, 8), Color(0, 0, 0, 0.25))


# The coins, the button's word and the hint.
func _show() -> void:
	_purse.text = "COINS %d" % GameState.coins
	var attack := Controls.describe_short(&"attack", 1)
	if state == State.SPINNING:
		_button_text.text = "STOP"
		_hint.text = "%s: STOP A REEL   ESC: LEAVE" % attack
	else:
		_button_text.text = "SPIN %d" % bet()
		_hint.text = "%s: SPIN (%d COINS)   ESC: LEAVE" % [attack, bet()]
