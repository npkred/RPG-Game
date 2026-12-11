class_name BlackjackGame
extends TableGame
## Blackjack at Silas's green table in the Lucky Star casino. Walking up to
## the table and pressing the sword button opens it (src/entities/npcs/
## card_dealer.gd with Game Scene blackjack_game.tscn); the world waits while
## it is open.
##
## How it plays:
## - The sword button pays BET coins (times Stakes) and deals two cards to the
##   hero and two to the dealer, one of them face down.
## - Cards count their number, a picture card (J, Q, K) counts 10 and an ace
##   counts 11, or 1 when 11 would take the hand over 21.
## - HIT (left) takes another card; over 21 is BUST and the bet is lost.
##   STAND (right) ends the hero's turn. DOUBLE (up, only with the first two
##   cards) pays the bet again, takes one card and stands.
## - Then the dealer turns the hidden card over and takes cards until the hand
##   is worth 17 or more. Nearer to 21 than the dealer, or the dealer over 21:
##   the hero wins the bet back twice. The same: the bet comes back (PUSH).
## - 21 with the first two cards is BLACKJACK: it pays 2.5 times the bet
##   (unless the dealer has one too).
## The cancel button (Esc) leaves the table; a hand still being played is
## lost. Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

enum State { IDLE, DEALING, PLAY, DEALER, DONE }

## What one hand costs (times Stakes).
const BET := 10
## The dealer takes cards until the hand is worth this much.
const DEALER_STANDS := 17
const CARDS: Texture2D = preload("res://assets/ui/menus/playing_cards.png")
## The frame of the card back, and the size of a card.
const BACK := 52
const CARD_SIZE := Vector2(24, 34)
## Seconds between cards, and how long a card takes to fly to its place.
const DEAL_GAP := 0.3
const FLY_TIME := 0.18
const START_DELAY := 0.25
## Where the cards come from (the shoe) and where the hands lie.
const SHOE := Vector2(196, 30)
const DEALER_ROW := Vector2(30, 52)
const HERO_ROW := Vector2(30, 118)
const CARD_GAP := 27.0
const RANKS: Array[String] = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const ON_COLOR := Color(1.0, 0.99, 0.6)
const OFF_COLOR := Color(0.45, 0.48, 0.45)
const BUTTON_COLOR := Color(0.16, 0.42, 0.26)
const BUTTON_OFF_COLOR := Color(0.1, 0.18, 0.14)
const GOLD := Color(0.86, 0.66, 0.3)

## What is happening now (the tests read it).
var state: State = State.IDLE
## The cards in the hands: numbers 0 to 51 (suit * 13 + rank, rank 0 the ace).
var hero_cards: Array[int] = []
var dealer_cards: Array[int] = []
## What the hand being played has cost (twice the bet after a double).
var staked: int = 0
## For the tests: the next cards to come out of the shoe, in order.
var stacked: Array[int] = []

var _rng := RandomNumberGenerator.new()
var _deck: Array[int] = []
var _calm: float = 0.0
var _wait: float = 0.0
var _steps: Array[Callable] = []
var _hidden: Sprite2D = null
var _canvas: Node2D = null
var _cards: Node2D = null
var _title: PixelText = null
var _info: PixelText = null
var _purse: PixelText = null
var _dealer_total: PixelText = null
var _hero_total: PixelText = null
var _hint: PixelText = null
var _buttons: Dictionary[StringName, Rect2] = {
	&"hit": Rect2(222, 92, 82, 13),
	&"stand": Rect2(222, 108, 82, 13),
	&"double": Rect2(222, 124, 82, 13),
	&"deal": Rect2(222, 142, 82, 14),
}
var _button_texts: Dictionary[StringName, PixelText] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_calm = START_DELAY
	_build()
	_title.text = "BLACKJACK"
	_info.text = "%d COINS A HAND.\nGET NEARER TO 21\nTHAN THE DEALER." % bet()
	_show()


func _process(delta: float) -> void:
	_calm = maxf(_calm - delta, 0.0)
	_wait = maxf(_wait - delta, 0.0)
	while _wait <= 0.0 and not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		step.call()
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
			_click(_canvas.get_local_mouse_position())
		return
	if event.is_action_pressed(&"move_left") or event.is_action_pressed(&"ui_left"):
		hit()
	elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_right"):
		stand()
	elif event.is_action_pressed(&"move_up") or event.is_action_pressed(&"ui_up"):
		double()
	elif _is_press(event):
		deal()


## What one hand costs at this table.
func bet() -> int:
	return BET * stakes


## What a hand is worth: aces count 11 unless that goes over 21.
static func value(cards: Array[int]) -> int:
	var total := 0
	var aces := 0
	for card: int in cards:
		var rank := card % 13
		if rank == 0:
			aces += 1
			total += 11
		else:
			total += mini(rank + 1, 10)
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return total


## True for 21 with the first two cards.
static func is_blackjack(cards: Array[int]) -> bool:
	return cards.size() == 2 and value(cards) == 21


## Pays the bet and deals a new hand. Without the coins, says so.
func deal() -> void:
	if state != State.IDLE and state != State.DONE:
		return
	if not GameState.spend_coins(bet()):
		Sound.play(&"locked", 0.0)
		_title.text = "NOT ENOUGH COINS"
		_info.text = "A HAND COSTS %d.\nCOME BACK\nWITH MORE." % bet()
		_show()
		return
	Sound.play(&"menu_select", 0.0)
	state = State.DEALING
	staked = bet()
	hero_cards.clear()
	dealer_cards.clear()
	for card: Node in _cards.get_children():
		card.queue_free()
	_hidden = null
	if _deck.size() < 12:
		_shuffle()
	_title.text = "DEALING..."
	_info.text = ""
	_steps.append(_give.bind(true, false))
	_steps.append(_give.bind(false, false))
	_steps.append(_give.bind(true, false))
	_steps.append(_give.bind(false, true))
	_steps.append(_after_deal)
	_show()


## Takes another card.
func hit() -> void:
	if state != State.PLAY:
		return
	state = State.DEALING
	_steps.append(_give.bind(true, false))
	_steps.append(_after_hit)
	_show()


## Ends the hero's turn: the dealer plays.
func stand() -> void:
	if state != State.PLAY:
		return
	state = State.DEALER
	_title.text = "YOU STAND ON %d." % value(hero_cards)
	_info.text = "THE DEALER PLAYS."
	_steps.append(_reveal)
	_steps.append(_dealer_turn)
	_show()


## Pays the bet again, takes one last card and stands.
func double() -> void:
	if state != State.PLAY or hero_cards.size() != 2:
		return
	if not GameState.spend_coins(bet()):
		Sound.play(&"locked", 0.0)
		_info.text = "NOT ENOUGH COINS\nTO DOUBLE."
		return
	staked += bet()
	state = State.DEALING
	_title.text = "DOUBLE!"
	_steps.append(_give.bind(true, false))
	_steps.append(_after_double)
	_show()


## Plays out everything waiting at once (the tests use it).
func settle() -> void:
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		step.call()
	_wait = 0.0


## Leaves the table. Cards on their way are dealt out first; a hand still
## waiting for HIT or STAND is lost.
func stop() -> void:
	if is_queued_for_deletion():
		return
	if state == State.DEALER or state == State.DEALING:
		settle()
	super.stop()


## The text shown now (the tests read it).
func shown_text() -> String:
	return "%s\n%s\n%s" % [_title.text, _info.text, _hint.text]


func _shuffle() -> void:
	_deck.clear()
	for card: int in 52:
		_deck.append(card)
	for i: int in range(51, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap := _deck[i]
		_deck[i] = _deck[j]
		_deck[j] = swap


func _draw_card() -> int:
	if not stacked.is_empty():
		return clampi(int(stacked.pop_front()), 0, 51)
	if _deck.is_empty():
		_shuffle()
	return _deck.pop_back()


# One card out of the shoe to the hero or the dealer, face down if hidden.
func _give(to_hero: bool, hidden: bool) -> void:
	var card := _draw_card()
	var hand := hero_cards if to_hero else dealer_cards
	hand.append(card)
	var row := HERO_ROW if to_hero else DEALER_ROW
	var picture := Sprite2D.new()
	picture.texture = CARDS
	picture.hframes = 13
	picture.vframes = 5
	picture.frame = BACK if hidden else card
	picture.position = SHOE
	_cards.add_child(picture)
	var tween := picture.create_tween()
	tween.tween_property(
		picture, ^"position", row + Vector2(CARD_GAP * (hand.size() - 1), 0), FLY_TIME
	)
	# The total counts the card once it lands.
	tween.tween_callback(_show_totals)
	if hidden:
		_hidden = picture
	Sound.play(&"menu_move", 0.15)
	_wait = DEAL_GAP


func _after_deal() -> void:
	var hero_21 := is_blackjack(hero_cards)
	var dealer_21 := is_blackjack(dealer_cards)
	if hero_21 or dealer_21:
		_reveal()
		if hero_21 and dealer_21:
			_end("PUSH.", staked)
		elif hero_21:
			_end("BLACKJACK!", int(staked * 2.5))
		else:
			_end("DEALER: BLACKJACK", 0)
		return
	state = State.PLAY
	_title.text = "YOUR HAND: %d" % value(hero_cards)
	_info.text = "HIT OR STAND?"
	_show()


func _after_hit() -> void:
	var total := value(hero_cards)
	if total > 21:
		_reveal()
		_end("BUST! (%d)" % total, 0)
	elif total == 21:
		state = State.PLAY
		stand()
	else:
		state = State.PLAY
		_title.text = "YOUR HAND: %d" % total
		_info.text = "HIT OR STAND?"
		_show()


func _after_double() -> void:
	var total := value(hero_cards)
	if total > 21:
		_reveal()
		_end("BUST! (%d)" % total, 0)
	else:
		state = State.PLAY
		stand()


# Turns the dealer's hidden card over.
func _reveal() -> void:
	if _hidden == null or dealer_cards.size() < 2:
		return
	var picture := _hidden
	_hidden = null
	picture.frame = dealer_cards[1]
	picture.scale.x = 0.0
	picture.create_tween().tween_property(picture, ^"scale:x", 1.0, 0.14)
	Sound.play(&"menu_move", 0.1)
	_wait = DEAL_GAP
	_show_totals()


# The dealer takes cards up to DEALER_STANDS, one step at a time.
func _dealer_turn() -> void:
	if value(dealer_cards) < DEALER_STANDS:
		_give(false, false)
		_steps.push_front(_dealer_turn)
		return
	var dealer := value(dealer_cards)
	var hero := value(hero_cards)
	if dealer > 21:
		_end("DEALER BUSTS!", staked * 2)
	elif hero > dealer:
		_end("YOU WIN! %d-%d" % [hero, dealer], staked * 2)
	elif hero == dealer:
		_end("PUSH: %d-%d" % [hero, dealer], staked)
	else:
		_end("DEALER WINS %d-%d" % [dealer, hero], 0)


# The hand is over: pays what it won and says so.
func _end(title: String, paid: int) -> void:
	state = State.DONE
	_calm = START_DELAY
	_title.text = title
	if paid > staked:
		GameState.add_coins(paid)
		_info.text = "+%d COINS!" % (paid - staked)
		Sound.play(&"fanfare" if is_blackjack(hero_cards) else &"purchase", 0.0)
		Sound.play(&"coin", 0.1)
	elif paid == staked:
		GameState.add_coins(paid)
		_info.text = "YOUR %d COINS\nCOME BACK." % paid
		Sound.play(&"menu_select", 0.0)
	else:
		_info.text = "-%d COINS." % staked
		Sound.play(&"locked", 0.0)
	_show()


func _show_totals() -> void:
	var hero := value(hero_cards)
	_hero_total.text = "HYDRA: %d" % hero if not hero_cards.is_empty() else "HYDRA"
	if dealer_cards.is_empty():
		_dealer_total.text = "DEALER"
	elif _hidden != null:
		var up: Array[int] = [dealer_cards[0]]
		_dealer_total.text = "DEALER: %d + ?" % value(up)
	else:
		_dealer_total.text = "DEALER: %d" % value(dealer_cards)


func _click(point: Vector2) -> void:
	for button: StringName in _buttons:
		if _buttons[button].has_point(point):
			match button:
				&"hit":
					hit()
				&"stand":
					stand()
				&"double":
					double()
				_:
					deal()
			return


func _build() -> void:
	_canvas = Node2D.new()
	add_child(_canvas)
	_canvas.draw.connect(_draw_table)
	_cards = Node2D.new()
	_canvas.add_child(_cards)
	var name_text := "BLACKJACK" if stakes <= 1 else "BLACKJACK: HIGH STAKES"
	_text(Vector2(18, 10), name_text, Color(1, 0.9, 0.7))
	_purse = _text(Vector2(240, 10), "", Color(1, 0.9, 0.5))
	_dealer_total = _text(Vector2(18, 24), "DEALER", Color(0.8, 0.95, 0.82))
	_hero_total = _text(Vector2(18, 90), "HYDRA", Color(0.8, 0.95, 0.82))
	_title = _text(Vector2(222, 24), "", Color(1, 0.99, 0.25))
	_info = _text(Vector2(222, 38), "", Color.WHITE)
	_hint = _text(Vector2(160, 164), "", Color(0.78, 0.82, 0.8))
	_hint.centered = true
	var words := {&"hit": "< HIT", &"stand": "STAND >", &"double": "^ DOUBLE", &"deal": "DEAL"}
	for button: StringName in _buttons:
		var box := _buttons[button]
		var label := _text(
			box.position + Vector2(box.size.x / 2.0, 3), str(words[button]), ON_COLOR
		)
		label.centered = true
		_button_texts[button] = label


func _text(at: Vector2, text: String, color: Color) -> PixelText:
	var label := PixelText.new()
	label.position = at
	label.text = text
	label.color = color
	label.z_index = 1
	_canvas.add_child(label)
	return label


func _draw_table() -> void:
	var c := _canvas
	c.draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(12, 6, 120, 13), Color(0.5, 0.3, 0.12))
	c.draw_rect(Rect2(234, 6, 76, 13), Color(0.36, 0.28, 0.1))
	c.draw_rect(Rect2(8, 18, 304, 158), GOLD)
	c.draw_rect(Rect2(10, 20, 300, 154), Color(0.08, 0.05, 0.1, 0.97))
	var felt := Color(0.12, 0.38, 0.22) if stakes <= 1 else Color(0.36, 0.16, 0.44)
	c.draw_rect(Rect2(12, 22, 202, 136), felt)
	c.draw_rect(Rect2(12, 84, 202, 1), Color(0.95, 0.8, 0.4, 0.5))
	# The shoe the cards come from.
	c.draw_rect(Rect2(184, 24, 26, 18), Color(0.3, 0.2, 0.12))
	c.draw_rect(Rect2(186, 26, 22, 12), Color(0.45, 0.12, 0.24))
	var lit: Dictionary[StringName, bool] = {
		&"hit": state == State.PLAY,
		&"stand": state == State.PLAY,
		&"double": state == State.PLAY and hero_cards.size() == 2,
		&"deal": state == State.IDLE or state == State.DONE,
	}
	for button: StringName in _buttons:
		var box := _buttons[button]
		c.draw_rect(box.grow(1), GOLD if lit[button] else Color(0.3, 0.26, 0.2))
		c.draw_rect(box, BUTTON_COLOR if lit[button] else BUTTON_OFF_COLOR)
		_button_texts[button].color = ON_COLOR if lit[button] else OFF_COLOR


func _show() -> void:
	_purse.text = "COINS %d" % GameState.coins
	_show_totals()
	var attack := Controls.describe_short(&"attack", 1)
	if state == State.PLAY:
		_hint.text = "LEFT: HIT   RIGHT: STAND   UP: DOUBLE   ESC: LEAVE"
	elif state == State.IDLE or state == State.DONE:
		_hint.text = "%s: DEAL (%d COINS)   ESC: LEAVE" % [attack, bet()]
	else:
		_hint.text = ""
