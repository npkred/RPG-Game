class_name TableGame
extends CanvasLayer
## What every screen opened over the world by a dealer, a machine or a desk
## (src/entities/npcs/card_dealer.gd) has in common: the games of chance, High
## or Low (card_game.gd), the slot machines (slot_game.gd) and blackjack
## (blackjack_game.gd), and the furniture catalogue and decorating of the
## hero's home (src/ui/home/). The world waits while it is open, and finished
## tells the dealer the hero left.

## The hero left the game: the world goes on.
signal finished

## How many times the usual stake one game costs, and what it pays: 1 at the
## tables of the Salty Gull, more at the high-stakes tables of the casino.
var stakes: int = 1


## Leaves the game. Each game says what happens to a game still going on.
func stop() -> void:
	if is_queued_for_deletion():
		return
	Sound.play(&"menu_back", 0.0)
	finished.emit()
	queue_free()


# True for the buttons that play: the sword button, accept and jump.
func _is_press(event: InputEvent) -> bool:
	for action: StringName in [&"attack", &"ui_accept", &"jump"]:
		if event.is_action_pressed(action):
			return true
	return false


# True for Esc and the pause button.
func _is_leave(event: InputEvent) -> bool:
	return event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")
