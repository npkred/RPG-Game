class_name CardGame
extends TableGame
## High or Low, the card game of the Salty Gull. Talking to Marlow the dealer
## (src/entities/npcs/card_dealer.gd) opens it; the world waits while it is
## open. The purple table of the Lucky Star casino plays it for higher stakes
## (Stakes, src/ui/cards/table_game.gd): the stake and every pot are that
## many times bigger.
##
## How it plays:
## - START (and after a game, WON or LOST): the sword button deals a new game
##   for STAKE coins (times Stakes). The stake is the pot.
## - GUESS: one card (1 to 9) lies face up. Guess whether the next card is
##   higher or lower (left or right). A right guess makes the pot bigger
##   (POTS); a wrong guess, or the same card again (the house wins ties),
##   loses it. After a right guess the sword button takes the pot. The last
##   right guess of POTS takes the top pot by itself.
## The cancel button (Esc) leaves the table; a pot already won is taken.
## A click on LOWER, HIGHER or the button beside them does the same as its
## key. Laid out on a 320 x 180 grid and drawn twice as big, like the HUD.

enum State { START, GUESS, WON, LOST }

## What one game costs.
const STAKE := 5
## The pot after no, one, two ... right guesses. The last one is the top pot.
const POTS: Array[int] = [5, 8, 12, 20, 30, 50, 80]
## The cards there are: LOWEST to HIGHEST, each as likely to be turned over.
const LOWEST := 1
const HIGHEST := 9
## Seconds after opening, and after a game, before a button press counts.
const START_DELAY := 0.25
## Seconds a card takes to turn over, and how long it stays before it moves
## to the left as the card to guess from.
const FLIP_TIME := 0.16
const SHOW_TIME := 0.45
const ON_COLOR := Color(1.0, 0.99, 0.6)
const OFF_COLOR := Color(0.45, 0.42, 0.55)
const BUTTON_COLOR := Color(0.32, 0.2, 0.4)
const BUTTON_OFF_COLOR := Color(0.16, 0.12, 0.22)

## What is happening now (the tests read it).
var state: State = State.START
## The card face up, the one to guess from (0 before the first deal).
var card: int = 0
## Right guesses in this game.
var right: int = 0
## For the tests: the next cards to turn over, in order (then by chance).
var stacked: Array[int] = []

var _rng := RandomNumberGenerator.new()
var _calm: float = 0.0
var _tween: Tween = null

@onready var _box: Node2D = $Box
@onready var _card_picture: Sprite2D = $Box/Card
@onready var _next_picture: Sprite2D = $Box/Next
@onready var _title: PixelText = $Box/Title
@onready var _info: PixelText = $Box/Info
@onready var _purse: PixelText = $Box/Purse
@onready var _hint: PixelText = $Box/Hint
@onready var _lower: ColorRect = $Box/Lower
@onready var _higher: ColorRect = $Box/Higher
@onready var _main: ColorRect = $Box/Main
@onready var _main_text: PixelText = $Box/Main/Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_calm = START_DELAY
	_title.text = "HIGH OR LOW" if stakes <= 1 else "HIGH OR LOW: HIGH STAKES"
	_info.text = (
		"%d COINS A GAME. GUESS IF THE NEXT CARD IS\nHIGHER OR LOWER. RIGHT: THE POT GROWS."
		% stake()
	)
	_show()


func _process(delta: float) -> void:
	_calm = maxf(_calm - delta, 0.0)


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
			_click(_box.get_local_mouse_position())
		return
	if event.is_action_pressed(&"move_left") or event.is_action_pressed(&"ui_left"):
		guess(false)
	elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_right"):
		guess(true)
	elif _is_press(event):
		press()


## What one game costs at this table.
func stake() -> int:
	return STAKE * stakes


## The pot now: what taking it would pay.
func pot() -> int:
	return POTS[mini(right, POTS.size() - 1)] * stakes


## The sword button: deal a new game, or take the pot after a right guess.
func press() -> void:
	match state:
		State.START, State.WON, State.LOST:
			deal()
		State.GUESS:
			take()


## Pays STAKE coins and turns over the first card. Without the coins, says so.
func deal() -> void:
	if state == State.GUESS:
		return
	if not GameState.spend_coins(stake()):
		Sound.play(&"locked", 0.0)
		_title.text = "NOT ENOUGH COINS"
		_info.text = "A GAME COSTS %d COINS. COME BACK WITH MORE." % stake()
		_show()
		return
	Sound.play(&"menu_select", 0.0)
	state = State.GUESS
	right = 0
	card = _turn_over()
	_flip(_card_picture, card)
	_next_picture.frame = 0
	_title.text = "YOUR CARD: %d" % card
	_info.text = "IS THE NEXT CARD HIGHER OR LOWER?\nTHE POT: %d COINS." % pot()
	_show()


## Turns over the next card: higher true guesses it is higher than the card
## face up, false lower.
func guess(higher: bool) -> void:
	if state != State.GUESS:
		return
	var next := _turn_over()
	var won := next > card if higher else next < card
	_flip(_next_picture, next)
	if not won:
		state = State.LOST
		_calm = START_DELAY
		Sound.play(&"locked", 0.0)
		_title.text = "A TIE: THE HOUSE WINS!" if next == card else "WRONG! IT WAS %d." % next
		_info.text = "THE POT IS LOST. %s: NEW GAME" % Controls.describe_short(&"attack", 1)
		_show()
		return
	right += 1
	card = next
	if right >= POTS.size() - 1:
		_pay("THE TOP POT!")
		return
	Sound.play(&"coin", 0.0)
	_title.text = "RIGHT! IT WAS %d." % next
	_info.text = (
		"THE POT: %d COINS. NEXT RIGHT GUESS: %d.\nGUESS AGAIN, OR TAKE THE POT."
		% [pot(), POTS[right + 1] * stakes]
	)
	_after_flip(_move_card_left)
	_show()


## Takes the pot after at least one right guess.
func take() -> void:
	if state == State.GUESS and right > 0:
		_pay("YOU TAKE THE POT!")


## Leaves the table (a pot already won is taken) and closes the game.
func stop() -> void:
	if is_queued_for_deletion():
		return
	take()
	super.stop()


## The text of the box shown now (the tests read it).
func shown_text() -> String:
	return "%s\n%s\n%s" % [_title.text, _info.text, _hint.text]


func _pay(title: String) -> void:
	var won := pot()
	GameState.add_coins(won)
	state = State.WON
	_calm = START_DELAY
	Sound.play(&"fanfare" if right >= POTS.size() - 1 else &"purchase", 0.0)
	_title.text = title
	_info.text = (
		"%d COINS FOR YOU. %s: NEW GAME (%d COINS)"
		% [won, Controls.describe_short(&"attack", 1), stake()]
	)
	_show()


func _turn_over() -> int:
	if not stacked.is_empty():
		return clampi(int(stacked.pop_front()), LOWEST, HIGHEST)
	return _rng.randi_range(LOWEST, HIGHEST)


# Turns a card picture over to show this card.
func _flip(picture: Sprite2D, value: int) -> void:
	Sound.play(&"menu_move", 0.1)
	picture.frame = value
	picture.scale.x = 0.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(picture, "scale:x", 1.0, FLIP_TIME)


# Calls this once the card being turned over has been seen for a moment.
func _after_flip(callback: Callable) -> void:
	if _tween == null:
		callback.call()
		return
	_tween.tween_interval(SHOW_TIME)
	_tween.tween_callback(callback)


# After a right guess the new card becomes the one to guess from.
func _move_card_left() -> void:
	if state != State.GUESS:
		return
	_card_picture.frame = card
	_next_picture.frame = 0


func _click(point: Vector2) -> void:
	if _lower.get_rect().has_point(point):
		guess(false)
	elif _higher.get_rect().has_point(point):
		guess(true)
	elif _main.get_rect().has_point(point):
		press()


# The coins, the buttons that can be pressed now and the hint.
func _show() -> void:
	_purse.text = "COINS %d" % GameState.coins
	var guessing := state == State.GUESS
	var taking := guessing and right > 0
	_lower.color = BUTTON_COLOR if guessing else BUTTON_OFF_COLOR
	_higher.color = BUTTON_COLOR if guessing else BUTTON_OFF_COLOR
	_main.color = BUTTON_COLOR if taking or not guessing else BUTTON_OFF_COLOR
	for text: PixelText in [$Box/Lower/Text as PixelText, $Box/Higher/Text as PixelText]:
		text.color = ON_COLOR if guessing else OFF_COLOR
	_main_text.text = "TAKE %d" % pot() if guessing else "DEAL"
	_main_text.color = ON_COLOR if taking or not guessing else OFF_COLOR
	var attack := Controls.describe_short(&"attack", 1)
	if guessing:
		_hint.text = "LEFT: LOWER   RIGHT: HIGHER   %s: TAKE" % attack
	else:
		_hint.text = "%s: DEAL (%d COINS)   ESC: LEAVE" % [attack, stake()]
