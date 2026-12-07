class_name ArcheryRange
extends Node2D
## A timed archery challenge. Its children are archery targets
## (src/entities/objects/archery_target.tscn). The first arrow that hits one
## starts the clock; hit every target before Time Limit runs out and the
## range is won for good (saved by its Range Id), and the hero gets the
## Reward Item. When time runs out, every target is set up again and the next
## hit starts a new try. The clock and the targets left are shown at the top
## of the screen while a try is on.

const HIT_MESSAGE := "THE CLOCK RUNS! HIT ALL %d\nTARGETS IN %d SECONDS!"
const FAIL_MESSAGE := "TIME IS UP! HIT A TARGET\nTO TRY AGAIN."
const WON_MESSAGE := "ALL %d TARGETS IN TIME!"
## Seconds left when the clock starts to tick.
const TICK_FROM := 5
const CLOCK_COLOR := Color(1.0, 0.92, 0.55)

## A name no other range, chest or gate uses, such as &"woods_range".
@export var range_id: StringName = &""
## Seconds to hit every target, from the first hit.
@export var time_limit: float = 40.0
## The item the hero gets for winning (an id from src/core/items.gd).
@export var reward_item: StringName = &"quiver"

## Seconds left in the try that is on; 0 when none is.
var time_left: float = 0.0

var _clock: PixelText = null
var _last_tick: int = -1


func _ready() -> void:
	for target: ArcheryTarget in targets():
		target.struck.connect(_on_target_struck)
	var layer := CanvasLayer.new()
	layer.layer = 2
	layer.scale = Vector2(2, 2)
	add_child(layer)
	_clock = PixelText.new()
	_clock.centered = true
	_clock.color = CLOCK_COLOR
	_clock.position = Vector2(160, 44)
	_clock.visible = false
	layer.add_child(_clock)


func _process(delta: float) -> void:
	if not is_running():
		return
	time_left = maxf(time_left - delta, 0.0)
	var seconds := ceili(time_left)
	if seconds <= TICK_FROM and seconds != _last_tick and seconds > 0:
		_last_tick = seconds
		Sound.play(&"menu_move", 0.0)
	_show_clock()
	if time_left <= 0.0:
		_fail()


## The targets of this range.
func targets() -> Array[ArcheryTarget]:
	var found: Array[ArcheryTarget] = []
	for child: Node in get_children():
		if child is ArcheryTarget:
			found.append(child as ArcheryTarget)
	return found


## How many targets still wait for an arrow.
func targets_left() -> int:
	return targets().filter(func(t: ArcheryTarget) -> bool: return not t.is_hit).size()


## True once the range has been won (saved in GameState).
func is_won() -> bool:
	return range_id != &"" and GameState.has_flag(range_id)


## True while the clock runs.
func is_running() -> bool:
	return time_left > 0.0


func _on_target_struck(target: ArcheryTarget) -> void:
	if is_won():
		# Won already: targets are only for practice, and stand up again.
		get_tree().create_timer(1.0).timeout.connect(target.reset)
		return
	if not is_running():
		time_left = time_limit
		_last_tick = -1
		GameState.show_message(HIT_MESSAGE % [targets().size(), roundi(time_limit)])
	if targets_left() == 0:
		_win()
	else:
		_show_clock()


func _show_clock() -> void:
	_clock.visible = is_running()
	var total := targets().size()
	_clock.text = "TARGETS %d OF %d   TIME %d" % [total - targets_left(), total, ceili(time_left)]


func _fail() -> void:
	time_left = 0.0
	_clock.visible = false
	Sound.play(&"locked", 0.0)
	GameState.show_message(FAIL_MESSAGE)
	for target: ArcheryTarget in targets():
		target.reset()


func _win() -> void:
	time_left = 0.0
	_clock.visible = false
	GameState.set_flag(range_id)
	GameState.give_item(reward_item, 1, false)
	Sound.play(&"fanfare", 0.0)
	GameState.show_message(WON_MESSAGE % targets().size())
	# A moment to enjoy it, then the message about the prize.
	get_tree().create_timer(1.6).timeout.connect(_announce_reward)


func _announce_reward() -> void:
	Sound.play(&"item_get", 0.0)
	GameState.show_message(Items.found_message(reward_item))
