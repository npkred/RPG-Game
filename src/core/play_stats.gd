class_name PlayStats
extends RefCounted
## Turns the numbers GameState keeps about the adventure into text for the
## victory screen and the map: the time played and the foes defeated.


## Seconds as a clock: "4:07" under an hour, "1:04:07" from an hour on.
static func time_text(seconds: float) -> String:
	var total := maxi(floori(seconds), 0)
	var hours := floori(total / 3600.0)
	var minutes := floori(total / 60.0) % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, total % 60]
	return "%d:%02d" % [minutes, total % 60]


## "TIME 4:07   FOES DEFEATED 12" for the adventure so far.
static func summary() -> String:
	return "TIME %s   FOES DEFEATED %d" % [time_text(GameState.play_time), GameState.foes_defeated]
