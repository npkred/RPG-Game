class_name Bed
extends Villager
## A bed to sleep in (the one in the Cozy Cottage, the beds of the inn in
## Meadow Harbor). The sword button next to it puts the hero to sleep: the
## screen goes dark, the clock of the day moves on (src/core/day_night.gd) and
## every heart is full again. Sleeping by day wakes the hero after dark (Night
## Hour), sleeping at dusk or at night wakes them in the morning (Morning
## Hour). A bed with a Price costs that many coins a night, and a bed with
## Saves on saves the adventure when the hero wakes. The bed itself is drawn
## by the room's tiles: this node only marks where it is, by its side.

## Sent once the hero wakes up (the tests).
signal woke_up

## How long the screen takes to go dark and to light again, and how long it
## stays dark, in seconds.
const FADE_TIME := 0.6
const DARK_TIME := 1.2

## The hour the hero wakes at after sleeping by day: after dark.
@export var night_hour: float = 22.0
## The hour the hero wakes at after sleeping at dusk or at night.
@export var morning_hour: float = 7.0
## Coins for a night in this bed. 0: free.
@export_range(0, 99) var price: int = 0
## On: the adventure is saved when the hero wakes (an inn's bed).
@export var saves: bool = false

var _sleeping: bool = false


## True while the hero sleeps.
func is_sleeping() -> bool:
	return _sleeping


## Where the hero will wake: night_hour by day, morning_hour at dusk or night.
func wake_hour() -> float:
	var day := DayNight.part_of_day()
	return morning_hour if day == "NIGHT" or day == "DUSK" else night_hour


func start_talking() -> void:
	if _sleeping or get_tree().paused:
		return
	if price > 0 and not GameState.spend_coins(price):
		_talk_cooldown = 1.0
		Sound.play(&"locked", 0.0)
		GameState.show_message(
			"A NIGHT HERE COSTS %d COINS.\nYOU HAVE %d." % [price, GameState.coins]
		)
		return
	_sleeping = true
	_talk_cooldown = 1.0
	get_tree().paused = true
	Sound.play(&"menu_select", 0.0)
	var curtain := _make_curtain()
	var shade := curtain.get_child(0) as ColorRect
	await curtain.create_tween().tween_property(shade, ^"color:a", 1.0, FADE_TIME).finished
	var to_night := wake_hour() == night_hour
	DayNight.wait_until_hour(wake_hour())
	GameState.restore_full_health()
	await get_tree().create_timer(DARK_TIME, true).timeout
	await curtain.create_tween().tween_property(shade, ^"color:a", 0.0, FADE_TIME).finished
	curtain.queue_free()
	get_tree().paused = false
	_sleeping = false
	_talk_cooldown = 1.0
	var woke := "YOU SLEEP UNTIL NIGHTFALL." if to_night else "YOU SLEEP UNTIL MORNING."
	if saves:
		GameState.save_game()
		GameState.show_message(woke + "\nHEARTS FULL. YOUR JOURNEY IS SAVED.")
	else:
		GameState.show_message(woke + "\nYOUR HEARTS ARE FULL AGAIN.")
	woke_up.emit()


# A black screen over everything with a sleepy Z Z Z, kept going while the
# game waits.
func _make_curtain() -> CanvasLayer:
	var curtain := CanvasLayer.new()
	curtain.name = "SleepCurtain"
	curtain.layer = 90
	curtain.process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0)
	shade.size = get_viewport().get_visible_rect().size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.add_child(shade)
	var zzz := PixelText.new()
	zzz.text = "Z  Z  Z"
	zzz.centered = true
	zzz.color = Color(0.75, 0.82, 1.0)
	zzz.scale = Vector2(2, 2)
	zzz.position = shade.size / 2.0
	shade.add_child(zzz)
	add_child(curtain)
	return curtain
